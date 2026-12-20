# edobi - Kasir Laundry Fullstack V2 (Landing Page + Multi-Role + Komisi)

Isi paket:
- `public/index.html` : Landing Page + Login Multi-Role (Pegawai A, Pegawai B, Owner Trial/Premium, Super Admin) + Mesin Kasir + Komisi Pegawai + Struk Thermal Eppos 58mm + Tombol Teruskan ke WA User.
- `db/schema.sql` : Skema Cloudflare D1 (termasuk kolom komisi & pegawai penanggung jawab di tabel `orders`).
- `db/seed_dummy.sql` : Data dummy Super Admin, Owner, Pegawai A, Pegawai B, order & komisi.
- `db/clean_dummy.sql` : Script hapus data dummy.
- `functions/api/bootstrap.js` : API Cloudflare Pages Function untuk D1.
- `wrangler.toml` : Konfigurasi binding D1.
