import { hashPassword, createSessionCookie, json } from "../../_lib/auth.js";

export async function onRequestPost({ request, env }) {
  try {
    const body = await request.json();
    const name = (body.name || "").trim();
    const email = (body.email || "").trim().toLowerCase();
    const phone = (body.phone || "").replace(/[^0-9]/g, "");
    const password = body.password || "";
    const outletName = (body.outlet_name || "").trim() || `${name} Laundry`;
    const outletAddress = (body.outlet_address || "").trim() || "Alamat belum diisi";

    if (!name || !phone || password.length < 6) {
      return json({ ok: false, error: "Nama, No. WA, dan password (min. 6 karakter) wajib diisi." }, 400);
    }

    const exists = await env.DB.prepare("SELECT id FROM users WHERE phone = ? OR (email IS NOT NULL AND email = ?)").bind(phone, email || null).first();
    if (exists) {
      return json({ ok: false, error: "No. WA atau email sudah terdaftar." }, 409);
    }

    const userId = "usr-" + crypto.randomUUID().slice(0, 8);
    const outletId = "out-" + crypto.randomUUID().slice(0, 8);
    const subId = "sub-" + crypto.randomUUID().slice(0, 8);
    const pwHash = await hashPassword(password);

    await env.DB.batch([
      env.DB.prepare("INSERT INTO users (id, name, email, phone, password_hash, role) VALUES (?, ?, ?, ?, ?, 'owner')")
        .bind(userId, name, email || null, phone, pwHash),
      env.DB.prepare("INSERT INTO outlets (id, owner_id, name, address, phone_wa) VALUES (?, ?, ?, ?, ?)")
        .bind(outletId, userId, outletName, outletAddress, phone),
      env.DB.prepare("INSERT INTO subscriptions (id, owner_id, plan_type, status, max_outlets, price_idr, expires_at) VALUES (?, ?, 'trial', 'active', 1, 0, datetime('now', '+15 days'))")
        .bind(subId, userId),
      env.DB.prepare("INSERT INTO services (id, outlet_id, name, unit, price_idr, duration_hours) VALUES (?, ?, 'Cuci Komplit Reguler', 'Kg', 8000, 48)")
        .bind("srv-" + crypto.randomUUID().slice(0, 8), outletId),
      env.DB.prepare("INSERT INTO services (id, outlet_id, name, unit, price_idr, duration_hours) VALUES (?, ?, 'Cuci Komplit Express', 'Kg', 15000, 12)")
        .bind("srv-" + crypto.randomUUID().slice(0, 8), outletId),
    ]);

    const cookie = await createSessionCookie({ id: userId, role: "owner", name, outlet_id: outletId, owner_id: userId }, env);
    return json({ ok: true, user: { id: userId, name, role: "owner", outlet_id: outletId } }, 201, { "Set-Cookie": cookie });
  } catch (err) {
    return json({ ok: false, error: err.message }, 500);
  }
}
