# Couriers and shops ask for their balance in the app

A courier who wanted unused balance back had to ask by WhatsApp and heard nothing in the app, and a shop could only wait for
Monday. Decided by the owner on 2026-12-30: both ask in the partner app, an admin reviews it and makes the bank transfer by
hand, and they are told in the app. The code is `supabase/migrations/20261230090000_withdrawals.sql`.

## Decision

- **Asking takes nothing.** The amount leaves the balance when an admin approves, as a `WITHDRAWAL` line. Until then it can
  still be spent on an order, and then the approval is refused.
- **Approving comes before the transfer, as its own step.** If one step did both, a courier could spend the money while the
  admin is at the bank.
- **After the transfer the admin records the bank reference**, or rejects with a reason, before or after the approval. A
  rejection after it gives the money back with a `WITHDRAWAL_RETURN` line. Both are final. A reference works once, for payouts
  and withdrawals together.
- **One request at a time** per courier and per shop, of any amount up to the balance.
- **The app shows how it ended until someone has closed the notice.** A push is sent too, to everyone of a shop, but nothing
  depends on it, and its text does not have the account number.
- **A suspended courier can withdraw too**, and so can a shop that is switched off. It is their money.
- **It works while balances are switched off**, so money can always get out.

## Consequences

- What is approved and not transferred yet still counts in the console's total to hold on the bank account.
- An account cannot be deleted while an approved withdrawal is on its way, for a courier and for the last account of a shop. A
  request nobody approved just ends. Afterwards the name, phone and bank details are removed; the amount, the date and the
  reference stay.
- Nobody can take a request back. An admin rejects it instead.
- Shops are still paid every Monday. A request that the payout has emptied cannot be approved any more, so it is rejected.
- An admin can still record a payout by hand (Saldo → Kurir or Toko), for one who cannot use the app.
