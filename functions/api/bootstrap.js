export async function onRequestGet(context) {
  const { env } = context;
  try {
    const [outlets, services, orders, expenses, subscriptions, employees, users] = await Promise.all([
      env.DB.prepare("SELECT * FROM outlets").all(),
      env.DB.prepare("SELECT * FROM services WHERE is_active = 1").all(),
      env.DB.prepare("SELECT * FROM orders ORDER BY created_at DESC").all(),
      env.DB.prepare("SELECT * FROM expenses ORDER BY created_at DESC").all(),
      env.DB.prepare("SELECT * FROM subscriptions ORDER BY started_at DESC").all(),
      env.DB.prepare("SELECT e.*, u.name, u.phone, u.email, u.role FROM employees e JOIN users u ON e.user_id = u.id").all(),
      env.DB.prepare("SELECT id, name, email, phone, role, is_active FROM users").all()
    ]);

    return new Response(JSON.stringify({
      ok: true,
      data: {
        outlets: outlets.results,
        services: services.results,
        orders: orders.results,
        expenses: expenses.results,
        subscriptions: subscriptions.results,
        employees: employees.results,
        users: users.results
      }
    }), { headers: { "Content-Type": "application/json" } });
  } catch (err) {
    return new Response(JSON.stringify({ ok: false, error: err.message }), {
      status: 500,
      headers: { "Content-Type": "application/json" }
    });
  }
}
