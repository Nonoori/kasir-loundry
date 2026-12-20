# edobi SaaS V3 (Cloudflare Pages + D1 Full-Stack)

Paket V3 sudah menggunakan autentikasi server (PBKDF2 + HMAC-SHA256 HttpOnly cookie), isolasi multi-tenant berdasarkan `outlet_id`, CRUD order & pelunasan terhubung ke D1, serta webhook aktivasi paket Premium.

## Cara Deploy
1. Buat database D1: `npx wrangler d1 create edobi-db`
2. Masukkan `database_id` ke `wrangler.toml`.
3. Set Environment Variables di Dashboard Cloudflare Pages:
   - `AUTH_SECRET` (string acak rahasia)
   - `WEBHOOK_SECRET` (token rahasia untuk webhook QRIS/Midtrans/Lynk.id)
4. Jalankan skema dan dummy:
   ```bash
   npx wrangler d1 execute edobi-db --remote --file=./db/schema.sql
   npx wrangler d1 execute edobi-db --remote --file=./db/seed_dummy.sql
   ```
5. Push seluruh isi folder ke GitHub dan deploy via **Cloudflare Pages** (Build output directory: `public`).
