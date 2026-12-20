-- DATA DUMMY V3 (password plain demo: "123456" -> bisa langsung di-upgrade hash saat login pertama)
INSERT OR IGNORE INTO users (id, name, email, phone, password_hash, role, is_active, is_dummy) VALUES
('usr-super-01', 'Super Admin edobi', 'admin@edobi.id', '6281100000001', 'plain:123456', 'superadmin', 1, 1),
('usr-owner-01', 'Budi Santoso', 'owner@maxwash.id', '6281234567890', 'plain:123456', 'owner', 1, 1),
('usr-staff-a', 'Siti Aminah (Pegawai A)', 'siti@maxwash.id', '6281298765432', 'plain:123456', 'pegawai', 1, 1),
('usr-staff-b', 'Rizky Pratama (Pegawai B)', 'rizky@maxwash.id', '6281311223344', 'plain:123456', 'pegawai', 1, 1);

INSERT OR IGNORE INTO outlets (id, owner_id, name, address, phone_wa, open_hours, receipt_footer, printer_paper_mm, is_dummy) VALUES
('out-01', 'usr-owner-01', 'Max Wash Laundry', 'Jl Kemang Utara No 40 Jakarta Selatan', '6281234567890', '08:00 - 21:00', 'Terima kasih telah mencuci. Powered by edobi.id', 58, 1);

INSERT OR IGNORE INTO employees (id, user_id, outlet_id, position, commission_rate, is_dummy) VALUES
('emp-a', 'usr-staff-a', 'out-01', 'Kasir & Cuci', 10.0, 1),
('emp-b', 'usr-staff-b', 'out-01', 'Operator Setrika & Express', 12.0, 1);

INSERT OR IGNORE INTO subscriptions (id, owner_id, plan_type, status, max_outlets, price_idr, payment_method, started_at, expires_at, is_extendable, is_dummy) VALUES
('sub-01', 'usr-owner-01', 'trial', 'active', 1, 0, 'free_trial', datetime('now'), datetime('now', '+15 days'), 0, 1);

INSERT OR IGNORE INTO services (id, outlet_id, name, unit, price_idr, duration_hours, is_active, is_dummy) VALUES
('srv-01', 'out-01', 'Cuci Komplit Reguler', 'Kg', 8000, 48, 1, 1),
('srv-02', 'out-01', 'Cuci Komplit Express', 'Kg', 15000, 12, 1, 1),
('srv-03', 'out-01', 'Setrika Saja', 'Kg', 5000, 24, 1, 1),
('srv-04', 'out-01', 'Cuci Bedcover Besar', 'Pcs', 35000, 72, 1, 1);

INSERT OR IGNORE INTO orders (id, order_code, outlet_id, customer_name, customer_phone, service_id, service_name, qty, unit, total_price, status, payment_status, order_date, est_done_date, handled_by, commission_rate, commission_amount, is_dummy) VALUES
('ord-01', 'ORD-001', 'out-01', 'Customer 20', '6281234560001', 'srv-01', 'Cuci Komplit Reguler', 4.35, 'Kg', 34800, 'Antrian', 'Lunas', '20/12/2026', '22/12/2026', 'usr-staff-a', 10.0, 3480, 1),
('ord-02', 'ORD-002', 'out-01', 'Cust 22', '6281234560002', 'srv-01', 'Cuci Komplit Reguler', 8.8, 'Kg', 70400, 'Proses', 'Lunas', '20/12/2026', '22/12/2026', 'usr-staff-a', 10.0, 7040, 1),
('ord-03', 'ORD-003', 'out-01', 'Customer 15', '6281234560003', 'srv-02', 'Cuci Komplit Express', 2.0, 'Kg', 30000, 'Siap Ambil', 'Belum Lunas', '20/12/2026', '21/12/2026', 'usr-staff-b', 12.0, 3600, 1);
