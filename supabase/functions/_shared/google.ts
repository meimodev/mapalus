import { importPKCS8, SignJWT } from "jose";

export const PROJECT_ID = "mapalus-a26af";

/** Access token for one Google API scope, using the FIREBASE_SERVICE_ACCOUNT secret. */
export async function googleToken(scope: string): Promise<string> {
  const raw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!raw) throw new Error("FIREBASE_SERVICE_ACCOUNT is not set");
  const account = JSON.parse(raw);
  if (account.project_id !== PROJECT_ID) throw new Error("service account is for another project");

  const assertion = await new SignJWT({ scope })
    .setProtectedHeader({ alg: "RS256" })
    .setIssuer(account.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt()
    .setExpirationTime("5m")
    .sign(await importPKCS8(account.private_key, "RS256"));

  const auth = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!auth.ok) throw new Error(`google token: HTTP ${auth.status}`);
  return (await auth.json()).access_token;
}
