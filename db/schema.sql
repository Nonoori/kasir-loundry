-- ==========================================================
-- SKEMA DATABASE CLOUDFLARE D1 - EDOBI SAAS V3 (MULTI-TENANT)
-- ==========================================================
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    email TEXT UNIQUE,
    phone TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL, -- format: pbkdf2$salt$hash
    role TEXT NOT NULL CHECK (role IN ('superadmin', 'owner', 'pegawai')),
    is_active INTEGER NOT NULL DEFAULT 1,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS outlets (
    id TEXT PRIMARY KEY,
    owner_id TEXT NOT NULL,
    name TEXT NOT NULL,
    address TEXT NOT NULL,
    phone_wa TEXT NOT NULL,
    open_hours TEXT DEFAULT '08:00 - 21:00',
    receipt_footer TEXT DEFAULT 'Terima kasih telah mencuci. Powered by edobi.id',
    printer_paper_mm INTEGER DEFAULT 58,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS employees (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    outlet_id TEXT NOT NULL,
    position TEXT NOT NULL DEFAULT 'Kasir',
    commission_rate REAL NOT NULL DEFAULT 5.0,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    joined_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (outlet_id) REFERENCES outlets(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS subscriptions (
    id TEXT PRIMARY KEY,
    owner_id TEXT NOT NULL,
    plan_type TEXT NOT NULL CHECK (plan_type IN ('trial', 'premium')),
    status TEXT NOT NULL CHECK (status IN ('active', 'expired', 'pending')),
    max_outlets INTEGER NOT NULL DEFAULT 1,
    price_idr INTEGER NOT NULL DEFAULT 0,
    payment_method TEXT DEFAULT 'free_trial',
    started_at TEXT NOT NULL DEFAULT (datetime('now')),
    expires_at TEXT NOT NULL,
    is_extendable INTEGER NOT NULL DEFAULT 0,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE
);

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

CREATE TABLE IF NOT EXISTS orders (
    id TEXT PRIMARY KEY,
    order_code TEXT UNIQUE NOT NULL,
    outlet_id TEXT NOT NULL,
    customer_name TEXT NOT NULL,
    customer_phone TEXT,
    service_id TEXT,
    service_name TEXT NOT NULL,
    qty REAL NOT NULL,
    unit TEXT NOT NULL DEFAULT 'Kg',
    total_price INTEGER NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('Antrian', 'Proses', 'Siap Ambil', 'Selesai', 'Batal')) DEFAULT 'Antrian',
    payment_status TEXT NOT NULL CHECK (payment_status IN ('Belum Lunas', 'Lunas')) DEFAULT 'Lunas',
    paid_at TEXT,
    order_date TEXT NOT NULL,
    est_done_date TEXT NOT NULL,
    handled_by TEXT,
    commission_rate REAL NOT NULL DEFAULT 0,
    commission_amount INTEGER NOT NULL DEFAULT 0,
    is_dummy INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (outlet_id) REFERENCES outlets(id) ON DELETE CASCADE,
    FOREIGN KEY (handled_by) REFERENCES users(id) ON DELETE SET NULL
);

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

CREATE INDEX IF NOT EXISTS idx_orders_outlet ON orders(outlet_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_employees_outlet ON employees(outlet_id);
CREATE INDEX IF NOT EXISTS idx_subscriptions_owner ON subscriptions(owner_id);
