# Partner map point is the ongkir origin, 0,0-sentinel, merchant-enforced

Ongkir is distance-based: `OrderSummaryStateX.computeDistance`
(`apps/mapalus/.../order_summary_state.dart`) measures from the Partner's
location to the consumer's delivery location, and `deliveryFee` sizes the fee
from that distance and the basket weight. The origin is `Partner.location`
(`Location{latitude, longitude, place, detail}`) — a field that already exists
and is already read by the fee path.

The bug: nothing ever wrote the coordinates. The partner-app settings editor
saved only `place` (the typed address text); admin provisioning (ADR-0009)
writes name + phone only. So every Partner carried coords `(0, 0)`, and
`computeDistance` — which null-checked `partner.location` but not its coords —
measured from the Gulf of Guinea, producing a wildly inflated ongkir.

## Decision

Make the Partner's map point a first-class, merchant-edited facet of its
existing `Partner.location`, and treat `(0, 0)` as the **unset** sentinel.

- **No new field.** The point is `Partner.location`'s lat/long. The typed
  address (`place`) and the map point are two facets of one Location: address is
  typed, point is dropped on a map. They do not overwrite each other.
- **Picker shared via commons.** The consumer app's center-pin map picker
  (`location_controller` + `location_state` + `location_screen`) moves into
  `mapalus_flutter_commons`; both apps import it. It already depends only on
  commons (`LocationRepo`, models, `geolocator`, `google_maps_flutter`, ds
  widgets), so this is a move, not a rewrite.
- **`(0, 0)` = unset, fail-soft at read.** `computeDistance` returns `0` when the
  origin is `(0, 0)`, so a Partner whose point was never set contributes **no
  distance** and the fee falls back to its base/weight component — never a
  far-off distance. This protects every legacy Partner during rollout.
- **Required at the merchant, fail-hard at write.** The partner-app settings
  `save()` blocks on `(0, 0)` coords: a merchant cannot save a profile without
  dropping a pin. This is the backfill mechanism — existing merchants are nudged
  to set their real point the first time they touch settings.
- **Enforcement stays with the merchant, not admin.** Admin provisioning is left
  exactly as ADR-0009 defines it (name + phone). The super-admin web console
  gains no map picker.

## Alternatives rejected

- **Nullable coords (`double?`) instead of a `0,0` sentinel.** Semantically
  cleaner, but `Location` defaults its coords to `0` and is JSON-round-tripped
  through Firestore in both apps; making them nullable touches the shared model,
  its codegen, and every read site. The sentinel keeps the change local to the
  two functions that care (read guard, write guard) with no model/migration
  churn. `(0, 0)` is open ocean — no real Mapalus partner sits there.
- **Enforce the point at admin provision (or both surfaces).** The super-admin
  console is Flutter **web**: a maps picker there needs the JS Maps SDK and API
  key wiring, and an operator has no device GPS. The merchant also knows their
  own shop's exact pin better than an operator. Keeping enforcement at the
  partner app honours ADR-0009's "provision = name + phone" and avoids the web
  maps lift.
- **Hard-gate checkout when the origin is unset.** Blocking the consumer for a
  merchant data gap punishes the wrong party. Fail-soft (distance 0) keeps
  checkout working; fail-hard lives at the merchant's own save, where the gap is
  actually fixable.
- **"Only require coords when the picker was opened."** Lets a legacy Partner
  keep saving with `(0, 0)`, defeating the backfill. A single unconditional rule
  is simpler and self-completing.

## Consequences

- The consumer app loses its private `location` module; its import sites switch
  to the commons picker. Any deep link / route that named the old screen moves
  with it.
- `OrderSummaryStateX.computeDistance` and the partner-app `save()` are now the
  two sites that encode the `(0, 0)` sentinel. A future move to nullable coords
  must retire both together (and the CONTEXT.md "Belum diatur" term).
- No Firestore migration: coords already default to `0`. Legacy partners fee
  fail-soft until their next settings save forces a real point.
- Reverse-geocoding stays out of scope — the picker still returns `place` as a
  `"lat, long"` string for the consumer, and the partner ignores it (typed
  address wins).
