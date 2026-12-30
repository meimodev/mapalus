# Couriers and shops top up in the app, with a photo of the transfer

A courier transferred money to Mapalus and sent the proof by WhatsApp; an admin then looked up the courier and recorded it by hand.
Decided by the owner on 2026-12-30: the courier asks in the partner app and an admin confirms it in the console. Later that day: a shop
can do the same. The code is `supabase/migrations/20261230150000_top_up_requests.sql` and `20261230210000_shop_top_ups.sql`.

## Decision

- **The balance goes up when an admin confirms, not when they ask.** The admin looks for the money on the bank account; the
  photo only helps to find it.
- **Confirming records an ordinary `TOP_UP` line** with the bank reference, through the same function as a top-up recorded by hand.
  A transfer counts once, whichever way it is recorded.
- **Exactly the amount that was asked for**, Rp 50.000 to Rp 1.000.000. If another amount arrived, the admin rejects it with that amount
  as the reason and they ask again.
- **One request at a time** for each courier and each shop. A suspended courier can ask too, to pay what they owe.
- **A shop's balance pays for nothing**, so a shop tops up to pay back what it owes, for example after a refund. What is left over goes
  back to its bank account with the Monday payout.
- **The proof is private**: only the courier or shop and admins can open it, and it cannot be changed while the request waits. The console
  deletes it once the request is confirmed or rejected.
- **The bank account is a setting** (console, Saldo → Pengaturan). Without it nobody can top up, and balances cannot be switched on.
  Once it is there couriers can top up, also before balances are switched on; a shop sees its balance only after that. Like the fees, anyone with the app can read it.
- **The app shows how it ended until they have closed the notice**, as with a withdrawal (ADR-0019). Everyone who runs the shop gets it, and one
  of them closes it for all.

## Consequences

- A courier, or the last one who runs a shop, cannot delete their account while a top-up waits. Afterwards the name and phone are removed; the amount and dates stay.
- Nobody can take a request back. An admin rejects it instead.
- If deleting the photo fails, the decision still stands. The next request replaces the photo, and deleting the account removes it.
- An admin can still record a top-up by hand, for a courier or shop who cannot use the app.
