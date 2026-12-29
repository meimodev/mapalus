# A shop takes orders during its own hours

Until now a shop's open and close hour were only text on its card. An order at midnight went through.

## Decision

- **An order needs the shop to be open when it is delivered.** "Antar sekarang" needs it open now, a later slot for some of
  that slot. So a closed shop still takes orders for tomorrow. `place_order` refuses the rest with `slot_unavailable`.
- **A closed shop stays in the customer app**, last in the list and marked, with its menu and its week.
- **One usual pair of hours, plus the days that differ** (`partners.day_hours`). Most shops need one closed day, not seven
  pairs of hours.
- **A shop can close or open by hand** (`set_shop_open`), and that ends by itself at its next opening. A switch somebody has to
  remember would leave shops closed for days, as in ADR-0001.
- **Without hours a shop is always open**, so shops that never filled them in keep selling. Such a shop closed by hand
  stays closed until it opens again.
- **`is_active` stays the admin's.** A shop that is switched off cannot open itself.
- **The rule is in SQL and in Dart.** Both run `supabase/tests/shop_hours_cases.json`.

## Consequences

- Closing by hand only blocks the slots before the shop's next opening. Without hours it blocks them all.
- An open shop refuses a slot that is wholly outside its hours, because no courier could collect the order.
- A new order can arrive while the shop is closed.
- Closed for a week means closing each day of the schedule, or each morning by hand.
- A shop opened by hand after closing time stays open through the night unless it closes again.
- Orders placed before closing go on as usual.
