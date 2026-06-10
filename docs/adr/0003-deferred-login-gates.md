# Deferred login: guests browse, gates demand sign-in at the boundary

## Status

accepted

## Context

The consumer app had no notion of a guarded screen. The router gates only
first-run **onboarding**; every other screen — including the account-bound ones —
mounts regardless of auth state. Auth itself is phone-OTP **Signing**; there is
**no anonymous Firebase account**, so an unauthenticated session ("Tamu") is just
the absence of a signed `UserApp`. The UI reads that state ad-hoc
(`userRepo.getSignedUser()`, an async local-storage read) with no reactive
provider.

We want a Tamu to be able to browse and assemble a basket, but to be required to
sign in before doing anything account-bound. Two structural facts shaped the
design:

- **Profil and Pesanan are not routes.** They are pages 3 and 2 of the
  `MainHomeScreen` `PageView`; there is no URL to apply a `redirect` to.
- **The cart lives mid-flow.** The Keranjang is assembled across the home/search
  screens and is the single source of truth (ADR-0002); "checkout" is the
  transition into `/ordering-flow`, not a standalone destination.

## Decision

- **Deferred login.** A Tamu freely browses Beranda/Cari and **assembles and
  views the Keranjang**. Sign-in is demanded only at three **login gates**: the
  **Profil** tab, the **Pesanan** tab, and **checkout** (entering the ordering
  flow). Building/viewing the cart is before its gate; placing an order is after.
- **Gate on the action, not the route.** Because Profil/Pesanan are tabs and the
  cart gate is a transition, gating is enforced at the entry *action*
  (tab tap, checkout tap), not by a router `redirect`.
- **A reactive `currentUser` provider** in `mapalus_flutter_commons` is the single
  source of auth state: seeded from `getSignedUser()`, updated from
  `userAppStream`. `null` ⇒ Tamu. Gates `watch` it; it also lets the Profil/Pesanan
  tabs flip back to gated after sign-out.
- **One shared "Masuk dulu" bottom sheet** is the gate UI for all three entry
  points; confirming routes to `/signing`.
- **Resume the pending intent on success.** The gate remembers what the Tamu
  attempted; successful Signing lands on the requested tab or continues into
  checkout, rather than dropping the user home.

## Considered options

- **Route-redirect guard (make Profil/Cart real routes, gate in `redirect`)** —
  the conventional go_router pattern, but Profil/Pesanan are `PageView` tabs and
  the cart is mid-flow; promoting them to routes is a navigation restructure for no
  product gain. Rejected in favour of action-gating.
- **Full login-wall (no guest browsing)** — simplest mental model, but kills the
  browse-then-decide funnel; a Tamu could not even see products or tally a basket.
  Rejected.
- **Gate the cart at view-time** — block opening the Keranjang, not just checkout.
  Annoys browsers who only want to tally a basket; the hard data requirement
  (partnerId, phone, address) is at order-placement, not at viewing. Rejected for
  gating at checkout entry.
- **Strict scope (Profil + checkout only, leave Pesanan open)** — Pesanan is
  per-user and shows an empty list to a Tamu, which is the same "needs an account"
  case; gating it too is consistent. Pesanan included.
- **Ad-hoc `await getSignedUser()` per gate** — matches the current style but is
  async-at-tap and non-reactive. Rejected in favour of the `currentUser` provider.

## Consequences

- A Tamu's Keranjang is local and survives the login round-trip (cart is the
  single source of truth, unaffected by Signing), so resuming checkout after
  sign-in keeps the basket intact.
- Auth state becomes reactive and centralised; future auth-aware UI reads one
  provider instead of scattered `getSignedUser()` calls.
- Trade-off accepted: gating lives in widget actions, not the router, so the guard
  is **not** enforced for deep links into those destinations. Acceptable today —
  the gated targets are tabs/in-flow transitions with no external deep links. If
  deep linking is later added, the gate must also be expressed at the route layer.
