# The system offers an order to the best courier first

An order for now rang for every courier on duty and the first tap had it. Nobody looked at who was near, when the food was ready, or who
was already on the way to that shop, so couriers rode further than needed, and some rode for nothing. Decided by the owner on 2026-12-31, for
10 to 20 couriers on duty. The code is `supabase/migrations/20261231150000_courier_dispatch.sql`.

## Decision

An order is **due** when it is "Antar sekarang", or 30 minutes before its slot. Only due orders are offered, and only in operating hours.

| Phase | Who rings | How long |
|---|---|---|
| 1. Ranked | The best three, one at a time | 30 seconds each. "Tolak" moves on at once |
| 2. Everyone | Every suitable courier on duty, at any distance | 45 seconds, again every 3 minutes |
| 3. Mapalus' own | Both, together with phase 2 | From 5 minutes after phase 2 starts, or at once when nobody else is suitable |

- **The courier still says yes.** Nobody is assigned: an order is offered, and only who was offered it can see and take it. An answer that
  comes after the 30 seconds counts while nobody else has the order.
- **Who did not answer in phase 1 rings again 3 minutes after their own offer**, not at the start of phase 2. They can already take the order from
  their Dashboard.
- **Suitable** is: approved, on duty, enough balance, did not decline or release this order, no other offer ringing, and no trip that is
  due (or a pair, below).
- **The score is in minutes, the lowest first:** until the pickup (the later of the arrival and the food), plus half of the ride to the shop, minus up
  to 3 for waiting long since the last delivery. For phase 1 only couriers within 5 km whose position is less than 10 minutes old.
- **Two orders of one shop go in one trip** when the first is not picked up yet, the food is ready within 10 minutes of each other, and the
  customers live within 3 km. Such an order goes to the courier of the first, before anyone nearer. While the first is still being offered,
  the second waits up to a minute. Never three.
- **The shop says when it is ready**: 5, 10, 20 or 30 minutes, its last answer chosen beforehand. The 20 minutes after which a claim is taken back
  start at that time.
- **Three unanswered offers in a row end the duty**, with a notice. Only phase 1 counts, and any answer starts the count again. Without this, every
  order loses 30 seconds on a courier who is not there.
- **Mapalus' own couriers are the last attempt**, marked by an admin in the console. They have no switch and ring during a trip too. The
  balance rule is the same for them.
- **An order for later stays in Antrean for anyone until it is due.** A claim for later does not keep a courier from orders for now.

### Where couriers are

- The app sends the position while the courier is on duty and works as a courier (not as a shop): after 150 m, and every 5 minutes at rest. Android shows a
  notification for as long as it does. A pickup and a delivery also say where the courier is.
- Only the last position is kept, and it is deleted when the duty ends. No history, and no app can read it.
- A courier whose phone went quiet is told once, and still gets phase 2.

### Travel times

- The three nearest in a straight line go to Google's Route Matrix; the straight line saves the rest. It is not asked when there is one candidate, or
  when the nearest is less than half as far as the next.
- Car routes without traffic: the first 10,000 results a month are free, about 100 orders a day. Google has motorcycle routes in Indonesia, at three times
  the price and with 1,000 free (checked 2026-12-31).
- Without the key (`routes_key` in the Vault), or without an answer in 10 seconds, it counts the straight line × 1.4 at 20 km/h.
- Only points are sent, not who they belong to. The times are not stored, because Google's terms do not clearly allow it.

## How it runs

`private.dispatch_orders()` runs every 5 seconds and is the only code that offers an order, so two offers cannot cross. If one order fails it is
opened to everyone, and the others go on. The numbers above are in `app_config`, key `dispatch`: change them there, without a migration.

## Consequences

- An order that none of the best three answers takes 90 seconds longer to reach everyone than before.
- **Once balances are on, the Mapalus couriers need a topped-up balance**, or the last attempt fails.
- A locked phone keeps sending its position. An app that the courier swipes away, or that Android stops, does not: the position gets old, the
  courier only gets phase 2, and one notification asks to open the app. Tested on a Galaxy A54 on 2026-12-31.
- Google Play wants a declaration for the location service, and the privacy policy must name it.
- An older partner app keeps working, but sends no position and rings 45 seconds.

## Is it better?

The orders already have the times. Compare the weeks before and after:

```sql
select date_trunc('week', confirmed_at) as week, count(*) as orders,
  percentile_cont(0.5) within group (order by claimed_at - confirmed_at) as confirm_to_claim,
  percentile_cont(0.5) within group (order by picked_up_at - confirmed_at) as confirm_to_pickup,
  percentile_cont(0.5) within group (order by picked_up_at - ready_at) as pickup_after_promised_ready
from public.orders
where picked_up_at is not null and delivery #>> '{selected_time,name}' = 'NOW'
group by 1 order by 1;
```

## Not chosen

- **Assigning without asking.** A courier who does not look at the phone would hold the order.
- **Planning several orders at once.** Worth it with many more couriers and orders.
- **Couriers who are about to finish nearby.** They are asked in phase 2 once they are free.
