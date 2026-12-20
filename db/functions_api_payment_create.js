import { getSession, json } from "../../_lib/auth.js";

/**
 * Helper SHA-256 hex (Web Crypto API - Cloudflare Workers/Pages kompatibel)
 */
async function sha256Hex(message) {
  const data = new TextEncoder().encode(message);
  const hashBuffer = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(hashBuffer))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

/**
 * Helper HMAC-SHA256 hex untuk Signature iPaymu v2
 * Format stringToSign iPaymu: HTTPMethod:VA:Lowercase(SHA256(RequestBody)):APIKey
 */
async function hmacSha256Hex(key, message) {
  const cryptoKey = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(key),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const sigBuffer = await crypto.subtle.sign(
    "HMAC",
    cryptoKey,
    new TextEncoder().encode(message)
  );
  return Array.from(new Uint8Array(sigBuffer))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

/**
 * Format timestamp YYYYMMDDHHmmss (WIB / UTC sesuai standar iPaymu)
 */
function getTimestamp() {
  const d = new Date();
  const pad = (n) => String(n).padStart(2, "0");
  return (
    d.getUTCFullYear() +
    pad(d.getUTCMonth() + 1) +
    pad(d.getUTCDate()) +
    pad(d.getUTCHours()) +
    pad(d.getUTCMinutes()) +
    pad(d.getUTCSeconds())
  );
}

/**
 * POST /api/payment/create
 * Membuat invoice pembayaran Premium (Rp 55.000/bulan) via iPaymu API v2
 */
export async function onRequestPost({ request, env }) {
  const session = await getSession(request, env);
  if (!session) {
    return json({ ok: false, error: "Silakan login terlebih dahulu." }, 401);
  }
  if (session.role !== "owner" && session.role !== "superadmin") {
    return json({ ok: false, error: "Hanya owner yang dapat melakukan upgrade paket." }, 403);
  }

  const va = env.IPAYMU_VA;
  const apiKey = env.IPAYMU_API_KEY;
  const baseUrl = (env.IPAYMU_BASE_URL || "https://sandbox.ipaymu.com").replace(/\/$/, "");

  if (!va || !apiKey) {
    return json(
      { ok: false, error: "Konfigurasi IPAYMU_VA / IPAYMU_API_KEY belum diisi di Cloudflare Environment Variables." },
      500
    );
  }

  try {
    const ownerId = session.owner_id || session.uid;
    const owner = await env.DB.prepare(
      "SELECT id, name, email, phone FROM users WHERE id = ? LIMIT 1"
    )
      .bind(ownerId)
      .first();

    if (!owner) {
      return json({ ok: false, error: "Data akun owner tidak ditemukan." }, 404);
    }

    const origin = new URL(request.url).origin;
    const price = 55000;
    const referenceId = `EDOBI-${ownerId}-${Date.now()}`;

    // Pastikan kolom pending / payment_method tercatat di D1
    await env.DB.prepare(
      `UPDATE subscriptions
       SET status = CASE WHEN expires_at < datetime('now') THEN 'pending' ELSE status END,
           payment_method = ?
       WHERE owner_id = ?`
    )
      .bind(`ipaymu_pending:${referenceId}`, ownerId)
      .run();

    const payload = {
      product: ["Paket Premium edobi (30 Hari - Maks 5 Outlet)"],
      qty: ["1"],
      price: [String(price)],
      returnUrl: `${origin}/app.html?payment=return&ref=${encodeURIComponent(referenceId)}`,
      cancelUrl: `${origin}/app.html?payment=cancel&ref=${encodeURIComponent(referenceId)}`,
      notifyUrl: `${origin}/api/webhook/ipaymu`,
      referenceId,
      buyerName: owner.name || "Owner Laundry",
      buyerEmail: owner.email || "owner@edobi.id",
      buyerPhone: owner.phone || "6281234567890",
    };

    const bodyString = JSON.stringify(payload);
    const bodyHash = (await sha256Hex(bodyString)).toLowerCase();
    const stringToSign = `POST:${va}:${bodyHash}:${apiKey}`;
    const signature = await hmacSha256Hex(apiKey, stringToSign);
    const timestamp = getTimestamp();

    const ipaymuRes = await fetch(`${baseUrl}/api/v2/payment`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Accept: "application/json",
        va: va,
        signature: signature,
        timestamp: timestamp,
      },
      body: bodyString,
    });

    const result = await ipaymuRes.json();

    if (!ipaymuRes.ok || result.Status !== 200 || !result.Data || !result.Data.Url) {
      return json(
        {
          ok: false,
          error: result.Message || "Gagal membuat link pembayaran iPaymu.",
          detail: result,
        },
        502
      );
    }

    return json({
      ok: true,
      reference_id: referenceId,
      session_id: result.Data.SessionID,
      payment_url: result.Data.Url,
      amount: price,
    });
  } catch (err) {
    return json({ ok: false, error: err.message }, 500);
  }
}
