# Login stays on Firebase, data lives on Supabase

> **Changed 2026-12-29:** the admin console signs in with Google only. Phone and email stay the login of the two
> mobile apps. The `admins` table still decides who gets in, by Firebase uid, whichever way they signed in.

Mapalus moves its data, storage, realtime and server logic to Supabase before release. Login does not move:
the apps need phone OTP, and Firebase already provides it. Supabase accepts Firebase's tokens as a
third-party login.

## Decision

- **Firebase signs people in**, by phone OTP or email and password, the same way in all three apps.
  Supabase's own sign-up is off.
- **The user key is the Firebase uid** (`text`). Policies and functions read it with `private.uid()`, which
  accepts only tokens from our Firebase project. Never use `auth.uid()`: it expects a UUID and also accepts
  Supabase's own accounts.
- **Every account needs the claim `role: authenticated`**, or Supabase treats it as a guest. The `set-role`
  Edge Function adds it once; the app then refreshes its token.
- **Orders change only through database functions.** Row access rules decide who sees a row, not which status
  change is allowed. Prices are recalculated by the server.
- **Admins are rows in `admins`**, replacing "any account that can sign in is an admin" (ADR-0007). Email
  sign-up is open, so the old rule would make anyone an admin.

## Checked on the hosted project (2026-12-23)

- Phone and email logins see and change only their own data. Guests, forged tokens, other Firebase projects
  and Supabase accounts are refused.
- Live updates continue past the token's one-hour life **only if the app passes the new token to realtime**.
  Without that they stop, so the app needs a renewal timer.
- One whole order with three real logins, including live pings to the courier.

## Consequences

- Two services to run. If Firebase login is down, nobody can sign in, though guests can still browse.
- The Firebase emulator's tokens are unsigned and Supabase refuses them, so ADR-0011's emulator approach ends.
  Tests sign their own logins for the local stack; only a test of the Firebase login itself needs the internet.
- Firebase deletes an account only shortly after sign-in. "Hapus akun" must ask the user to sign in again
  **before** calling `delete_my_account()`, or the data goes and the login stays.
- Each new environment needs two manual steps, listed in `docs/SUPABASE_MIGRATION_PLAN.md` §10.
