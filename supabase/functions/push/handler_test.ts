import { handle, type Push, type Result, toMessage, toResult } from "./handler.ts";

const push = (token: string): Push => ({
  token,
  title: "Pesanan baru",
  body: "Rp 25.000 - 1 produk",
  data: { order_id: "o1", type: "new_order" },
});

async function call(secret: string | null, results: Result[] | Error = []) {
  const deleted: string[] = [], sent: string[] = [];
  const res = await handle(
    new Request("http://x", {
      method: "POST",
      headers: secret === null ? {} : { "x-push-secret": secret },
      body: JSON.stringify([push("a"), push("b"), push("c")]),
    }),
    {
      secretMatches: (s) => Promise.resolve(s === "right"),
      sendAll: (pushes) => {
        if (results instanceof Error) return Promise.reject(results);
        sent.push(...pushes.map((p) => p.token));
        return Promise.resolve(results);
      },
      deleteTokens: (tokens) => (deleted.push(...tokens), Promise.resolve()),
    },
  );
  return [res.status, await res.json(), sent, deleted];
}

function eq(actual: unknown, expected: unknown) {
  const [a, b] = [JSON.stringify(actual), JSON.stringify(expected)];
  if (a !== b) throw new Error(`expected ${b}, got ${a}`);
}

Deno.test("sends nothing without the right secret", async () => {
  eq(await call(null), [401, { error: "unauthorized" }, [], []]);
  eq(await call("wrong"), [401, { error: "unauthorized" }, [], []]);
});

Deno.test("deletes only the dead tokens", async () => {
  eq(await call("right", ["sent", "dead", "failed"]), [
    200,
    { sent: 1, dead: 1, failed: 1 },
    ["a", "b", "c"],
    ["b"],
  ]);
});

Deno.test("reports a failure without leaking the reason", async () => {
  eq(await call("right", new Error("secret detail")), [502, { error: "push_failed" }, [], []]);
});

Deno.test("reads FCM's answer", () => {
  const error = (errorCode: string) => ({ error: { details: [{ errorCode }] } });
  eq(toResult(200, { name: "x" }), "sent");
  eq(toResult(404, error("UNREGISTERED")), "dead");
  eq(toResult(400, error("INVALID_ARGUMENT")), "failed");
  eq(toResult(403, error("SENDER_ID_MISMATCH")), "failed");
  eq(toResult(503, null), "failed");
});

Deno.test("a repeated notice replaces the earlier one", () => {
  const notification = (p: Push) =>
    (toMessage(p).message.android as { notification?: unknown }).notification;
  eq(notification(push("a")), { channel_id: "order_channel", tag: "o1:new_order" });
  eq(notification({ ...push("a"), data: {} }), { channel_id: "order_channel" });
});

Deno.test("an alarm is left to the app, and is not delivered late", () => {
  const alarm = { ...push("a"), data: { order_id: "o1", type: "shop_alarm" } };
  eq(toMessage(alarm).message.notification, { title: alarm.title, body: alarm.body }); // an older app
  eq(toMessage({ ...push("a"), rings: true }).message.data, push("a").data); // not an alarm
  eq(toMessage({ ...alarm, rings: true }), {
    message: {
      token: "a",
      data: {
        order_id: "o1",
        type: "shop_alarm",
        title: "Pesanan baru",
        body: "Rp 25.000 - 1 produk",
      },
      android: { priority: "HIGH", ttl: "45s" },
    },
  });
  const short = { ...alarm, data: { ...alarm.data, seconds: "30" }, rings: true };
  eq(toMessage(short).message.android, { priority: "HIGH", ttl: "30s" });
});
