-- ==========================================================
-- HAPUS SEMUA DATA DUMMY (is_dummy = 1) - V4
-- ==========================================================
PRAGMA foreign_keys = OFF;
DELETE FROM audit_logs WHERE is_dummy = 1;
DELETE FROM notifications WHERE is_dummy = 1;
DELETE FROM expenses WHERE is_dummy = 1;
DELETE FROM orders WHERE is_dummy = 1;
DELETE FROM customers WHERE is_dummy = 1;
DELETE FROM services WHERE is_dummy = 1;
DELETE FROM payments WHERE is_dummy = 1;
DELETE FROM subscriptions WHERE is_dummy = 1;
DELETE FROM employees WHERE is_dummy = 1;
DELETE FROM outlets WHERE is_dummy = 1;
DELETE FROM subscription_plans WHERE is_dummy = 1;
DELETE FROM app_settings WHERE is_dummy = 1;
DELETE FROM users WHERE is_dummy = 1;
PRAGMA foreign_keys = ON;
