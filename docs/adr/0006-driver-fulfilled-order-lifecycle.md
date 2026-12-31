# Driver-fulfilled delivery: shared lifecycle statuses, branched by fulfillment type

## Status

accepted. The *self-deliver* choice is replaced by ADR-0013: only couriers deliver. How an order
finds its courier is replaced by ADR-0021: the best one is asked first.

## Context

The partner app gains a fourth **PartnerMode** — a **Kurir** (delivery driver)
who fulfills another merchant's order, scoped to food & laundry for now. This is
distinct from the existing `driver` mode, which is an unbacked dummy persona for
intercity *passenger* trips; the two share the verb "drive" and nothing else.

Today every food/laundry order is merchant self-delivered: the merchant is the
sole actor through `delivered` (`accepted` → *Tandai Diantar* → `delivered`), the
shared `OrderStatus` vocab is `placed → accepted → delivered → finished`, and the
`OrderApp` model has no driver/courier field. CONTEXT.md has long carried an
**orphan driver rating**: the consumer rates a driver, but no Driver entity exists
on an order to aggregate against.

Introducing a kurir forces several entangled choices: how the kurir's
intermediate progress (claimed → picked up → en route → dropped off) is
represented, who acts on an order mid-lifecycle, what identity backs the kurir,
and whether a courier can also be a merchant. The hard, hard-to-reverse core is
**how the kurir's progress touches the shared, consumer-facing status vocabulary**
— get it wrong and both apps, the Aktif/Riwayat derivations, and the scheduled
jobs all carry the mistake.

## Decision

- **Fulfillment is a per-order merchant choice at accept time**: *self-deliver*
  (legacy, unchanged) or *needs-driver* (enters a claim pool). The two paths
  **branch the lifecycle** — the new statuses appear only on the needs-driver
  branch.
- **Two new statuses are added to the shared, consumer-facing `OrderStatus`
  vocabulary**: `claimed` and `inTransit`. The driver branch is
  `placed → accepted → claimed → inTransit → delivered → finished`; the
  self-deliver branch keeps `placed → accepted → delivered → finished` and never
  carries `claimed`/`inTransit`. `claimed` and `inTransit` are both **Aktif**.
- **Claim = first-come from a pool.** A needs-driver order is claimable while
  `accepted` with no driver. Claiming stamps `driverId` and flips to `claimed`.
  No platform/merchant assignment, no auto-dispatch.
- **The kurir stamps `delivered`** on a driver-fulfilled order; the merchant is no
  longer the `delivered` actor on that branch.
- **Release (Lepas) only from `claimed`**: clears `driverId`, returns to
  `accepted` and the pool. A scheduled Cloud Function auto-releases a `claimed`
  order left idle too long (same pattern as auto-finish). **`inTransit` is a point
  of no return** — once the kurir holds the goods, abandon is a manual support
  case, never a self-serve re-pool.
- **Kurir identity is a real `Driver` entity** in its own Firestore collection,
  not a `Partner`. `driverId` points at it, which also makes it the aggregation
  target that finally resolves the **orphan driver rating**.
- **Dual identity is allowed**: one account may own both a `Partner` and a
  `Driver` doc and switch modes. The mode-switch guard therefore spans both roles
  (an unfinished merchant order *or* kurir claim blocks the switch).
- **Onboarding is self-serve with a `pending → approved` admin gate**
  (`super_admin`); an unapproved kurir sees no pool.
- **Earnings are display-only** (sum of full `deliveryFee` on the kurir's
  delivered orders); no payout engine yet.
- **Consumer renders the new statuses and a driver card** (kurir name + phone),
  and the driver rating wires to `driverId`. No live map.

## Considered options

- **Driver progress as private sub-state, public vocab frozen** — model
  claimed/en-route on a driver-only doc and leave `OrderStatus` at four values, so
  the consumer keeps seeing `accepted → delivered`. Smallest blast radius and
  fully reversible. **Rejected**: the consumer gets no "kurir on the way"
  visibility, which is the point of using a courier; chosen trade-off is richer
  consumer tracking at the cost of touching shared vocab.
- **No new statuses; collapse pickup and transit into one** — a single extra
  status. Rejected in favour of distinguishing "heading to merchant" (`claimed`)
  from "carrying to consumer" (`inTransit`), which the release/point-of-no-return
  rule depends on. (We *did* collapse "picked up" and "en route" into a single
  `inTransit` — two statuses there earned no keep.)
- **All accepted orders pooled (drop self-deliver)** — simpler pool query, but
  strands every order when no kurir is online. Rejected for per-order opt-in.
- **Kurir as a `Partner` flagged `category: 'driver'`, or as a bare auth uid** —
  cheaper identity, but conflates merchant/courier and leaves the driver rating
  orphaned. Rejected for a real `Driver` entity.
- **Disjoint accounts (merchant XOR courier)** — cleaner who-is-this reasoning and
  a single-role mode guard. Rejected in favour of dual identity so an existing
  merchant can also drive; cost is that role checks and the mode guard branch on
  both roles.

## Consequences

- `OrderStatus` grows by two values that **both apps, the Aktif/Riwayat
  derivations, partner verbs, and the scheduled jobs** must all understand. The
  vocab is shared, so a consumer build that doesn't know `claimed`/`inTransit`
  renders a broken status — consumer-side rendering is non-optional.
- `OrderApp` gains a `driverId` and a fulfillment-type marker; a new `Driver`
  model + collection appears, with onboarding and an admin approval surface.
- The Cloud Functions project gains a second time-based trigger (auto-release of
  idle `claimed` orders) plus event-driven push (pool entry → approved kurir;
  claim/pickup/deliver → merchant + consumer).
- The mode-switch guard must now consider kurir claims, not just merchant orders,
  for dual-identity accounts.
- The driver rating is no longer orphaned: it aggregates onto a Driver. Earnings
  are surfaced but unsettled — a payout engine and a platform commission split are
  explicitly deferred.
