import { getSession, json } from "../_lib/auth.js";

export async function onRequestGet({ request, env }) {
  const session = await getSession(request, env);
  if (!session) return json({ ok: false, error: "Silakan login terlebih dahulu." }, 401);

  try {
    if (session.role === "superadmin") {
      const [outlets, users, subscriptions, orders] = await Promise.all([
        env.DB.prepare("SELECT * FROM outlets ORDER BY created_at DESC").all(),
        env.DB.prepare("SELECT id, name, email, phone, role, is_active, created_at FROM users ORDER BY created_at DESC").all(),
        env.DB.prepare("SELECT * FROM subscriptions ORDER BY started_at DESC").all(),
        env.DB.prepare("SELECT * FROM orders ORDER BY created_at DESC LIMIT 100").all(),
      ]);
      return json({ ok: true, role: "superadmin", data: { outlets: outlets.results, users: users.results, subscriptions: subscriptions.results, orders: orders.results } });
    }

    // Isolasi ketat berdasarkan outlet_id milik session
    const outletId = session.outlet_id;
    if (!outletId) return json({ ok: false, error: "Outlet tidak ditemukan." }, 404);

    const [outlet, services, orders, expenses, employees, subscription] = await Promise.all([
      env.DB.prepare("SELECT * FROM outlets WHERE id = ?").bind(outletId).first(),
      env.DB.prepare("SELECT * FROM services WHERE outlet_id = ? AND is_active = 1").bind(outletId).all(),
      env.DB.prepare("SELECT * FROM orders WHERE outlet_id = ? ORDER BY created_at DESC LIMIT 200").bind(outletId).all(),
      env.DB.prepare("SELECT * FROM expenses WHERE outlet_id = ? ORDER BY created_at DESC LIMIT 100").bind(outletId).all(),
      env.DB.prepare("SELECT e.*, u.name, u.phone, u.email FROM employees e JOIN users u ON e.user_id = u.id WHERE e.outlet_id = ?").bind(outletId).all(),
      env.DB.prepare("SELECT * FROM subscriptions WHERE owner_id = ? ORDER BY started_at DESC LIMIT 1").bind(session.owner_id).first(),
    ]);

    return json({
      ok: true,
      user: session,
      data: {
        outlet,
        services: services.results,
        orders: orders.results,
        expenses: expenses.results,
        employees: employees.results,
        subscription
      }
    });
  } catch (err) {
    return json({ ok: false, error: err.message }, 500);
  }
}
