# Courier balance plan

Status: **built 2026-12-26, switched off.** On the hosted database since 2026-12-27. How it was built: [ADR-0014](adr/0014-courier-and-shop-balances.md).

## The idea

A courier tops up a balance. When they take an order, its price is cut from that balance and goes to the shop. The
customer then pays the courier on arrival, in cash or by transfer. The shop is sure of its money and never chases a courier.

## Example

Food Rp 50,000, ongkir Rp 10,000, service fee Rp 3,000, no voucher. The customer pays Rp 63,000.

| Step | Courier balance | Shop balance | Mapalus | Courier's pocket |
|---|---|---|---|---|
| Topped up earlier | 100,000 | 0 | 0 | 0 |
| Claims the order | 47,000 | 0 | 0 | 0 |
| Picks it up | 47,000 | 42,500 | 10,500 | 0 |
| Customer pays | 47,000 | 42,500 | 10,500 | 63,000 |

The courier paid 53,000 and collected 63,000, so they earn the Rp 10,000 ongkir. Mapalus earns 7,500 from the shop and 3,000 from
the customer. A Rp 5,000 voucher comes out of that: the customer pays 58,000, the courier is cut 48,000, the shop still gets 42,500,
and Mapalus keeps 5,500. **A voucher larger than 15% of the food plus Rp 3,000 loses money.** Set each code's cap with that in mind.

## Decided

- **Mapalus pays for voucher discounts** (2026-12-26). The shop gets the full food price and the courier still earns the full
  ongkir. Each voucher order therefore costs Mapalus the discount, in real money, at the shop's payout.
- **Shops are paid once a week** (2026-12-26). The shop's balance shows in the app, and an admin pays it out by bank transfer.
- **Mapalus takes 15% of each shop's food sales** (2026-12-26), one rate for all shops, never of the ongkir.
- **The customer pays Mapalus a service fee of Rp 3,000 per order** (2026-12-26). It is in the total the courier collects, and Mapalus takes
  it from the courier's balance. No payment provider is needed.
- **Mapalus bears the loss when a customer does not pay** (2026-12-26), once an admin has checked with the customer. Repeat offenders
  are blocked. The courier gets back what was cut, plus the full ongkir.
- **Unused courier balance** is transferred back by an admin on request (2026-12-26). Since 2026-12-30 the courier asks in the app, not by WhatsApp,
  and a shop can do the same between its Monday payouts ([ADR-0019](adr/0019-balance-withdrawals.md)).
- **Top-ups** are Rp 50,000 at least and Rp 1,000,000 at most (2026-12-26).
- **Every admin may record money** (2026-12-29). Each line shows who did it.

- **A lawyer confirmed that the balance is fine to build** (told by the owner, 2026-12-26).
- **Shops agree to the 15% when they first sign up** (told by the owner, 2026-12-26).

## Still needed from you

All are needed before the switch is turned on.

- The answer of an accountant (tax on the 15% and the Rp 3,000).
- A separate bank account for top-ups and payouts.

## Filled in, tell me if one is wrong

- **The percentage is taken from the food price before any voucher**, so a voucher never changes what the shop pays.
- **The service fee is a separate line, "Biaya layanan"**, that the customer sees before ordering. Vouchers do not lower it. A canceled
  order costs the customer nothing.
- **The percentage and the fee are settings**, saved on each order when it is placed. A later change does not touch orders under way.
- **The percentage is its own line** in the shop's history: + 50,000 sale, - 7,500 komisi. It is rounded to whole rupiah.
- **Payout day is Monday.** The console offers the whole balance at that moment, so pay out early on Monday; the amount can be changed. Under Rp 50,000 rolls over to the next week. Mapalus pays the transfer fee.
- **Refunds after a complaint** follow the terms, section 12: the shop pays for wrong or bad food, the courier for loss or damage on the
  way, Mapalus for its own mistakes. An admin records it, and gives back the percentage on the refunded part.
- **A correction may take a balance below zero.** A shop's debt comes off the next payout. A courier in debt cannot claim until
  they top up.
- **An unpaid order is closed by an admin** in the console, after the courier reports it by WhatsApp. It ends as `CANCELED` with a reason, and
  its food does not go back into stock.

## Tax

Marketplaces chosen by the tax office must withhold 0.5% income tax from sellers, from 1 November 2026. Four had been
named. Whether Mapalus could be one, and how its percentage is taxed, is for an accountant.

## How it works

**Amounts.** `total_amount` becomes food + ongkir + service fee - voucher.

- Courier: cut `total_amount - delivery_fee`, exactly what they collect minus their ongkir.
- Shop: the sum of the `total_price` values in the order's `products`, less 15%.
- Mapalus: the rest, which is 15% + service fee - voucher.

**When.**

| Event | Courier | Shop |
|---|---|---|
| Claim | − amount. Refused if the balance is too low | |
| Release, by the courier or by the 20-minute timer | + amount | |
| Pickup | | + food price, - 15% |
| Admin closes it as unpaid | + amount, + ongkir | Keeps its money |
| Anything else after pickup | Only an admin correction, with a reason | Only an admin correction, with a reason |

Cutting at claim means a courier cannot take more orders than they can pay for. Cancelling needs no refund, because an order
can only be canceled while no courier has it. The courier stays able to see an order they cannot afford, with the amount they are short.

**Records.** One new table, `balance_entries`: who (a courier or a shop), kind, amount, order, note, who recorded it, time.

- Lines are only added, never changed or deleted. A mistake is corrected with a new line.
- Only database functions write to it, inside the same step that changes the order. If one fails, both do.
- Each cut, refund and shop credit is unique per claim, so a retry or a timer cannot count twice. The same order can be
  claimed, released and claimed again, so "once per order" is not enough.
- The courier's row is locked while cutting, so two claims at once cannot spend the same money.
- A courier reads only their own lines, a shop only its own. Admins read all.

**Top-up, first version.** The courier, or since 2026-12-30 a shop, transfers to the Mapalus bank account and sends a photo of the proof in the app. An admin
checks the bank account and confirms it in the console, with the bank reference ([ADR-0020](adr/0020-top-up-requests.md)). The same reference cannot be used twice. No payment gateway yet.

## What it collides with today

- **Deleting an account** removes the courier record. It must be refused while there is a balance, for a courier and for a shop's
  last account.
- **One account can be both shop and courier.** Their balances stay separate.
- **A suspended courier** keeps their balance and can ask for it back.
- **Terms, section 9** say the courier hands the sales money to the shop the same day. That sentence goes.
- **Privacy policy** says no bank account data is collected. Payouts need the account number of shops and couriers.
- **The order total is worked out twice**, in `place_order` and in the customer app, and must match. An app version without the service
  fee is refused with `price_changed`, so the new app must be out before the fee is switched on.
- **Old orders have no service fee.** They must show and add up as before.
- **Terms, section 4** need the service fee.
- **Terms, section 8** promise shops no commission, and that a new fee starts only after the shop agrees in writing or electronically.
  Shops agree at sign-up; the terms now say 15%.
- **Cancelling returns stock** today, for any order. An unpaid order must be the exception.
- **`IN_TRANSIT` has only one way out**, delivered. Closing an unpaid order is a new step.
- **The shop's screens show the food price** as income. They need the amount after the 15%, and must not show
  the total with the service fee as theirs.
- **Orders already claimed** when this goes live were never cut. They finish under the old rule.

## Turning it on

1. Done 2026-12-27: the two migrations of 2026-12-26 are on the hosted database. Shops can no longer deliver; no money moves yet.
2. Publish the new terms and privacy text, and release the new customer and partner apps.
3. Wait until customers have the new app. An older one is refused with "price changed" once the fee is on.
4. Record the first couriers' top-ups in the console (Saldo → Kurir).
5. Switch it on in the console (Saldo → Pengaturan) and watch the first orders. Couriers without a balance cannot claim.

## Phases

1. **Ask** the lawyer (done) and the accountant (open).
2. **Database.** Done. `balance_entries`, the service fee and percentage on `orders`, the cut in claim, release, the timer and pickup, and the admin functions. Tests: too little balance, two claims at
   once, claim-release-claim, a retry, a voucher order, an unpaid order, and that
   courier + shop + Mapalus always add up to zero.
3. **Console.** Done. Record a top-up, a payout, a correction and an unpaid order. Set the percentage and the fee. List balances, and show the total held against the bank account.
4. **Customer app.** Done. "Biaya layanan" at checkout and on the order.
5. **Partner app.** Done. Courier: balance, history, how to top up, and "Saldo kurang" on an order they cannot afford. Shop: balance and history.
6. **Launch.** New terms and privacy text, then one or two trusted couriers and shops for two weeks before everyone.

Later, only if needed: automatic top-up by QRIS or virtual account, automatic payouts.

## Biggest risks

- **Fewer couriers.** Every order now needs a courier, and every courier needs money up front. A new courier with no savings
  cannot start. Watch how many orders are canceled for lack of a courier.
- **Manual top-ups are slow.** A courier who runs out at night waits for an admin. Agree on the hours before launch.
- **One bank account for everything.** Keep courier and shop money in its own account, separate from Mapalus's own.

Source for the tax point:
[tax office, delay to November 2026](https://www.pajak.go.id/en/announcements/penundaan-waktu-pemberlakuan-ketentuan-pemungutan-pph-pasal-22-oleh-marketplace).
