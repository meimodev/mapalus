import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose";
import { PROJECT_ID } from "../_shared/google.ts";
import { handle } from "./handler.ts";

const ours = await generateKeyPair("RS256");
const theirs = await generateKeyPair("RS256");
const keys = createLocalJWKSet({
  keys: [{ ...(await exportJWK(ours.publicKey)), kid: "k", alg: "RS256" }],
});

function token(claims: Record<string, unknown> = {}, { key = ours.privateKey, exp = "1h" } = {}) {
  return new SignJWT({
    iss: `https://securetoken.google.com/${PROJECT_ID}`,
    aud: PROJECT_ID,
    sub: "user-1",
    ...claims,
  }).setProtectedHeader({ alg: "RS256", kid: "k" }).setIssuedAt().setExpirationTime(exp).sign(key);
}

async function call(jwt?: string, setRole?: (uid: string) => Promise<void>) {
  const updated: string[] = [];
  const res = await handle(
    new Request("http://x", {
      method: "POST",
      headers: jwt ? { authorization: `Bearer ${jwt}` } : {},
      body: JSON.stringify({ uid: "victim" }),
    }),
    keys,
    setRole ?? ((uid) => (updated.push(uid), Promise.resolve())),
  );
  return { status: res.status, body: await res.json(), updated };
}

function eq(actual: unknown, expected: unknown) {
  const [a, b] = [JSON.stringify(actual), JSON.stringify(expected)];
  if (a !== b) throw new Error(`expected ${b}, got ${a}`);
}

Deno.test("labels only the account in the token, never one from the body", async () => {
  const r = await call(await token());
  eq([r.status, r.body, r.updated], [200, { changed: true }, ["user-1"]]);
});

Deno.test("does nothing when the role is already there", async () => {
  const r = await call(await token({ role: "authenticated" }));
  eq([r.status, r.body, r.updated], [200, { changed: false }, []]);
});

Deno.test("rejects bad tokens", async () => {
  const unsigned = `${btoa('{"alg":"none"}')}.${btoa('{"sub":"user-1"}')}.`;
  for (
    const jwt of [
      undefined,
      "garbage",
      unsigned,
      await token({}, { key: theirs.privateKey }),
      await token({}, { exp: "-1m" }),
      await token({ sub: "" }),
      await token({ aud: "other-project" }),
      await token({ iss: "https://securetoken.google.com/other-project" }),
    ]
  ) {
    const r = await call(jwt);
    eq([r.status, r.updated], [401, []]);
  }
});

Deno.test("reports a failed update without leaking the reason", async () => {
  const r = await call(await token(), () => Promise.reject(new Error("secret detail")));
  eq([r.status, r.body], [502, { error: "set_role_failed" }]);
});
