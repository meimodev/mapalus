# Courier verification history is a single decision-stamp, not an event log

The Verifikasi kurir console screen vetted only the live `pending` queue: an
admin approved or suspended a Driver, `driver_repo.setStatus` flipped the
`status` field, and nothing recorded *who* decided or *when*. Adding a **Riwayat**
(history) view of settled decisions forces a choice about how that history is
stored, because the existing Driver doc carries no decision provenance at all.

## Decision — stamp the latest decision on the Driver doc

Each verification decision records two new nullable fields on the `Driver`
model — `decidedAt` (moment) and `decidedBy` (deciding operator's email) —
written by `setStatus` alongside the `status` change. Riwayat is then a
read-only view over Drivers whose `status` is `approved` or `suspended`, sorted
by `decidedAt`.

Re-deciding a Driver **overwrites** that single stamp; there is one decision
record per Driver, reflecting its current status, not a log of every transition
it ever made.

The rejected alternative was an immutable **verification event-log** (a
`driver_verifications` subcollection / collection, one row per decision). It
gives a true append-only audit trail that survives re-decisions, which is
attractive for a vetting gate where a kurir physically holds customers' goods.
It was rejected for v1 because:

- The console serves a single trusted operator at tens-of-drivers scale; the
  current need is "show settled decisions with who/when," which the stamp fully
  satisfies.
- An event-log adds a collection, its own read/query path, and Firestore
  security-rules surface — disproportionate to "add a history view."
- The stamp is the cheaper subset of the log: if the event-log is later needed,
  the stamp keeps working unchanged.

## Consequences

- `Driver` gains two nullable fields; `melos gen` regenerates Freezed/json.
  Drivers decided before this change have no stamp and render `—` in Riwayat
  (no backfill/migration).
- `setStatus` grows a required `decidedBy` argument; the console screen supplies
  the signed-in admin's email (`adminAuthStateProvider`). `decidedAt` is the
  client clock (`DateTime.now()`) — acceptable for a single trusted operator;
  server timestamps were not warranted.
- **Changed on 2026-12-29:** the owner wanted kurir managed like shops, so the console has a **Kurir** page that
  suspends and reactivates, and edits name, phone, vehicle and plate. Riwayat stays read-only, and there is
  still one stamp per kurir. The next point describes v1.
- Re-decision **from** Riwayat (reactivating a suspended kurir, suspending an
  approved one) is out of scope — the only suspend path remains the Antrean
  queue. Moving to a full event-log later is a data migration, not an in-place
  change. See CONTEXT.md "Antrean vs Riwayat (verifikasi kurir)".
