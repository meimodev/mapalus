# A login moves to another number with one SMS code, or by an admin if the SIM is gone

Nobody could replace a verified phone number. Someone who lost the SIM and signed in only by phone was locked out, and
someone with Google kept the old number on their orders. Decided by the owner on 2027-01-01. The code is
`supabase/migrations/20270101090000_change_phone.sql` and the edge function `change-phone`.

## Decision

- **Still signed in: a code to the new number is enough.** In both apps: "Cara masuk" → "Nomor HP". The old number gets no code,
  because often its SIM is gone. So whoever holds an unlocked phone can move the account. Accepted.
- **A number of another account is refused** by Firebase. Two accounts are never joined.
- **The new number goes everywhere that is still in use:** the profile, the courier record, the shop's contact number if it was
  the same as the old one, and running orders. Finished orders keep the number they had.
- **Google is the spare key.** The partner app can now add it too, as the customer app could. Someone who lost the SIM signs in
  with Google and changes the number there.
- **No SIM and no Google:** a courier or shop asks by WhatsApp. An admin makes sure who it is, calls the new number, and changes it in the
  console. Everyone signed in to that account is signed out, and its phones get no more notifications. A customer has nothing we
  can check, so an admin cannot change theirs: they get the old number back from the operator, or make a new account.
- **Each change by an admin is on record** in `phone_changes`: who, when, from and to. The row is written before Firebase is
  asked, so one without `done_at` was refused or broken off.

## How it stays right

- **The two apps on one phone have their own logins**, and a login token is valid for an hour. An older one still has the old
  number. `profiles.phone_at` says when the number changed, and `private.login_phone()` ignores the number in a token from before that.
- **Only the login decides a courier's number.** An admin can no longer type it into the courier's details, as it would then differ
  from the number they sign in with.
- **The database checks the admin**, not the edge function, which passes on the caller's own login. Firebase and the database cannot
  change together: if the database fails after Firebase, the console says so, and pressing again finishes it.

## Consequences

- A token that was given out before an admin's change still works until it expires, up to an hour.
- An invited shop whose owner has never signed in has no login to change. Its invite still needs a new shop or a change by hand.
- `phone_changes` has no screen: read it in the Supabase dashboard. It goes when the account is deleted.
