# Login stays on Firebase, data lives on Supabase

> **Added 2027-01-01:** a verified number can be replaced (ADR-0022).

> **Changed 2026-12-31:** the two mobile apps sign in by phone OTP or with Google. Email and password is gone, and with it
> the verification and reset emails, because Google has already verified the address. The phone apps use the `google_sign_in`
> package; the console keeps Firebase's pop-up window. A Google login has no phone number, so before its first order or its
> courier registration it adds one with an SMS code. `place_order` and the rule on `drivers` read the number from the login
> token, never from the profile, which its owner can edit. An SMS costs money, so someone who only looks around is not asked.
> **Loosened the same day for customers:** Google gives no phone number, but Android can give the number of the SIM. A customer
> who confirms it at registration orders without an SMS code; another number, or an iPhone, still needs the code. The database
> cannot tell a confirmed number from a typed one, so someone who goes around the app could order with a false number.
> Accepted, because SMS is dear and failed in the first real test. Couriers still need the code.
> The app sends one code a minute and five in four hours per phone (`AuthRepo.codeWait`). The SMS region policy in Firebase must
> allow only Indonesia, as that also holds for someone who goes around the app.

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
