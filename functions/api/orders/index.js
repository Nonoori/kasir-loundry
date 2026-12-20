import { getSession, json } from "../../_lib/auth.js";

export async function onRequestGet({ request, env }) {
  const session = await getSession(request, env);
  if (!session || !session.outlet_id) return json({ ok: false, error: "Unauthorized" }, 401);
  const res = await env.DB.prepare("SELECT * FROM orders WHERE outlet_id = ? ORDER BY created_at DESC LIMIT 200").bind(session.outlet_id).all();
  return json({ ok: true, orders: res.results });
}

export async function onRequestPost({ request, env }) {
  const session = await getSession(request, env);
  if (!session || !session.outlet_id) return json({ ok: false, error: "Unauthorized" }, 401);

  try {
    // Cek masa aktif langganan (read-only jika expired)
    const sub = await env.DB.prepare("SELECT * FROM subscriptions WHERE owner_id = ? ORDER BY started_at DESC LIMIT 1").bind(session.owner_id).first();
    if (sub && sub.expires_at && new Date(sub.expires_at) < new Date()) {
      return json({ ok: false, error: "Masa aktif langganan habis. Silakan perpanjang paket Premium." }, 402);
    }

    const body = await request.json();
    const customerName = (body.customer_name || "").trim();
    const customerPhone = (body.customer_phone || "").replace(/[^0-9]/g, "");
    const serviceId = body.service_id;
    const qty = Number(body.qty || 0);
    const handledBy = body.handled_by || session.uid;
    const paymentStatus = body.payment_status === "Belum Lunas" ? "Belum Lunas" : "Lunas";

    if (!customerName || !serviceId || qty <= 0) {
      return json({ ok: false, error: "Data order tidak lengkap." }, 400);
    }

    const service = await env.DB.prepare("SELECT * FROM services WHERE id = ? AND outlet_id = ?").bind(serviceId, session.outlet_id).first();
    if (!service) return json({ ok: false, error: "Layanan tidak ditemukan di outlet Anda." }, 404);

    // Hitung total & komisi di sisi server (anti-manipulasi client)
    const emp = await env.DB.prepare("SELECT commission_rate FROM employees WHERE user_id = ? AND outlet_id = ?").bind(handledBy, session.outlet_id).first();
    const rate = emp ? Number(emp.commission_rate) : 0;
    const totalPrice = Math.round(service.price_idr * qty);
    const commissionAmount = Math.round(totalPrice * (rate / 100));

    const now = new Date();
    const est = new Date(now.getTime() + (service.duration_hours || 24) * 3600000);
    const fmt = d => `${String(d.getDate()).padStart(2, "0")}/${String(d.getMonth() + 1).padStart(2, "0")}/${d.getFullYear()}`;

    const id = "ord-" + crypto.randomUUID().slice(0, 8);
    const code = "ORD-" + String(Date.now()).slice(-5);

    await env.DB.prepare(
      `INSERT INTO orders (id, order_code, outlet_id, customer_name, customer_phone, service_id, service_name, qty, unit, total_price, status, payment_status, paid_at, order_date, est_done_date, handled_by, commission_rate, commission_amount)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Antrian', ?, ?, ?, ?, ?, ?, ?)`
    ).bind(
      id, code, session.outlet_id, customerName, customerPhone, service.id, service.name, qty, service.unit,
      totalPrice, paymentStatus, paymentStatus === "Lunas" ? new Date().toISOString() : null,
      fmt(now), fmt(est), handledBy, rate, commissionAmount
    ).run();

    return json({ ok: true, id, order_code: code, total_price: totalPrice, commission_amount: commissionAmount }, 201);
  } catch (err) {
    return json({ ok: false, error: err.message }, 500);
  }
}
