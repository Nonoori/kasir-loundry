import { getSession, json } from "../../_lib/auth.js";
export async function onRequestGet({ request, env }) {
  const session = await getSession(request, env);
  if (!session) return json({ ok: false, error: "Unauthorized" }, 401);
  return json({ ok: true, user: session });
}
 
