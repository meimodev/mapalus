# Super admin is a separate token-sharing web console

> **Decision 2 is superseded by [ADR-0012](0012-firebase-login-supabase-data.md)** (2026-12-24): the console has the shared login, and only accounts in the `admins` table get in.
>
> **The names in decision 3 changed with [ADR-0015](0015-all-sans-fonts-and-light-mode.md)** (2026-12-27): the console reads
> `context.colors`, in light and dark, and uses Gabarito and Figtree. The decision itself stands.

The super-admin powers (kurir vetting, slot kill-switch) previously lived inside
the `mapalus_partner` mobile app, gated by a hardcoded `kAdminPhones` allowlist
and reached from a Settings button. We are moving them into a new
`apps/super_admin` **web** app (big-screen-first, browser, no install),
provisioned and authenticated separately from the mobile apps. The mobile admin
surface is removed once the console ships, so there is one admin surface, no
allowlist shipped in a mobile bundle, and a canvas built for the operator's
actual device.

## Decision 1 — separate web app, not an in-partner screen

The operator works on a big screen; the partner app is phone-first. Rather than
bolt responsive admin layouts onto a mobile app, the console is its own Flutter
**web** target in the monorepo. It still consumes `mapalus_flutter_commons`
(models, repos, Riverpod providers) so there is no second data layer — only the
UI shell is new.

## Decision 2 — email/password auth, any account is an admin

The mobile apps authenticate by phone-OTP; the console uses Firebase
**email/password** instead. There is no roles collection and no custom claim:
**any account that can sign in is an admin**, and admins are created by hand in
the Firebase Console. Control lives in "who gets an account." A
server-authoritative role (Firestore `admins` doc or custom claim) is the
upgrade path if/when self-serve admin management is needed.

## Decision 3 — reuse theme tokens, not component sizing (no screenutil on web)

"Matched theme" means the console reuses `BaseColor` and the GoogleFonts
families (Plus Jakarta Sans / Fraunces) — both pure. It does **not** reuse the
`mapalus_ds` widgets or `BaseTypography` sizes, which are saturated with
`flutter_screenutil` `.w/.h/.r/.sp` values calibrated to a 360×800 phone design.
On a wide web canvas that scaling distorts. The console therefore runs **without
`ScreenUtilInit`** and ships its own thin admin widget layer (card / button /
table / master-detail) using fixed logical-px sizing and a web type scale. The
rejected alternatives were re-basing screenutil to a desktop `designSize` (the
phone-tuned values render wrong off the base width) and refactoring `mapalus_ds`
to be screenutil-agnostic (touches two live mobile apps — out of scope for a v1
console).

## Consequences

- A slot kill-switch needs a write path that does not exist yet: `app_repo`
  reads slots (`getDeliveryTimes`) but cannot write a `DeliveryTime`'s *Aktif*
  flag. Commons must gain that write plus the Firestore config write. Driver
  approval already writes (`driver_repo.setStatus`).
- Web Firebase setup is required: a registered web app, web `firebase_options`,
  and an App Check web provider.
- Two style systems now coexist (mobile screenutil + web px). Shared *tokens*
  (colour, font family) keep them visually coherent; shared *components* do not
  cross the mobile/web line.
