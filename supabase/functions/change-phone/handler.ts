import { googleToken, PROJECT_ID } from "../_shared/google.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const reply = (status: number, body: Record<string, unknown>) =>
  Response.json(body, { status, headers: cors });

/** An error with a name that the console can show. */
export class Refused extends Error {}

export type Tools = {
  /** Runs a database function as the caller, so the database decides whether they are an admin. */
  rpc: (req: Request, name: string, params: Record<string, unknown>) => Promise<unknown>;
  setPhone: (uid: string, phone: string) => Promise<void>;
};

/** Moves the login of a courier or shop to another number, for an admin. ADR-0022. */
export async function handle(req: Request, { rpc, setPhone }: Tools): Promise<Response> {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });

  const { user_id, phone } = await req.json().catch(() => null) ?? {};
  if (typeof user_id !== "string" || typeof phone !== "string") return reply(400, { error: "bad_request" });

  let step = "start";
  try {
    // Checks the admin and who it is for, and puts it on record, before anything changes.
    const id = await rpc(req, "start_phone_change", { p_user_id: user_id, p_phone: phone });
    step = "firebase";
    await setPhone(user_id, phone);
    step = "finish";
    await rpc(req, "finish_phone_change", { p_id: id });
  } catch (e) {
    if (e instanceof Refused && step !== "finish") return reply(400, { error: e.message });
    console.error(`change phone, ${step}:`, (e as Error).message);
    // Trying again after "unfinished" is safe: Firebase takes the same number twice.
    return reply(502, { error: step === "finish" ? "phone_change_unfinished" : "phone_change_failed" });
  }
  return reply(200, { changed: true });
}

/** With the caller's own login and key, which the database checks. */
export async function rpc(req: Request, name: string, params: Record<string, unknown>): Promise<unknown> {
  const res = await fetch(`${Deno.env.get("SUPABASE_URL")}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: {
      authorization: req.headers.get("authorization") ?? "",
      apikey: req.headers.get("apikey") ?? "",
      "content-type": "application/json",
    },
    body: JSON.stringify(params),
  });
  if (res.ok) return res.status === 204 ? null : await res.json();
  const message = (await res.json().catch(() => null))?.message ?? "";
  if (/^[a-z_]+$/.test(message)) throw new Refused(message);
  throw new Error(`${name}: HTTP ${res.status}`);
}

/** Through Google's API, using the FIREBASE_SERVICE_ACCOUNT secret. */
export async function setPhone(uid: string, phone: string): Promise<void> {
  const token = await googleToken("https://www.googleapis.com/auth/identitytoolkit");
  const res = await fetch(
    `https://identitytoolkit.googleapis.com/v1/projects/${PROJECT_ID}/accounts:update`,
    {
      method: "POST",
      headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
      body: JSON.stringify({
        localId: uid,
        phoneNumber: phone,
        // Signs out every phone, as the old one may be in someone else's hands.
        validSince: String(Math.floor(Date.now() / 1000)),
      }),
    },
  );
  if (!res.ok) throw toError(res.status, await res.json().catch(() => null));
}

export function toError(status: number, body: unknown): Error {
  const message = (body as { error?: { message?: string } } | null)?.error?.message ?? "";
  if (message.startsWith("PHONE_NUMBER_EXISTS")) return new Refused("phone_taken");
  if (message.startsWith("INVALID_PHONE_NUMBER")) return new Refused("phone_invalid");
  return new Error(`set phone: HTTP ${status} ${message}`);
}
