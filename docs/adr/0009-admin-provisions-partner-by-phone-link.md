# Admin provisions a partner by pre-linking a phone account

> **Superseded in part by [ADR-0012](0012-firebase-login-supabase-data.md)** (2026-12-24): the waiting `UserApp` is now a row in `partner_invites`, for a phone or an email.

The super-admin console grows a Partner CRUD surface. "Create partner" has to
answer: how does a freshly-created Partner become one a merchant can actually
sign into? The partner app authenticates by phone-OTP and admits a phone **only
if a `UserApp` for that phone already exists** (`_onAuthStateChanges` looks the
user up by phone; not-found ⇒ `onUnregisteredUser` ⇒ "Nomor ini bukan mitra
terdaftar"). The Partner entity and the login identity are two separate records
linked by `UserApp.partnerId`.

## Decision

Admin "create partner" provisions **both** records: it writes the Partner doc and
writes/updates a phone-keyed `UserApp` with its `partnerId` set to the new
Partner. That waiting `UserApp` **is** the registration — when the merchant later
does phone-OTP, the existing lookup-by-phone finds it, signs them in, and the
metadata refresh (`copyWith`) preserves `partnerId`. Admin mints no Firebase Auth
account; the auth credential is created by the merchant's own OTP, which adopts
the waiting record.

Deactivation (`isActive = false`), not deletion, is the destructive end of the
lifecycle — the Partner id is referenced by products and historical orders.

## Alternatives rejected

- **Create the Partner doc only.** Leaves a Partner nobody can log into; "create"
  would be half a feature requiring a manual second step in the Firebase console.
- **Mint a Firebase Auth account from admin.** The mobile credential is phone-OTP;
  admin cannot produce a valid phone credential, and pre-creating one fights the
  app's own OTP sign-in. The waiting-`UserApp` mechanism reuses the registration
  path that already exists.
- **A partner self-application / approval flow** (mirroring kurir vetting). Real
  future option, but there is no merchant-facing signup today; admin-driven
  provisioning is the current reality.

## Consequences

- Commons needs a partner **list stream** (`watchPartners`, client-filtered at
  admin scale, mirroring `driver_repo.watchDrivers`) and a create path; today only
  `updatePartner` (an upsert) and single-fetch exist.
- A pre-created `UserApp` has a placeholder `uid` (the real uid is assigned at
  OTP) that the metadata refresh never reconciles. Nothing in sign-in keys on
  `uid` (lookup is by phone), so this is latent, but any future code that trusts
  `UserApp.uid == auth.uid` must reconcile it on first sign-in.
- The console never advances orders; admin order surfaces stay read-only, keeping
  the partner the sole order actor (see CONTEXT.md "Actor split").
