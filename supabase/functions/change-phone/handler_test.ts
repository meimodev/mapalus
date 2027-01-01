import { handle, Refused, toError } from "./handler.ts";

function eq(actual: unknown, expected: unknown) {
  const [a, b] = [JSON.stringify(actual), JSON.stringify(expected)];
  if (a !== b) throw new Error(`expected ${b}, got ${a}`);
}

/** Calls the function, with [fail] thrown at one step. Returns the answer and the steps that ran. */
async function call(body: unknown, fail: { at?: string; error?: Error } = {}) {
  const steps: unknown[] = [];
  const run = (name: string, ...args: unknown[]) => {
    steps.push([name, ...args]);
    if (fail.at === name) throw fail.error;
    return Promise.resolve();
  };
  const res = await handle(
    new Request("http://x", { method: "POST", body: JSON.stringify(body) }),
    {
      rpc: async (_, name, params) => {
        await run(name, params);
        return name === "start_phone_change" ? "id-1" : null;
      },
      setPhone: (uid, phone) => run("firebase", uid, phone),
    },
  );
  return { status: res.status, body: await res.json(), steps };
}

const body = { user_id: "courier", phone: "+6281100000001" };
const start = ["start_phone_change", { p_user_id: "courier", p_phone: "+6281100000001" }];
const firebase = ["firebase", "courier", "+6281100000001"];

Deno.test("on record first, then Firebase, then the database", async () => {
  const r = await call(body);
  eq([r.status, r.body], [200, { changed: true }]);
  eq(r.steps, [start, firebase, ["finish_phone_change", { p_id: "id-1" }]]);
});

Deno.test("who the database refuses never reaches Firebase", async () => {
  for (const error of [new Refused("not_admin"), new Error("HTTP 401")]) {
    const r = await call(body, { at: "start_phone_change", error });
    eq(r.steps, [start]);
    eq([r.status, r.body], error instanceof Refused
      ? [400, { error: "not_admin" }]
      : [502, { error: "phone_change_failed" }]);
  }
});

Deno.test("a number of another account changes nothing in the database", async () => {
  const error = toError(400, { error: { message: "PHONE_NUMBER_EXISTS" } });
  const r = await call(body, { at: "firebase", error });
  eq([r.status, r.body, r.steps], [400, { error: "phone_taken" }, [start, firebase]]);
});

Deno.test("half done is said, without the reason", async () => {
  const r = await call(body, { at: "finish_phone_change", error: new Error("secret detail") });
  eq([r.status, r.body], [502, { error: "phone_change_unfinished" }]);
});

Deno.test("asks for both values", async () => {
  for (const bad of [null, {}, { user_id: "x" }, { user_id: 1, phone: "+62" }, "x"]) {
    const r = await call(bad);
    eq([r.status, r.steps], [400, []]);
  }
});
