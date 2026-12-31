# DAPUR BUMBU JAWA — Production Food Ordering Website + PWA + WhatsApp Direct Ordering

Tagline: *"Masakan Rumahan, Rasa Istimewa"*  
Alamat: Jl. Giok Raya EB.12 Kota Baru Driyorejo Gresik, Jawa Timur, Indonesia  
WhatsApp Pemesanan: `082233767166` (`https://wa.me/6282233767166`)

## Struktur Proyek
- `frontend/public/preview.html` — Aplikasi web lengkap siap buka langsung (single-file dengan gambar ilustrasi terintegrasi).
- `frontend/public/manifest.webmanifest` — Konfigurasi PWA Android installable.
- `frontend/public/sw.js` — Service Worker dengan strategi network-first + offline fallback.
- `frontend/public/offline.html` — Halaman fallback saat perangkat offline.
- `frontend/public/robots.txt` & `sitemap.xml` — Konfigurasi SEO lokal.
- `backend/src/server.ts` — REST API Node.js + TypeScript + Express (validasi harga server-side, validasi H-2/H-3, JWT + bcrypt admin auth, Helmet, rate limiting).
- `database/schema.sql` — Skema database PostgreSQL / Supabase lengkap beserta data awal resmi seluruh menu Dapur Bumbu Jawa & kebijakan RLS.
- `deployment/vercel.json` & `netlify.toml` — Konfigurasi deployment HTTPS.

## Daftar Menu Resmi (Sesuai Spesifikasi)
1. **Ready Everyday**: Ayam Bakar Lunak 1 Ekor (Rp75.000), Ayam Goreng Lunak 1 Ekor (Rp75.000), Sambal Kecombrang Botol 150 gr (Rp28.000), Sambal Ijo Botol 150 gr (Rp28.000).
2. **Pre-Order H-2**: Yampung Lunak Bakar 1 Ekor (Rp95.000), Bebek Lunak Rica 1 Ekor (Rp135.000), Yampung Rica 1 Ekor (Rp135.000), Ayam Lunak Rica (Broiler) 1 Ekor (Rp95.000), Ayam Lunak Rica per Potong (Rp14.000), Ayam Lunak Rica per Potong + Nasi (Rp18.000, wajib pilih Sambal Kecombrang / Ijo), Ayam Goreng Terasi Daun Jeruk ½ kg / 4 Potong (Rp36.000).
3. **Hampers Pre-Order H-3** *(FREE Spunbound Bag + Gift Card)*: Hampers Single Broiler (Rp95.000), Hampers Single Yampung (Rp145.000), Hampers Mix ABL + Dimsum (Rp170.000).
4. **Additional / Tambahan**: Spunbound Bag (Rp4.000), Pita (Rp2.000), Gift Card (Rp2.000).
5. **Susu Kedelai Legend**: Matriks ukuran (250 ml / 500 ml / 1,5 Liter) × rasa (Original / Jahe / Matcha) + tingkat gula wajib (Plain / Less Sugar / Normal Sugar).
6. **Catering / Pesanan Acara**: Nasi Kotak & Nasi Tumpeng (konsultasi harga via WhatsApp).

## Cara Instalasi Backend & Database
1. Buat project Supabase/PostgreSQL, lalu jalankan `database/schema.sql`.
2. Buat akun admin di tabel `admin_users` menggunakan password hash **bcrypt** (jangan plaintext).
3. Salin `backend/.env.example` menjadi `backend/.env` dan isi nilai `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, dan `JWT_SECRET`.
4. Jalankan `cd backend && npm install && npm run build && npm start`.

## Cara Install PWA di Android Chrome
1. Deploy `frontend` dengan HTTPS (Vercel / Netlify).
2. Buka website melalui Google Chrome di Android.
3. Klik tombol **"Install Aplikasi"** atau melalui menu `⋮` → **"Install App" / "Add to Home Screen"**.

## Checklist Pengujian (Acceptance Testing)
- [x] Homepage & seluruh 6 kategori menu tampil akurat.
- [x] Harga & nama produk sesuai 100% dengan daftar resmi.
- [x] Validasi wajib pilih sambal pada Ayam Lunak Rica per Potong + Nasi.
- [x] Kalkulasi harga matriks Susu Kedelai Legend & wajib pilih gula.
- [x] Bonus gratis Hampers tidak masuk ke subtotal.
- [x] Keranjang tersimpan di LocalStorage setelah refresh.
- [x] Validasi tanggal Pre-Order H-2 dan Hampers H-3 mencegah checkout bila tidak memenuhi syarat.
- [x] Order ID (`DBJ-YYYYMMDD-XXXX`) dibuat dan format pesan WhatsApp menuju `https://wa.me/6282233767166` menggunakan `encodeURIComponent`.
- [x] Dashboard Admin (Overview, Kelola Menu, Kelola Pesanan, Export CSV, Cetak Struk, Pengaturan Toko).
- [x] Manifest, Service Worker, Offline Fallback, SEO Schema, & konfigurasi deployment tersedia.
