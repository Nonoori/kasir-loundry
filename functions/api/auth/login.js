import { verifyPassword, hashPassword, createSessionCookie, json } from "../../_lib/auth.js";

export async function onRequestPost({ request, env }) {
  try {
    const { identifier, password } = await request.json();
    const idClean = (identifier || "").trim().toLowerCase();
    const phoneClean = idClean.replace(/[^0-9]/g, "");

    if (!idClean || !password) {
      return json({ ok: false, error: "Email/No. WA dan password wajib diisi." }, 400);
    }

    const user = await env.DB.prepare(
      "SELECT * FROM users WHERE LOWER(email) = ? OR phone = ? LIMIT 1"
    ).bind(idClean, phoneClean || idClean).first();

    if (!user || !(await verifyPassword(password, user.password_hash))) {
      return json({ ok: false, error: "Kredensial tidak valid." }, 401);
    }

    // Upgrade otomatis dari plain: (data dummy) ke PBKDF2 saat login berhasil
    if (user.password_hash.startsWith("plain:")) {
      const upgraded = await hashPassword(password);
      await env.DB.prepare("UPDATE users SET password_hash = ? WHERE id = ?").bind(upgraded, user.id).run();
    }

    let outletId = null;
    let ownerId = null;
    if (user.role === "owner") {
      ownerId = user.id;
      const out = await env.DB.prepare("SELECT id FROM outlets WHERE owner_id = ? LIMIT 1").bind(user.id).first();
      outletId = out ? out.id : null;
    } else if (user.role === "pegawai") {
      const emp = await env.DB.prepare("SELECT outlet_id FROM employees WHERE user_id = ? LIMIT 1").bind(user.id).first();
      if (emp) {
        outletId = emp.outlet_id;
        const out = await env.DB.prepare("SELECT owner_id FROM outlets WHERE id = ?").bind(outletId).first();
        ownerId = out ? out.owner_id : null;
      }
    }

    const cookie = await createSessionCookie({ id: user.id, role: user.role, name: user.name, outlet_id: outletId, owner_id: ownerId }, env);
    return json({ ok: true, user: { id: user.id, name: user.name, role: user.role, outlet_id: outletId } }, 200, { "Set-Cookie": cookie });
  } catch (err) {
    return json({ ok: false, error: err.message }, 500);
  }
}
