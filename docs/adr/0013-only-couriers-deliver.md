# Only couriers deliver

Shops cannot deliver their own orders. This replaces the per-order choice in ADR-0006, where a shop picked
"Antar sendiri" or "Pakai kurir" when accepting. The rest of ADR-0006 stands.

## Decision

- **Every accepted order goes to the courier pool.** The one path is
  `placed → accepted → claimed → inTransit → delivered → finished`.
- **Only the order's courier marks it delivered.** The shop's steps are accept, reject, and cancel while no
  courier has claimed it.
- **The customer pays the courier**, in cash or by transfer. Orders store this as `CASH`.
- **The database enforces it**: the check `only_couriers_deliver` on `orders` refuses an open order that is not for a
  courier. The app has no setting for it.

## Why

The courier is the one who collects the money. The courier's balance is to pay the shop
(`docs/COURIER_BALANCE_PLAN.md`), and that only works if a courier is on every order.

## Consequences

- With no courier available an order cannot be delivered. It is canceled after 3 hours, or by the shop before
  that. ADR-0006 rejected this option for that reason; it is now accepted, so enough couriers must be online.
- `orders.fulfillment` stays, because old finished orders may say `SELF_DELIVER`. New ones are always `NEEDS_DRIVER`.
