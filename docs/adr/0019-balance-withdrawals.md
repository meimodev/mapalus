# Couriers and shops ask for their balance in the app

A courier who wanted unused balance back had to ask by WhatsApp and heard nothing in the app, and a shop could only wait for
Monday. Decided by the owner on 2026-12-30: both ask in the partner app, an admin reviews it and makes the bank transfer by
hand, and they are told in the app. The code is `supabase/migrations/20261230090000_withdrawals.sql` and
`20261230120000_withdrawal_hold.sql`. The second moved the cut from the approval to the request, decided by the owner the same day.

## Decision

- **The amount leaves the balance when it is asked for**, as a `WITHDRAWAL` line. The same money cannot also pay for an order,
  and nobody can ask for more than they have left.
- **Approving comes before the transfer, as its own step.** It moves no money; it shows whoever asked that an admin has agreed.
- **After the transfer the admin records the bank reference**, or rejects with a reason, before or after the approval. A
  rejection gives the money back with a `WITHDRAWAL_RETURN` line. Both are final. A reference works once, for payouts
  and withdrawals together.
- **One request at a time** per courier and per shop, of any amount up to the balance.
- **The app shows how it ended until someone has closed the notice.** A push is sent too, to everyone of a shop, but nothing
  depends on it, and its text does not have the account number.
- **A suspended courier can withdraw too**, and so can a shop that is switched off. It is their money.
- **A courier gives their bank account at sign-up** (added 2026-12-30, `20261230180000_courier_bank_account.sql`). The admin sees it
  beside the ID photos, and only an admin changes it later. The first withdrawal is filled in with it, the next with the account of
  the last one. The courier may still choose another account; the console warns when that is in another name.
- **It works while balances are switched off**, so money can always get out.

## Consequences

- What is asked for and not transferred yet still counts in the console's total to hold on the bank account.
- An account cannot be deleted while a withdrawal is open, for a courier and for the last account of a shop. Afterwards the name, phone and bank details are removed; the amount, the date and the
  reference stay.
- Nobody can take a request back. An admin rejects it instead.
- Shops are still paid every Monday. What they have asked for is no longer in the balance that is paid out.
- An admin can still record a payout by hand (Saldo → Kurir or Toko), for one who cannot use the app.
