import { googleToken, PROJECT_ID } from "../_shared/google.ts";

/** One phone to notify, as written by `private.send_push()`. */
export type Push = {
  token: string;
  title: string;
  body: string;
  data: Record<string, string>;
  /** Whether the app on this phone can ring by itself. */
  rings?: boolean;
};

/** `dead`: the app is gone from that phone, so its token will never work again. */
export type Result = "sent" | "dead" | "failed";

export type Tools = {
  secretMatches: (secret: string) => Promise<boolean>;
  sendAll: (pushes: Push[]) => Promise<Result[]>;
  deleteTokens: (tokens: string[]) => Promise<void>;
};

/** Sends what the database asks for. Only the database knows the secret. */
export async function handle(req: Request, tools: Tools): Promise<Response> {
  if (req.method !== "POST") return Response.json({ error: "method_not_allowed" }, { status: 405 });
  const secret = req.headers.get("x-push-secret");
  try {
    if (!secret || !(await tools.secretMatches(secret))) {
      return Response.json({ error: "unauthorized" }, { status: 401 });
    }
    const pushes: Push[] = await req.json();
    const results = await tools.sendAll(pushes);
    const dead = pushes.filter((_, i) => results[i] === "dead").map((p) => p.token);
    if (dead.length > 0) await tools.deleteTokens(dead);
    const count = (r: Result) => results.filter((x) => x === r).length;
    return Response.json({ sent: count("sent"), dead: count("dead"), failed: count("failed") });
  } catch (e) {
    console.error("push failed:", (e as Error).message);
    return Response.json({ error: "push_failed" }, { status: 502 });
  }
}

/** For a courier and for a shop. */
const ALARMS = ["order_alarm", "shop_alarm"];

/** How long the app rings for an order. After that the message is of no use to a phone that was offline. */
const ALARM_TTL = "45s";

/** The FCM message for one phone. A newer one with the same tag replaces the older on screen. */
export const toMessage = ({ token, title, body, data, rings }: Push) => ({
  // Without `notification` the app is woken and rings itself, also when it is closed. ADR-0017.
  message: rings && ALARMS.includes(data.type)
    ? { token, data: { ...data, title, body }, android: { priority: "HIGH", ttl: ALARM_TTL } }
    : {
      token,
      notification: { title, body },
      data,
      android: {
        priority: "HIGH",
        notification: {
          channel_id: "order_channel",
          tag: data.order_id && `${data.order_id}:${data.type}`,
        },
      },
    },
});

export function toResult(status: number, body: unknown): Result {
  if (status === 200) return "sent";
  // Only this code means the token is dead. A bad request can also be our own mistake.
  const details = (body as { error?: { details?: { errorCode?: string }[] } })?.error?.details;
  return details?.some((d) => d.errorCode === "UNREGISTERED") ? "dead" : "failed";
}

// ponytail: a failed send is not retried; the notification still shows in the app's list.
export async function sendAll(pushes: Push[]): Promise<Result[]> {
  const access = await googleToken("https://www.googleapis.com/auth/firebase.messaging");
  const send = async (push: Push): Promise<Result> => {
    try {
      const res = await fetch(
        `https://fcm.googleapis.com/v1/projects/${PROJECT_ID}/messages:send`,
        {
          method: "POST",
          headers: { authorization: `Bearer ${access}`, "content-type": "application/json" },
          body: JSON.stringify(toMessage(push)),
        },
      );
      const body = await res.json();
      const result = toResult(res.status, body);
      if (result === "failed") console.error(`fcm: HTTP ${res.status} ${body?.error?.message}`);
      return result;
    } catch (e) {
      console.error("fcm:", (e as Error).message);
      return "failed";
    }
  };
  const results: Result[] = [];
  for (let i = 0; i < pushes.length; i += 50) {
    results.push(...await Promise.all(pushes.slice(i, i + 50).map(send)));
  }
  return results;
}

async function database(path: string, init: RequestInit): Promise<Response> {
  const res = await fetch(`${Deno.env.get("SUPABASE_URL")}/rest/v1/${path}`, {
    ...init,
    headers: {
      apikey: JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS")!).default,
      "content-type": "application/json",
    },
  });
  if (!res.ok) throw new Error(`database: HTTP ${res.status}`);
  return res;
}

export async function secretMatches(secret: string): Promise<boolean> {
  const res = await database("rpc/push_secret_matches", {
    method: "POST",
    body: JSON.stringify({ p_secret: secret }),
  });
  return await res.json() === true;
}

export async function deleteTokens(tokens: string[]): Promise<void> {
  // One by one, so a long list never outgrows the address.
  await Promise.all(
    tokens.map((token) =>
      database(`device_tokens?token=eq.${encodeURIComponent(token)}`, { method: "DELETE" })
    ),
  );
}
