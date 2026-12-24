import { jwtVerify, type JWTVerifyGetKey } from "jose";
import { googleToken, PROJECT_ID } from "../_shared/google.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const reply = (status: number, body: Record<string, unknown>) =>
  Response.json(body, { status, headers: cors });

/** Gives the caller's own Firebase account the `authenticated` role that Supabase requires. */
export async function handle(
  req: Request,
  keys: JWTVerifyGetKey,
  setRole: (uid: string) => Promise<void>,
): Promise<Response> {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });

  const token = req.headers.get("authorization")?.match(/^Bearer (.+)$/i)?.[1];
  if (!token) return reply(401, { error: "missing_token" });

  let uid: string, role: unknown;
  try {
    const { payload } = await jwtVerify(token, keys, {
      algorithms: ["RS256"],
      issuer: `https://securetoken.google.com/${PROJECT_ID}`,
      audience: PROJECT_ID,
      requiredClaims: ["sub", "exp"],
    });
    if (!payload.sub) throw new Error("empty sub");
    uid = payload.sub;
    role = payload.role;
  } catch (e) {
    console.warn("token rejected:", (e as Error).message);
    return reply(401, { error: "invalid_token" });
  }

  if (role === "authenticated") return reply(200, { changed: false });

  try {
    await setRole(uid);
  } catch (e) {
    console.error("set role failed:", (e as Error).message);
    return reply(502, { error: "set_role_failed" });
  }
  return reply(200, { changed: true });
}

/** Writes the claim through Google's API, using the FIREBASE_SERVICE_ACCOUNT secret. */
export async function setRoleClaim(uid: string): Promise<void> {
  const token = await googleToken("https://www.googleapis.com/auth/identitytoolkit");

  // Replaces all custom claims on the account. Fine while `role` is the only one we set.
  const update = await fetch(
    `https://identitytoolkit.googleapis.com/v1/projects/${PROJECT_ID}/accounts:update`,
    {
      method: "POST",
      headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
      body: JSON.stringify({
        localId: uid,
        customAttributes: JSON.stringify({ role: "authenticated" }),
      }),
    },
  );
  if (!update.ok) throw new Error(`set claim: HTTP ${update.status}`);
}
