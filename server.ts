import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import dotenv from 'dotenv';
import { createClient } from '@supabase/supabase-js';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { z } from 'zod';

dotenv.config();

const app = express();
app.use(helmet());
app.use(cors({ origin: process.env.FRONTEND_ORIGIN || true }));
app.use(express.json({ limit: '1mb' }));

const apiLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 120,
  standardHeaders: true,
  legacyHeaders: false
});
app.use('/api/', apiLimiter);

const supabase = createClient(
  process.env.SUPABASE_URL || '',
  process.env.SUPABASE_SERVICE_ROLE_KEY || ''
);
const JWT_SECRET = process.env.JWT_SECRET || '';

// Auth Middleware for Admin Endpoints
function requireAdmin(req: express.Request, res: express.Response, next: express.NextFunction) {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Unauthorized' });
  }
  try {
    const token = header.slice(7);
    const decoded = jwt.verify(token, JWT_SECRET) as { sub: string; role: string };
    if (decoded.role !== 'admin') return res.status(403).json({ error: 'Forbidden' });
    (req as any).admin = decoded;
    next();
  } catch {
    return res.status(401).json({ error: 'Invalid or expired token' });
  }
}

// Public Endpoints
app.get('/api/categories', async (_req, res) => {
  const { data, error } = await supabase.from('categories').select('*').order('sort_order');
  if (error) return res.status(500).json({ error: error.message });
  res.json(data);
});

app.get('/api/products', async (_req, res) => {
  const { data, error } = await supabase.from('products').select('*, categories(name, slug)').order('created_at');
  if (error) return res.status(500).json({ error: error.message });
  res.json(data);
});

app.get('/api/products/:id', async (req, res) => {
  const { data, error } = await supabase.from('products').select('*').eq('id', req.params.id).single();
  if (error) return res.status(404).json({ error: 'Product not found' });
  res.json(data);
});

// Create Order with STRICT Server-Side Price & Pre-Order Date Validation
const OrderInputSchema = z.object({
  customer_name: z.string().min(2).max(150),
  customer_phone: z.string().min(8).max(32),
  delivery_method: z.enum(['Delivery', 'Pickup']),
  delivery_address: z.string().optional(),
  delivery_area: z.string().optional(),
  delivery_landmark: z.string().optional(),
  delivery_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  delivery_time: z.string().min(1).max(50),
  payment_method: z.string().min(1).max(80),
  notes: z.string().max(1000).optional(),
  items: z.array(z.object({
    product_id: z.string().uuid(),
    quantity: z.number().int().positive(),
    selected_variants: z.record(z.any()).optional(),
    notes: z.string().max(300).optional()
  })).min(1)
});

app.post('/api/orders', async (req, res) => {
  const parsed = OrderInputSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({ error: 'Validasi pesanan gagal', details: parsed.error.flatten() });
  }
  const input = parsed.data;
  if (input.delivery_method === 'Delivery' && !input.delivery_address?.trim()) {
    return res.status(400).json({ error: 'Alamat wajib diisi untuk Delivery.' });
  }

  // Fetch authoritative prices from database (NEVER trust client totals)
  const productIds = input.items.map(i => i.product_id);
  const { data: dbProducts, error: prodErr } = await supabase.from('products').select('*').in('id', productIds);
  if (prodErr || !dbProducts?.length) return res.status(400).json({ error: 'Produk tidak valid.' });

  const today = new Date();
  const deliveryDate = new Date(input.delivery_date + 'T00:00:00+07:00');
  const diffDays = Math.floor((deliveryDate.getTime() - new Date(today.toISOString().slice(0, 10) + 'T00:00:00+07:00').getTime()) / 86400000);
  if (diffDays < 0) return res.status(400).json({ error: 'Tanggal pengiriman tidak boleh di masa lalu.' });

  let subtotal = 0;
  let maxPreOrder = 0;
  const orderItemsPayload: any[] = [];

  for (const item of input.items) {
    const prod = dbProducts.find(p => p.id === item.product_id);
    if (!prod || !prod.is_available || prod.stock < item.quantity) {
      return res.status(400).json({ error: `Stok produk ${prod?.name || item.product_id} tidak mencukupi.` });
    }
    maxPreOrder = Math.max(maxPreOrder, Number(prod.pre_order_days) || 0);

    let unitPrice = Number(prod.price);
    // Validate Susu Kedelai Legend matrix server-side
    if (prod.slug === 'susu-kedelai-legend' && prod.variants?.matrix) {
      const sz = item.selected_variants?.size;
      const fl = item.selected_variants?.flavor;
      const matrixPrice = prod.variants.matrix?.[sz]?.[fl];
      if (!matrixPrice) return res.status(400).json({ error: 'Kombinasi ukuran/rasa Susu Kedelai Legend tidak valid.' });
      unitPrice = Number(matrixPrice);
    }

    const lineSubtotal = unitPrice * item.quantity;
    subtotal += lineSubtotal;
    orderItemsPayload.push({
      product_id: prod.id,
      product_name_snapshot: prod.name,
      unit_price_snapshot: unitPrice,
      quantity: item.quantity,
      selected_variants: item.selected_variants || {},
      notes: item.notes || '',
      subtotal: lineSubtotal
    });
  }

  if (diffDays < maxPreOrder) {
    return res.status(400).json({ error: `Pesanan memuat produk Pre-Order minimal H-${maxPreOrder}.` });
  }

  const shippingFee = 0; // Lookup configured delivery fee from business_settings when enabled
  const discount = 0;
  const total = subtotal + shippingFee - discount;
  const orderNumber = `DBJ-${today.toISOString().slice(0, 10).replace(/-/g, '')}-${String(Math.floor(1000 + Math.random() * 9000))}`;

  const { data: order, error: ordErr } = await supabase.from('orders').insert({
    order_number: orderNumber,
    customer_name: input.customer_name,
    customer_phone: input.customer_phone,
    delivery_method: input.delivery_method,
    delivery_address: input.delivery_address || '',
    delivery_area: input.delivery_area || '',
    delivery_landmark: input.delivery_landmark || '',
    delivery_date: input.delivery_date,
    delivery_time: input.delivery_time,
    subtotal,
    shipping_fee: shippingFee,
    discount,
    total,
    payment_method: input.payment_method,
    notes: input.notes || '',
    status: 'Menunggu Konfirmasi WhatsApp'
  }).select().single();

  if (ordErr || !order) return res.status(500).json({ error: ordErr?.message || 'Gagal menyimpan pesanan.' });

  await supabase.from('order_items').insert(orderItemsPayload.map(x => ({ ...x, order_id: order.id })));
  res.status(201).json({ order, items: orderItemsPayload });
});

// Admin Auth
const ADMIN_ALLOWLIST = new Set([
  'sumantri.wahana@gmail.com',
  'megaayuargusvina@gmail.com'
]);

app.post('/api/admin/auth/login', async (req, res) => {
  const email = String(req.body?.email || '').trim().toLowerCase();
  const password = String(req.body?.password || '');
  if (!email || !password) return res.status(400).json({ error: 'Email dan password wajib diisi.' });

  // Non-whitelisted emails automatically receive customer role (no Admin access)
  if (!ADMIN_ALLOWLIST.has(email)) {
    return res.status(200).json({ role: 'customer', email, message: 'Login sebagai Customer.' });
  }

  const { data: admin } = await supabase.from('admin_users').select('*').eq('email', email).single();
  if (!admin || !(await bcrypt.compare(password, admin.password_hash))) {
    return res.status(401).json({ error: 'Kredensial admin tidak valid.' });
  }
  const token = jwt.sign({ sub: admin.id, email: admin.email, role: 'admin' }, JWT_SECRET, { expiresIn: '12h' });
  res.json({ token, role: 'admin', admin: { id: admin.id, email: admin.email, role: 'admin' } });
});

// Protected Admin Endpoints
app.get('/api/admin/orders', requireAdmin, async (_req, res) => {
  const { data, error } = await supabase.from('orders').select('*, order_items(*)').order('created_at', { ascending: false });
  if (error) return res.status(500).json({ error: error.message });
  res.json(data);
});

app.patch('/api/admin/orders/:id/status', requireAdmin, async (req, res) => {
  const { status } = req.body || {};
  const { data, error } = await supabase.from('orders').update({ status, updated_at: new Date().toISOString() }).eq('id', req.params.id).select().single();
  if (error) return res.status(400).json({ error: error.message });
  res.json(data);
});

app.post('/api/admin/products', requireAdmin, async (req, res) => {
  const { data, error } = await supabase.from('products').insert(req.body).select().single();
  if (error) return res.status(400).json({ error: error.message });
  res.status(201).json(data);
});

app.put('/api/admin/products/:id', requireAdmin, async (req, res) => {
  const { data, error } = await supabase.from('products').update({ ...req.body, updated_at: new Date().toISOString() }).eq('id', req.params.id).select().single();
  if (error) return res.status(400).json({ error: error.message });
  res.json(data);
});

app.delete('/api/admin/products/:id', requireAdmin, async (req, res) => {
  const { error } = await supabase.from('products').delete().eq('id', req.params.id);
  if (error) return res.status(400).json({ error: error.message });
  res.status(204).send();
});

const port = Number(process.env.PORT) || 4000;
app.listen(port, () => console.log(`Dapur Bumbu Jawa API running on port ${port}`));
