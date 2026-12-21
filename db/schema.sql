-- ==========================================================
-- SKEMA DATABASE CLOUDFLARE D1 - EDOBI SAAS V4 (MULTI-TENANT)
-- ==========================================================
PRAGMA foreign_keys = ON;

-- 1. USERS (Login, Register, Update: superadmin, owner, pegawai)
CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    login_id TEXT UNIQUE,                 -- ID Login singkat (mis. EMP-A, OWN-01, ADM-01)
    name TEXT NOT NULL,
    email TEXT UNIQUE,
    phone TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,          -- format: pbkdf2$salt$hash
    role TEXT NOT NULL CHECK (role IN ('superadmin', 'owner', 'pegawai')),
    is_active INTEGER NOT NULL DEFAULT 1,
    last_login_at TEXT,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 2. APP SETTINGS (Super Admin: WA Bantuan, Nama App, Versi)
CREATE TABLE IF NOT EXISTS app_settings (
    id TEXT PRIMARY KEY,
    app_name TEXT NOT NULL DEFAULT 'edobi',
    support_wa TEXT NOT NULL,             -- WA Bantuan Super Admin
    support_email TEXT,
    announcement TEXT,
    maintenance_mode INTEGER NOT NULL DEFAULT 0,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 3. SUBSCRIPTION PLANS (Super Admin: Master Jenis Langganan)
CREATE TABLE IF NOT EXISTS subscription_plans (
    id TEXT PRIMARY KEY,
    plan_code TEXT UNIQUE NOT NULL,       -- trial | premium | tahunan
    name TEXT NOT NULL,
    price_idr INTEGER NOT NULL DEFAULT 0,
    duration_days INTEGER NOT NULL DEFAULT 15,
    max_outlets INTEGER NOT NULL DEFAULT 1,
    is_extendable INTEGER NOT NULL DEFAULT 0,
    features_json TEXT,
    is_active INTEGER NOT NULL DEFAULT 1,
    is_dummy INTEGER NOT NULL DEFAULT 0
);

-- 4. OUTLETS / DATA BISNIS (Owner & Super Admin)
CREATE TABLE IF NOT EXISTS outlets (
    id TEXT PRIMARY KEY,
    owner_id TEXT NOT NULL,
    name TEXT NOT NULL,
    address TEXT NOT NULL,
    phone_wa TEXT NOT NULL,
    open_hours TEXT DEFAULT '08:00 - 21:00',
    receipt_footer TEXT DEFAULT 'Terima kasih telah mencuci. Powered by edobi.id',
    printer_paper_mm INTEGER DEFAULT 58,
    is_active INTEGER NOT NULL DEFAULT 1,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 5. EMPLOYEES / PEGAWAI (Login ID Pegawai, Gaji, Komisi)
CREATE TABLE IF NOT EXISTS employees (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    outlet_id TEXT NOT NULL,
    employee_code TEXT UNIQUE NOT NULL,   -- Login ID Pegawai (mis. PEG-001)
    position TEXT NOT NULL DEFAULT 'Kasir',
    base_salary INTEGER NOT NULL DEFAULT 0,      -- Gaji pokok (Rp)
    commission_rate REAL NOT NULL DEFAULT 5.0,   -- Komisi (%)
    is_active INTEGER NOT NULL DEFAULT 1,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    joined_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (outlet_id) REFERENCES outlets(id) ON DELETE CASCADE
);

-- 6. SUBSCRIPTIONS (Langganan Aktif per Owner)
CREATE TABLE IF NOT EXISTS subscriptions (
    id TEXT PRIMARY KEY,
    owner_id TEXT NOT NULL,
    plan_id TEXT,
    plan_type TEXT NOT NULL CHECK (plan_type IN ('trial', 'premium', 'tahunan')),
    status TEXT NOT NULL CHECK (status IN ('active', 'expired', 'pending')),
    max_outlets INTEGER NOT NULL DEFAULT 1,
    price_idr INTEGER NOT NULL DEFAULT 0,
    payment_method TEXT DEFAULT 'free_trial',
    started_at TEXT NOT NULL DEFAULT (datetime('now')),
    expires_at TEXT NOT NULL,
    is_extendable INTEGER NOT NULL DEFAULT 0,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (plan_id) REFERENCES subscription_plans(id) ON DELETE SET NULL
);

-- 7. PAYMENTS / KEUANGAN SAAS (Super Admin: Pembayaran Langganan iPaymu)
CREATE TABLE IF NOT EXISTS payments (
    id TEXT PRIMARY KEY,
    reference_id TEXT UNIQUE NOT NULL,
    owner_id TEXT NOT NULL,
    plan_id TEXT,
    amount_idr INTEGER NOT NULL,
    payment_method TEXT DEFAULT 'ipaymu',
    trx_id TEXT,
    status TEXT NOT NULL CHECK (status IN ('pending', 'paid', 'failed', 'expired')) DEFAULT 'pending',
    paid_at TEXT,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (plan_id) REFERENCES subscription_plans(id) ON DELETE SET NULL
);

-- 8. SERVICES / DATA LAYANAN LAUNDRY (Owner)
CREATE TABLE IF NOT EXISTS services (
    id TEXT PRIMARY KEY,
    outlet_id TEXT NOT NULL,
    name TEXT NOT NULL,
    unit TEXT NOT NULL DEFAULT 'Kg',
    price_idr INTEGER NOT NULL,
    duration_hours INTEGER NOT NULL DEFAULT 24,
    is_active INTEGER NOT NULL DEFAULT 1,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (outlet_id) REFERENCES outlets(id) ON DELETE CASCADE
);

-- 9. CUSTOMERS / DATA PELANGGAN
CREATE TABLE IF NOT EXISTS customers (
    id TEXT PRIMARY KEY,
    outlet_id TEXT NOT NULL,
    name TEXT NOT NULL,
    phone_wa TEXT NOT NULL,
    address TEXT,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (outlet_id) REFERENCES outlets(id) ON DELETE CASCADE
);

-- 10. ORDERS / DATA USER & TRANSAKSI
CREATE TABLE IF NOT EXISTS orders (
    id TEXT PRIMARY KEY,
    order_code TEXT UNIQUE NOT NULL,      -- id order
    outlet_id TEXT NOT NULL,
    customer_name TEXT NOT NULL,          -- nama
    customer_phone TEXT,                  -- wa
    service_id TEXT,
    service_name TEXT NOT NULL,           -- jenis layanan
    duration_hours INTEGER NOT NULL DEFAULT 24, -- durasi (jam)
    qty REAL NOT NULL,                    -- berat / jumlah
    unit TEXT NOT NULL DEFAULT 'Kg',
    total_price INTEGER NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('Antrian', 'Proses', 'Siap Ambil', 'Selesai', 'Batal')) DEFAULT 'Antrian',
    payment_status TEXT NOT NULL CHECK (payment_status IN ('Belum Lunas', 'Lunas')) DEFAULT 'Lunas',
    paid_at TEXT,
    order_date TEXT NOT NULL,             -- tgl masuk
    est_done_date TEXT NOT NULL,          -- tgl estimasi selesai
    handled_by TEXT,                      -- user_id pegawai
    commission_rate REAL NOT NULL DEFAULT 0,
    commission_amount INTEGER NOT NULL DEFAULT 0,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (outlet_id) REFERENCES outlets(id) ON DELETE CASCADE,
    FOREIGN KEY (handled_by) REFERENCES users(id) ON DELETE SET NULL
);

-- 11. EXPENSES / KEUANGAN OUTLET (Owner)
CREATE TABLE IF NOT EXISTS expenses (
    id TEXT PRIMARY KEY,
    outlet_id TEXT NOT NULL,
    title TEXT NOT NULL,
    amount_idr INTEGER NOT NULL,
    expense_date TEXT NOT NULL,
    recorded_by TEXT,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (outlet_id) REFERENCES outlets(id) ON DELETE CASCADE,
    FOREIGN KEY (recorded_by) REFERENCES users(id) ON DELETE SET NULL
);

-- 12. NOTIFICATIONS / NOTIFIKASI APLIKASI
CREATE TABLE IF NOT EXISTS notifications (
    id TEXT PRIMARY KEY,
    target_role TEXT CHECK (target_role IN ('all', 'superadmin', 'owner', 'pegawai')) DEFAULT 'owner',
    outlet_id TEXT,                       -- NULL jika notif global / superadmin
    user_id TEXT,                         -- NULL jika broadcast per role/outlet
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    is_read INTEGER NOT NULL DEFAULT 0,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 13. AUDIT LOGS / DATA KEAMANAN (Super Admin)
CREATE TABLE IF NOT EXISTS audit_logs (
    id TEXT PRIMARY KEY,
    actor_user_id TEXT,
    actor_role TEXT,
    action TEXT NOT NULL,                 -- LOGIN, REGISTER, UPDATE_OWNER, UPDATE_EMPLOYEE, PAYMENT_PAID, dll.
    target_table TEXT,
    target_id TEXT,
    ip_address TEXT,
    detail TEXT,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- INDEKS PERFORMA
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);
CREATE INDEX IF NOT EXISTS idx_orders_outlet ON orders(outlet_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_employees_outlet ON employees(outlet_id);
CREATE INDEX IF NOT EXISTS idx_subscriptions_owner ON subscriptions(owner_id);
CREATE INDEX IF NOT EXISTS idx_payments_owner ON payments(owner_id);
CREATE INDEX IF NOT EXISTS idx_notifications_outlet ON notifications(outlet_id, is_read);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created ON audit_logs(created_at);
