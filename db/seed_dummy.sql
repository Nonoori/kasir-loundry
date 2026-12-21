-- ==========================================================
-- DATA DUMMY V4 (is_dummy = 1)
-- Password demo semua akun: 123456
-- ==========================================================

-- 1. Pengaturan Aplikasi & WA Bantuan (Super Admin)
INSERT OR IGNORE INTO app_settings (id, app_name, support_wa, support_email, announcement, maintenance_mode, is_dummy) VALUES
('set-01', 'edobi', '6281100000001', 'support@edobi.id', 'Selamat datang di edobi Kasir Laundry V4!', 0, 1);

-- 2. Master Jenis Langganan (Super Admin)
INSERT OR IGNORE INTO subscription_plans (id, plan_code, name, price_idr, duration_days, max_outlets, is_extendable, features_json, is_active, is_dummy) VALUES
('plan-trial', 'trial', 'Free Trial 15 Hari', 0, 15, 1, 0, '["1 Outlet","Semua Fitur Kasir","Komisi Pegawai"]', 1, 1),
('plan-premium', 'premium', 'Premium Bulanan', 55000, 30, 5, 1, '["Maks 5 Outlet","Cetak 58mm & WA","Laporan Keuangan"]', 1, 1),
('plan-tahunan', 'tahunan', 'Premium Tahunan', 499000, 365, 5, 1, '["Hemat 2 Bulan","Maks 5 Outlet","Prioritas Support"]', 1, 1);

-- 3. Users (Super Admin, Owner, Pegawai A, Pegawai B)
INSERT OR IGNORE INTO users (id, login_id, name, email, phone, password_hash, role, is_active, is_dummy) VALUES
('usr-super-01', 'ADM-01', 'Super Admin edobi', 'admin@edobi.id', '6281100000001', 'plain:123456', 'superadmin', 1, 1),
('usr-owner-01', 'OWN-01', 'Budi Santoso', 'owner@maxwash.id', '6281234567890', 'plain:123456', 'owner', 1, 1),
('usr-staff-a', 'PEG-A', 'Siti Aminah (Pegawai A)', 'siti@maxwash.id', '6281298765432', 'plain:123456', 'pegawai', 1, 1),
('usr-staff-b', 'PEG-B', 'Rizky Pratama (Pegawai B)', 'rizky@maxwash.id', '6281311223344', 'plain:123456', 'pegawai', 1, 1);

-- 4. Outlet / Data Bisnis
INSERT OR IGNORE INTO outlets (id, owner_id, name, address, phone_wa, open_hours, receipt_footer, printer_paper_mm, is_dummy) VALUES
('out-01', 'usr-owner-01', 'Max Wash Laundry', 'Jl Kemang Utara No 40 Jakarta Selatan', '6281234567890', '08:00 - 21:00', 'Terima kasih telah mencuci. Powered by edobi.id', 58, 1);

-- 5. Data Pegawai (Login ID Pegawai + Gaji Pokok + Komisi)
INSERT OR IGNORE INTO employees (id, user_id, outlet_id, employee_code, position, base_salary, commission_rate, is_active, is_dummy) VALUES
('emp-a', 'usr-staff-a', 'out-01', 'PEG-A', 'Kasir & Cuci', 1800000, 10.0, 1, 1),
('emp-b', 'usr-staff-b', 'out-01', 'PEG-B', 'Operator Setrika & Express', 2000000, 12.0, 1, 1);

-- 6. Langganan Aktif Owner
INSERT OR IGNORE INTO subscriptions (id, owner_id, plan_id, plan_type, status, max_outlets, price_idr, payment_method, started_at, expires_at, is_extendable, is_dummy) VALUES
('sub-01', 'usr-owner-01', 'plan-trial', 'trial', 'active', 1, 0, 'free_trial', datetime('now'), datetime('now', '+15 days'), 0, 1);

-- 7. Keuangan SaaS (Contoh Riwayat Pembayaran iPaymu)
INSERT OR IGNORE INTO payments (id, reference_id, owner_id, plan_id, amount_idr, payment_method, trx_id, status, paid_at, is_dummy) VALUES
('pay-01', 'EDOBI-usr-owner-01-1734700000', 'usr-owner-01', 'plan-premium', 55000, 'ipaymu_qris', 'TRX-DEMO-001', 'paid', datetime('now'), 1);

-- 8. Data Layanan Laundry
INSERT OR IGNORE INTO services (id, outlet_id, name, unit, price_idr, duration_hours, is_active, is_dummy) VALUES
('srv-01', 'out-01', 'Cuci Komplit Reguler', 'Kg', 8000, 48, 1, 1),
('srv-02', 'out-01', 'Cuci Komplit Express', 'Kg', 15000, 12, 1, 1),
('srv-03', 'out-01', 'Setrika Saja', 'Kg', 5000, 24, 1, 1),
('srv-04', 'out-01', 'Cuci Bedcover Besar', 'Pcs', 35000, 72, 1, 1);

-- 9. Data User / Order (id order, durasi, nama, wa, tgl, lunas/blm, berat, jenis layanan)
INSERT OR IGNORE INTO orders (id, order_code, outlet_id, customer_name, customer_phone, service_id, service_name, duration_hours, qty, unit, total_price, status, payment_status, order_date, est_done_date, handled_by, commission_rate, commission_amount, is_dummy) VALUES
('ord-01', 'ORD-001', 'out-01', 'Customer 20', '6281234560001', 'srv-01', 'Cuci Komplit Reguler', 48, 4.35, 'Kg', 34800, 'Antrian', 'Lunas', '20/12/2026', '22/12/2026', 'usr-staff-a', 10.0, 3480, 1),
('ord-02', 'ORD-002', 'out-01', 'Cust 22', '6281234560002', 'srv-01', 'Cuci Komplit Reguler', 48, 8.8, 'Kg', 70400, 'Proses', 'Lunas', '20/12/2026', '22/12/2026', 'usr-staff-a', 10.0, 7040, 1),
('ord-03', 'ORD-003', 'out-01', 'Customer 15', '6281234560003', 'srv-02', 'Cuci Komplit Express', 12, 2.0, 'Kg', 30000, 'Siap Ambil', 'Belum Lunas', '20/12/2026', '21/12/2026', 'usr-staff-b', 12.0, 3600, 1);

-- 10. Pengeluaran Outlet
INSERT OR IGNORE INTO expenses (id, outlet_id, title, amount_idr, expense_date, recorded_by, is_dummy) VALUES
('exp-01', 'out-01', 'Deterjen Cair 5 Liter', 65000, '20/12/2026', 'usr-owner-01', 1),
('exp-02', 'out-01', 'Parfum Laundry Sakura', 45000, '20/12/2026', 'usr-owner-01', 1);

-- 11. Notifikasi Aplikasi
INSERT OR IGNORE INTO notifications (id, target_role, outlet_id, user_id, title, message, is_read, is_dummy) VALUES
('ntf-01', 'owner', 'out-01', 'usr-owner-01', 'Order Baru Masuk', 'ORD-001 (Customer 20) masuk antrian sebesar Rp 34.800.', 0, 1),
('ntf-02', 'pegawai', 'out-01', 'usr-staff-b', 'Siap Diambil', 'ORD-003 (Customer 15) status Siap Ambil (Belum Lunas).', 0, 1),
('ntf-03', 'superadmin', NULL, 'usr-super-01', 'Pembayaran Premium', 'Owner Max Wash Laundry berhasil membayar Rp 55.000 via iPaymu.', 0, 1);

-- 12. Data Keamanan / Audit Log (Super Admin)
INSERT OR IGNORE INTO audit_logs (id, actor_user_id, actor_role, action, target_table, target_id, ip_address, detail, is_dummy) VALUES
('log-01', 'usr-owner-01', 'owner', 'REGISTER', 'users', 'usr-owner-01', '103.10.10.1', 'Registrasi owner baru + Trial 15 hari', 1),
('log-02', 'usr-staff-a', 'pegawai', 'CREATE_ORDER', 'orders', 'ord-01', '103.10.10.2', 'Input order ORD-001 (4.35 Kg)', 1);
