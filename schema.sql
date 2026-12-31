-- ============================================================================
-- DAPUR BUMBU JAWA — DATABASE SCHEMA (PostgreSQL / Supabase)
-- Timezone: Asia/Jakarta | Currency: IDR (Rupiah)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE TABLE categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(100) NOT NULL,
  slug VARCHAR(100) UNIQUE NOT NULL,
  description TEXT,
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(180) NOT NULL,
  slug VARCHAR(180) UNIQUE NOT NULL,
  description TEXT,
  category_id UUID REFERENCES categories(id) ON DELETE SET NULL,
  price NUMERIC(12,0) NOT NULL DEFAULT 0 CHECK (price >= 0),
  image_url TEXT,
  stock INT NOT NULL DEFAULT 0 CHECK (stock >= 0),
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  order_type VARCHAR(40) NOT NULL, -- 'Ready Everyday' | 'Pre-Order' | 'Hampers' | 'Additional' | 'Beverage' | 'Catering'
  pre_order_days INT NOT NULL DEFAULT 0 CHECK (pre_order_days >= 0),
  variants JSONB DEFAULT '{}'::jsonb,
  is_featured BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_number VARCHAR(32) UNIQUE NOT NULL, -- DBJ-YYYYMMDD-XXXX
  customer_name VARCHAR(150) NOT NULL,
  customer_phone VARCHAR(32) NOT NULL,
  delivery_method VARCHAR(20) NOT NULL CHECK (delivery_method IN ('Delivery', 'Pickup')),
  delivery_address TEXT,
  delivery_area VARCHAR(150),
  delivery_landmark TEXT,
  delivery_date DATE,
  delivery_time VARCHAR(50),
  subtotal NUMERIC(12,0) NOT NULL DEFAULT 0,
  shipping_fee NUMERIC(12,0) NOT NULL DEFAULT 0,
  discount NUMERIC(12,0) NOT NULL DEFAULT 0,
  total NUMERIC(12,0) NOT NULL DEFAULT 0,
  payment_method VARCHAR(80),
  notes TEXT,
  status VARCHAR(50) NOT NULL DEFAULT 'Menunggu Konfirmasi WhatsApp',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  product_id UUID REFERENCES products(id) ON DELETE SET NULL,
  product_name_snapshot VARCHAR(180) NOT NULL,
  unit_price_snapshot NUMERIC(12,0) NOT NULL,
  quantity INT NOT NULL CHECK (quantity > 0),
  selected_variants JSONB DEFAULT '{}'::jsonb,
  notes TEXT,
  subtotal NUMERIC(12,0) NOT NULL
);

CREATE TABLE business_settings (
  id INT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  store_name VARCHAR(120) NOT NULL DEFAULT 'DAPUR BUMBU JAWA',
  store_address TEXT NOT NULL DEFAULT 'Jl. Giok Raya EB.12 Kota Baru Driyorejo Gresik, Jawa Timur, Indonesia',
  whatsapp_number VARCHAR(20) NOT NULL DEFAULT '6282233767166',
  opening_hours TEXT DEFAULT 'Sesuai konfirmasi admin via WhatsApp',
  delivery_settings JSONB DEFAULT '[]'::jsonb,
  minimum_order NUMERIC(12,0) NOT NULL DEFAULT 0,
  payment_options JSONB DEFAULT '["Cash","Transfer Bank","QRIS","Pembayaran saat pesanan diterima"]'::jsonb,
  promo_banner TEXT DEFAULT '',
  holidays JSONB DEFAULT '[]'::jsonb,
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE admin_users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(180) UNIQUE NOT NULL,
  password_hash TEXT NOT NULL, -- bcrypt hash, never plaintext
  role VARCHAR(30) NOT NULL DEFAULT 'admin',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Seed Official Categories
INSERT INTO categories (name, slug, description, sort_order) VALUES
('Ready Everyday', 'ready-everyday', 'Produk tersedia setiap hari sesuai stok.', 1),
('Pre-Order H-2', 'pre-order-h2', 'Pre-Order Minimal H-2', 2),
('Hampers Pre-Order H-3', 'hampers-h3', 'Pre-Order Minimal H-3. FREE SPUNBOUND BAG + GIFT CARD', 3),
('Additional / Tambahan', 'additional', 'Produk tambahan untuk hampers atau pesanan.', 4),
('Susu Kedelai Legend', 'beverage', 'Minuman Susu Kedelai Legend segar.', 5),
('Catering / Pesanan Acara', 'catering', 'Pesanan Nasi Kotak dan Nasi Tumpeng.', 6)
ON CONFLICT (slug) DO NOTHING;

-- Seed Official Products (Exact Menu & Prices)
INSERT INTO products (name, slug, category_id, price, stock, order_type, pre_order_days, is_featured, variants) VALUES
('Ayam Bakar Lunak 1 Ekor', 'ayam-bakar-lunak', (SELECT id FROM categories WHERE slug='ready-everyday'), 75000, 20, 'Ready Everyday', 0, true, '{}'::jsonb),
('Ayam Goreng Lunak 1 Ekor', 'ayam-goreng-lunak', (SELECT id FROM categories WHERE slug='ready-everyday'), 75000, 20, 'Ready Everyday', 0, true, '{}'::jsonb),
('Sambal Kecombrang Botol 150 gr', 'sambal-kecombrang-150', (SELECT id FROM categories WHERE slug='ready-everyday'), 28000, 30, 'Ready Everyday', 0, true, '{}'::jsonb),
('Sambal Ijo Botol 150 gr', 'sambal-ijo-150', (SELECT id FROM categories WHERE slug='ready-everyday'), 28000, 30, 'Ready Everyday', 0, false, '{}'::jsonb),

('Yampung Lunak Bakar 1 Ekor', 'yampung-lunak-bakar', (SELECT id FROM categories WHERE slug='pre-order-h2'), 95000, 15, 'Pre-Order', 2, true, '{}'::jsonb),
('Bebek Lunak Rica 1 Ekor', 'bebek-lunak-rica', (SELECT id FROM categories WHERE slug='pre-order-h2'), 135000, 10, 'Pre-Order', 2, true, '{}'::jsonb),
('Yampung Rica 1 Ekor', 'yampung-rica', (SELECT id FROM categories WHERE slug='pre-order-h2'), 135000, 10, 'Pre-Order', 2, false, '{}'::jsonb),
('Ayam Lunak Rica (Broiler) 1 Ekor', 'ayam-lunak-rica-broiler', (SELECT id FROM categories WHERE slug='pre-order-h2'), 95000, 15, 'Pre-Order', 2, false, '{}'::jsonb),
('Perpotong Ayam Bakar/Goreng Lunak', 'perpotong-ayam-bakar-goreng-lunak', (SELECT id FROM categories WHERE slug='pre-order-h2'), 14000, 50, 'Pre-Order', 2, true, '{"cookingTypeRequired":true,"cookingOptions":["Ayam Bakar Lunak","Ayam Goreng Lunak"],"sambalRequired":true,"sambalOptions":["Sambal Kecombrang","Sambal Ijo"]}'::jsonb),
('Perpotong Ayam Bakar/Goreng Lunak + Nasi', 'perpotong-ayam-bakar-goreng-lunak-nasi', (SELECT id FROM categories WHERE slug='pre-order-h2'), 18000, 50, 'Pre-Order', 2, true, '{"cookingTypeRequired":true,"cookingOptions":["Ayam Bakar Lunak","Ayam Goreng Lunak"],"sambalRequired":true,"sambalOptions":["Sambal Kecombrang","Sambal Ijo"]}'::jsonb),
('Ayam Gr Terasi Daun Jeruk ½kg/4pt', 'ayam-goreng-terasi-daun-jeruk', (SELECT id FROM categories WHERE slug='pre-order-h2'), 36000, 25, 'Pre-Order', 2, true, '{}'::jsonb),

('Single Hampers Broiler', 'hampers-single-broiler', (SELECT id FROM categories WHERE slug='hampers-h3'), 95000, 15, 'Hampers', 3, true, '{"freeItems":["Spunbound Bag","Gift Card"]}'::jsonb),
('Single Hampers Yampung', 'hampers-single-yampung', (SELECT id FROM categories WHERE slug='hampers-h3'), 145000, 12, 'Hampers', 3, true, '{"freeItems":["Spunbound Bag","Gift Card"]}'::jsonb),
('Mix Hampers ABL + Dimsum', 'hampers-mix-abl-dimsum', (SELECT id FROM categories WHERE slug='hampers-h3'), 170000, 10, 'Hampers', 3, true, '{"freeItems":["Spunbound Bag","Gift Card"]}'::jsonb),

('Spunbound Bag', 'spunbound-bag', (SELECT id FROM categories WHERE slug='additional'), 4000, 100, 'Additional', 0, false, '{}'::jsonb),
('Pita', 'pita', (SELECT id FROM categories WHERE slug='additional'), 2000, 100, 'Additional', 0, false, '{}'::jsonb),
('Gift Card', 'gift-card', (SELECT id FROM categories WHERE slug='additional'), 2000, 100, 'Additional', 0, false, '{}'::jsonb),

('Susu Kedelai Legend', 'susu-kedelai-legend', (SELECT id FROM categories WHERE slug='beverage'), 3500, 100, 'Beverage', 0, true, '{"matrix":{"250 ml":{"Original":3500,"Jahe":4000,"Matcha":4500},"500 ml":{"Original":6000,"Jahe":7500,"Matcha":8000},"1,5 Liter":{"Original":17000,"Jahe":19000,"Matcha":20000}},"sugarOptions":["Plain","Less Sugar","Normal Sugar"]}'::jsonb)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO business_settings (id) VALUES (1) ON CONFLICT (id) DO NOTHING;

-- Row Level Security (RLS) Notes for Supabase:
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE business_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_users ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public read products" ON products FOR SELECT USING (true);
CREATE POLICY "Public read categories" ON categories FOR SELECT USING (true);
CREATE POLICY "Public read settings" ON business_settings FOR SELECT USING (true);
-- Orders & Admin mutations MUST go through authenticated backend service role or admin JWT policies.
