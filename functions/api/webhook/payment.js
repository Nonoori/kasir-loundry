import { json } from "../../_lib/auth.js";

export async function onRequestPost({ request, env }) {
  try {
    const token = request.headers.get("X-Webhook-Token") || "";
    if (!env.WEBHOOK_SECRET || token !== env.WEBHOOK_SECRET) {
      return json({ ok: false, error: "Forbidden: Invalid webhook token" }, 403);
    }

    const { owner_id, plan_type, payment_method } = await request.json();
    if (!owner_id || plan_type !== "premium") {
      return json({ ok: false, error: "Payload tidak valid." }, 400);
    }

    await env.DB.prepare(
      `UPDATE subscriptions
       SET plan_type = 'premium', status = 'active', max_outlets = 5, price_idr = 55000,
           payment_method = ?, is_extendable = 1, expires_at = datetime('now', '+30 days')
       WHERE owner_id = ?`
    ).bind(payment_method || "qris", owner_id).run();

    return json({ ok: true, message: "Langganan owner berhasil diupgrade ke Premium (30 hari)." });
  } catch (err) {
    return json({ ok: false, error: err.message }, 500);
  }
}
