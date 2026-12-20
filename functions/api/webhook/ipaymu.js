import { json } from "../../_lib/auth.js";

/**
 * Helper SHA-256 hex (Web Crypto API)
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
 * Parse body webhook iPaymu (mendukung application/x-www-form-urlencoded & JSON)
 */
async function parseWebhookBody(request) {
  const contentType = (request.headers.get("Content-Type") || "").toLowerCase();
  if (contentType.includes("application/json")) {
    return await request.json();
  }
  const text = await request.text();
  const params = new URLSearchParams(text);
  const obj = {};
  for (const [k, v] of params.entries()) obj[k] = v;
  return obj;
}

/**
 * POST /api/webhook/ipaymu
 * 1. Menerima callback notifyUrl dari iPaymu
 * 2. Melakukan DOUBLE-CHECK langsung ke API Check Transaction iPaymu (Anti-Spoofing)
 * 3. Mengaktifkan paket Premium (30 hari, maks 5 outlet) secara idempoten di D1
 */
export async function onRequestPost({ request, env }) {
  const va = env.IPAYMU_VA;
  const apiKey = env.IPAYMU_API_KEY;
  const baseUrl = (env.IPAYMU_BASE_URL || "https://sandbox.ipaymu.com").replace(/\/$/, "");

  if (!va || !apiKey) {
    return json({ ok: false, error: "IPAYMU_VA / IPAYMU_API_KEY belum dikonfigurasi." }, 500);
  }

  try {
    const payload = await parseWebhookBody(request);
    const trxId = String(payload.trx_id || "").trim();
    const referenceId = String(payload.reference_id || "").trim();

    if (!trxId || !referenceId) {
      return json({ ok: false, error: "trx_id atau reference_id tidak ditemukan di payload." }, 400);
    }

    // Format reference_id dari create.js: EDOBI-{ownerId}-{timestamp}
    const refMatch = referenceId.match(/^EDOBI-(.+)-(\d+)$/);
    if (!refMatch) {
      return json({ ok: false, error: "Format reference_id tidak dikenali." }, 400);
    }
    const ownerId = refMatch[1];

    // Idempoten check: jika referenceId sudah pernah diaktifkan, langsung balas OK
    const existingSub = await env.DB.prepare(
      "SELECT id, payment_method, expires_at FROM subscriptions WHERE owner_id = ? LIMIT 1"
    )
      .bind(ownerId)
      .first();

    if (!existingSub) {
      return json({ ok: false, error: "Subscription owner tidak ditemukan." }, 404);
    }

    if (existingSub.payment_method === `ipaymu_paid:${referenceId}`) {
      return json({ ok: true, message: "Transaksi sudah pernah diproses sebelumnya (idempoten)." });
    }

    // DOUBLE-CHECK langsung ke API iPaymu Check Transaction (/api/v2/transaction)
    const checkBody = JSON.stringify({ transactionId: trxId });
    const bodyHash = (await sha256Hex(checkBody)).toLowerCase();
    const stringToSign = `POST:${va}:${bodyHash}:${apiKey}`;
    const signature = await hmacSha256Hex(apiKey, stringToSign);
    const timestamp = getTimestamp();

    const checkRes = await fetch(`${baseUrl}/api/v2/transaction`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Accept: "application/json",
        va: va,
        signature: signature,
        timestamp: timestamp,
      },
      body: checkBody,
    });

    const checkResult = await checkRes.json();
    const trxData = checkResult && checkResult.Data ? checkResult.Data : null;

    if (!checkRes.ok || !trxData) {
      return json({ ok: false, error: "Gagal memverifikasi transaksi ke iPaymu." }, 502);
    }

    // Pastikan status transaksi di iPaymu benar-benar BERHASIL (Status == 1) dan nominal >= 55000
    const statusCode = Number(trxData.Status);
    const paidAmount = Number(trxData.Amount || 0);
    const expectedAmount = 55000;

    if (statusCode !== 1) {
      return json({ ok: false, message: `Transaksi belum lunas (status: ${statusCode}).` }, 200);
    }

    if (paidAmount < expectedAmount) {
      return json(
        { ok: false, error: `Nominal pembayaran kurang: diterima Rp ${paidAmount}, seharusnya Rp ${expectedAmount}.` },
        400
      );
    }

    // Aktifkan / perpanjang langganan Premium +30 hari (maksimal 5 outlet)
    await env.DB.prepare(
      `UPDATE subscriptions
       SET plan_type = 'premium',
           status = 'active',
           max_outlets = 5,
           price_idr = ?,
           payment_method = ?,
           is_extendable = 1,
           expires_at = CASE
             WHEN expires_at > datetime('now') THEN datetime(expires_at, '+30 days')
             ELSE datetime('now', '+30 days')
           END
       WHERE owner_id = ?`
    )
      .bind(expectedAmount, `ipaymu_paid:${referenceId}`, ownerId)
      .run();

    return json({
      ok: true,
      owner_id: ownerId,
      reference_id: referenceId,
      trx_id: trxId,
      plan_type: "premium",
      message: "Pembayaran terverifikasi. Paket Premium aktif (+30 hari).",
    });
  } catch (err) {
    return json({ ok: false, error: err.message }, 500);
  }
}
