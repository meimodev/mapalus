# Consumer confirm-receipt finishes the order; 24h auto-finish backstop

## Status

accepted

## Context

The delivered→finished transition had two writers and a self-contradiction.
The partner app exposed a *Selesaikan* button
(`apps/mapalus_partner/.../order_detail_controller.dart`), while the consumer's
rating flow *also* wrote `status: finished` — yet the consumer's "Beri rating"
button only rendered once the order was already `finished`, making that write
dead code. CONTEXT.md simultaneously claimed "the consumer only observes" and
"leaving a Penilaian is what stamps the order `finished`". A canonical actor
had to be picked.

Since ADR-0013 the courier, not the merchant, does *Tandai Diantar*. The rest stands.

## Decision

- **The consumer is the actor for delivered→finished.** Leaving a Penilaian is
  the confirm-receipt act: the rate entry point is offered on a `delivered`
  order, and persisting the rating stamps `finished` + `finishedAt`.
- **Partner *Selesaikan* is removed.** The partner's authority ends at
  *Tandai Diantar* (accepted→delivered); the merchant has nothing left to do
  once the goods are handed over and should not be able to close the
  consumer's confirmation window.
- **Selesai otomatis (auto-finish) backstop**: a scheduled Cloud Function (in
  `apps/mapalus_partner/functions/`) stamps `finished` on any order still
  `delivered` 24 hours after `deliveredAt`, so a consumer who never rates
  cannot leave an order in flight forever.
- **Auto-finish does not close rating.** A `finished` order with no Penilaian
  yet can still be rated (one Penilaian per order still holds).
- **Partner mode-switch guard narrows to placed/accepted.** "Ganti Layanan"
  no longer blocks on `delivered` orders — they are not partner-actionable,
  and blocking on them would let consumer inaction (pre-backstop) deadlock the
  switch.

## Considered options

- **Partner-only finisher (keep Selesaikan, drop the consumer write)** — the
  smallest change and it preserved the old "consumer only observes" invariant,
  but it makes the merchant the judge of whether the consumer received the
  goods. Rejected.
- **Dual writer, first wins** — no code change, but the race makes the
  glossary unstatable ("who finishes an order?" has no answer) and keeps a
  redundant partner button. Rejected.
- **Consumer finisher with partner Selesaikan as fallback** — avoids backend
  work, but keeps two writers and the merchant-judges-receipt problem for the
  fallback path. Rejected in favour of a platform (not partner) backstop.
- **Backstop window**: 24h chosen over 48h/7d — food/grocery orders are
  consumed same-day, disputes surface fast, and Aktif counts should not stay
  inflated for days.

## Consequences

- Status semantics change in three places: consumer rate-button gating
  (`delivered` or unrated `finished`, instead of `finished` only), removal of
  the partner Selesaikan action, and the mode-switch guard.
- A new scheduled job is the first backend writer of order status; the Cloud
  Functions project gains a time-based trigger that must use the same status
  vocabulary as the apps.
- `finishedAt` may now be stamped by either the consumer or the platform; it
  no longer implies a Penilaian exists.
