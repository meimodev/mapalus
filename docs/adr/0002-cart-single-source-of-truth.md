# Cart is the single source of truth for the order basket

## Status

accepted

## Context

The consumer ordering flow (`ProductSelection → CartReview → OrderSummary →
OrderProcessing`) was fed by **two independent stores**:

- `cartProvider` (`CartState`) — live product orders, note, voucher code/amount,
  mutated in `CartReview`.
- `orderSummaryProvider` (`OrderSummaryState`) — re-read the products *again* from
  `orderRepo.readLocalProductOrders()` in its `build()`, and carried its **own**
  voucher selection.

This produced three concrete bugs:

- **Stale products.** `OrderSummary` snapshots products once in `build()`. Editing
  a quantity back in `CartReview` never invalidated the summary, so price/weight on
  the checkout screen could disagree with the cart.
- **Dual, conflicting voucher models.** `CartReview` applied a **flat** amount
  (`applyVoucher(code, 10000)`, hardcoded) to the cart. `OrderSummary` had a
  separate voucher card applying a **fraction** (`productPrice * voucher.discount`).
  The summary total ignored the cart voucher entirely.
- **Split assembly.** `_placeOrder` read products + note from the cart but voucher +
  charged amount from the summary; `OrderProcessing` displayed `cartState.price`
  while charging `state.total`.

## Decision

- **The Keranjang (cart) is the single source of truth** for the order basket:
  products, note, and voucher. It is the only store that owns them.
- **`OrderSummary` derives** products, weight, and voucher from the cart
  (`watch`es `cartProvider`); it no longer re-reads `readLocalProductOrders()` and
  no longer carries its own voucher. It owns **only** the checkout choices it
  originates: delivery location, waktu pengantaran, payment method.
- **One voucher model** — a `Voucher` carrying a **discount fraction** of the
  product subtotal. The flat hardcoded amount is removed. Code → `Voucher`
  resolution is a single redemption step (Firestore-backed redemption deferred; a
  stub for now). An unknown code is an error, never a silent discount.
- **A cart is single-partner by invariant.** The order's `partnerId` is the
  partner of its products; a mixed-partner basket is unsupported and guarded by an
  assert rather than silently attributed to the first product.

## Considered options

- **Keep two stores, sync cart → summary on transition** — still two
  representations to keep coherent; any future entry path into the summary
  re-opens the stale-snapshot bug. Rejected.
- **Make the summary the aggregator and have the cart feed it** — inverts
  ownership but keeps the duplication; voucher/products still live in two shapes.
  Rejected.
- **Snapshot-isolate the summary deliberately** (freeze the basket at checkout) —
  defensible for an immutable receipt, but the flow lets users step *back* to the
  cart and edit, so isolation is a foot-gun, not a feature. Rejected in favour of
  live reactivity.

## Consequences

- Editing the cart reactively reprices the summary; the stale-cart class of bug is
  gone.
- Delivery fee and distance become **derived** values computed from live cart
  weight + chosen location (pure `computeDeliveryFee`), removing the
  "forgot to recompute" failure mode (fee previously recomputed only on location
  pick).
- `OrderProcessing` no longer needs its own preview of cart vs summary data; it
  becomes spinner → result, auto-submitting on entry.
- Trade-off accepted: the basket is **not** frozen at checkout. If an immutable
  receipt is later required, it is captured at `placeOrder` time (the persisted
  `OrderApp`), not by re-introducing a second live store.
