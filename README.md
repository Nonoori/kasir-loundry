# edobi - Aplikasi Kasir Laundry (Cloudflare Pages + D1)

Paket ini berisi struktur folder siap upload ke GitHub dan deploy ke **Cloudflare Pages + D1 (SQLite)**.

## Struktur Folder
- `db/schema.sql` : Skema database lengkap (users, outlets, employees, subscriptions, services, customers, orders, expenses).
- `db/seed_dummy.sql` : Data dummy awal (`is_dummy = 1`).
- `db/clean_dummy.sql` : Perintah hapus semua data dummy.
- `functions/api/bootstrap.js` : Contoh API Cloudflare Pages Function untuk membaca data dari D1.
- `public/index.html` : Antarmuka aplikasi kasir dengan Preview Struk Eppos 58mm & tombol **Teruskan ke WA User**.
- `wrangler.toml` : Konfigurasi binding database Cloudflare D1.

## Cara Setup Cloudflare D1
1. Buat database D1:
   ```bash
   npx wrangler d1 create edobi-db
   ```
2. Salin `database_id` hasil perintah di atas ke file `wrangler.toml`.
3. Jalankan migrasi skema & data dummy:
   ```bash
   npx wrangler d1 execute edobi-db --remote --file=./db/schema.sql
   npx wrangler d1 execute edobi-db --remote --file=./db/seed_dummy.sql
   ```
4. (Opsional) Hapus data dummy kapan saja:
   ```bash
   npx wrangler d1 execute edobi-db --remote --file=./db/clean_dummy.sql
   ```
