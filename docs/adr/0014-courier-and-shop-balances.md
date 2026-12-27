# Courier and shop balances

A courier pays for an order from a topped-up balance when claiming it, the shop is credited at pickup, and the customer pays
the courier on arrival. Amounts and reasons are in `docs/COURIER_BALANCE_PLAN.md`; the code is
`supabase/migrations/20261226130000_balances.sql`.

## Decision

- **One table, `balance_entries`, only ever added to.** A balance is the sum of its lines. A mistake is put right with a new line.
- **A trigger on the order's status moves the money**, in the same step as the status. No app and no function can change one
  without the other.
- **The cut is saved on the order (`courier_cut`)** and that exact amount goes back on release. An order that was never cut,
  because it was claimed before the switch, moves no money later.
- **The service fee and the commission are saved on the order when it is placed.** A new setting only touches new orders.
- **Off until switched on** (console, Saldo → Pengaturan). While off there is no fee, no cut and no credit. An app version that
  does not know the service fee is refused with `price_changed`, so the new apps must be out first.
- **An admin records what goes through the bank**: top-ups, payouts and corrections, each with who did it. A bank reference
  works once, and the form's own id makes sending it again safe.
- **An admin may close an order nobody paid for**, the one step an admin has on an order. It works from `IN_TRANSIT`, and from
  `DELIVERED` because a courier may tap that first. The voucher stays used and the food does not return to stock.

## Consequences

- Turning the switch off does not undo orders under way: what was cut is still refunded or credited.
- An account with a balance cannot be deleted until an admin settles it.
- `balance_entries.driver_id` has no foreign key, so the history outlives a deleted courier.
