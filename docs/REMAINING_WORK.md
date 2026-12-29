# Remaining work

Checked 2026-12-25 against the code, the hosted Supabase project and activid.id. Firebase, Google and Apple
settings could not be checked, so those items come from the earlier plans.

This is the only list of open work. [REVAMP_PLAN.md](REVAMP_PLAN.md) and
[SUPABASE_MIGRATION_PLAN.md](SUPABASE_MIGRATION_PLAN.md) say how things were built and why. Tick an item in the same
change that finishes it.

## Where the project stands

- All three apps run on the hosted Supabase project, with all 23 migrations applied. Firebase does only login and push.
- Orders lower the stock, and a product with stock 0 cannot be ordered (laundry has no stock).
- The hosted edge functions behave like the code: `push` is identical, `set-role` is an older layout of the same logic.
- One order runs from checkout to rating on an Android emulator (`it:order`), and push works on Android.
- The partner app is Android only for now (decided 2026-12-26). Its iPhone code stays and starts in the simulator.
- The customer app starts in the iPhone simulator. It has not run on a real iPhone.
- On the customer home only Makanan opens the ordering steps. Belanja, Laundry and Antar Kota each open a "segera hadir" screen
  (since 2026-12-25). The ordering steps for Belanja and Laundry still work in the code; the home cards no longer open them.
- Makanan opens with recommended dishes and shops, category chips and a search. "Recommended" means the best rated shops first,
  because sales are not counted yet. Shops can file food under seven new categories, such as Khas Manado and Kopi.
- A basket holds one shop's products. Adding from another shop asks first, then replaces the basket.
- Intercity rides (Antar Kota) have no backend. The partner app hides them, and the old dummy screens stay in the code.
- The customer pays the courier on arrival, in cash or by transfer (stored as `CASH`). Balances, the
  15% from shops and the Rp 3,000 service fee are built but **switched off** (ADR-0014).
- Only couriers deliver (ADR-0013, 2026-12-26). The migrations `20261226120000_only_couriers_deliver.sql` and
  `20261226130000_balances.sql` are on the hosted database since 2026-12-27.
- Order numbers, shop hours (ADR-0016) and the order alarm (ADR-0017) are on the hosted project since 2026-12-29: four
  migrations and the new `push`. A partner app from before that has no switch for "Siap terima pesanan", so its courier is not
  told of "Antar sekarang" orders: give couriers only the new version.

## A. Code work, done 2026-12-25

- [x] **A1. `melos` commands.** Melos 7 reads scripts from the root `pubspec.yaml`, so they moved there from `melos.yaml`.
- [x] **A2. Format.** Six Dart files in `super_admin` and commons were unformatted.
- [x] **A3. Image tests.** They now allow a 0.3% difference, because machines draw letter edges slightly differently. A
  layout moved by 2 pixels still fails, by more than 4%.
- [x] **A4. Checks.** `./check.sh` runs code generation, analysis, format and the Flutter tests on your own Mac, for the
  apps a change touches; **run it before merging, because GitHub does not**. GitHub runs the database tests and the edge
  function tests, each only when a pull request changes them. The "Apps" workflow on GitHub runs the app checks by hand.
- [x] **A5. Merchant dashboard.** A tap on an order card opens the order.
- [x] **A6. The console's "Order" page.** The last 30 days, a status filter, and one order with the shop's and courier's
  phone. Since 2026-12-26 it can also close an order the customer did not pay for.
- [x] **A7. iPhone push settings.** Both apps have the push entitlement and the `remote-notification` background mode.
  Receiving a push stays unchecked until B2.
- [x] **A8. Unused code.** `onPressedSeeTransferStatus` is gone from the customer app.

## B. Only the owner can do

- [x] **B0. Delete the old Firebase functions.** Done 2026-12-25: `sendPushNotification`, which let anyone send a push, was
  still deployed. The project now has no functions.
- [ ] **B1. Android signing.** Create the release key and `key.properties`, then add the release and Google Play
  fingerprints to Firebase and to the Maps key. Without them, maps and phone login can fail in the published apps.
- [ ] **B2. Apple.** Create a push key (APNs) and upload it to Firebase; turn on push for the customer app's ID.
- **B3. iPhone Maps key.** Dropped: only the partner app needed it. See "Not planned".
- [ ] **B4. Legal pages.** Fill in the start date (both pages) and the NIB (terms) in `site/`, get a legal review, and
  confirm that the data agreements with Supabase and Google cover these accounts. Then add the text to
  activid.id/terms and /privacy, which mention Mapalus only in their menus, and add Mapalus to /account-deletion.
- [ ] **B5. Clean the Firebase project.** Delete the Firestore data, Storage files, test accounts and test phone
  numbers. Test logins are still needed for section D, so delete those last.
- [ ] **B6. Accounts and billing.** Firebase Blaze plan (needed for real SMS), SMS limited to Indonesia, a budget alert,
  and Supabase Pro.
- [ ] **B7. Console domain.** Choose where it is hosted and add that domain to Firebase's authorized domains.
- [ ] **B8. Full-screen alarm.** Fill in Google Play's declaration for `USE_FULL_SCREEN_INTENT` for the partner app. Without
  it the order alarm is only a banner.

## C. Decisions first

- [ ] **C1. Courier ID photos.** The approval page has room for them, but nothing collects them. They are sensitive: this
  needs a private bucket, a retention rule and a change to the privacy policy. Alternative: check IDs in person.
- [ ] **C2. Crash reporting.** There is none, so crashes after launch stay invisible. It adds a service and a line in the
  privacy policy. Recommended before launch. If not, remove the unused Crashlytics line in
  `apps/mapalus/android/settings.gradle`.
- [ ] **C3. App icon and splash.** Both apps have them. Confirm the artwork is final: the customer icon is the full word
  "mapalus", which is hard to read at phone size, and neither app has an Android adaptive icon.
- [ ] **C4. Newer Flutter.** 3.41.9 cannot build for the iPhone simulator with Xcode 27.3. Whether a newer version can
  was not tested.
- [ ] **C5. First voucher codes.** None were known to exist when the plans were written. Every code that works is
  offered to every customer, so a code for a few people needs a rule in the database first.
- [ ] **C6. Public repository.** Anyone can read the code and these plans on GitHub. Confirm that is intended.
- [ ] **C8. Turn on the courier balance.** Built and switched off. The lawyer agreed (2026-12-26). Still needed: an accountant's
  answer, a separate bank account, who may record money, and the steps in [COURIER_BALANCE_PLAN.md](COURIER_BALANCE_PLAN.md), "Turning it on".
- [x] **C7. Pin the package versions.** `pubspec.lock` is in git, so every machine and every check uses the same versions.
  Update them on purpose with `fvm flutter pub upgrade`.

## D. Never tested

- [x] The courier's order alarm from a real Firebase push. Done 2026-12-29 on a Samsung (Galaxy A54): it rang within seconds with
  the phone locked, asleep for 8 minutes, and in deep sleep with the app closed.
- [ ] The order alarm on other phone brands, on older Android, and after days without opening the app; the shop's alarm from a
  real push
- [ ] Real SMS; verification and password reset emails; linking a second login
- [ ] The customer app on a real iPhone, including push (after B2)
- [ ] Login and a whole order in a signed release build (after B1)
- [ ] A real admin working in the console
- [ ] The WhatsApp and Google Maps buttons on a real phone

## Not planned

The partner app on iPhone, for now. To bring it back: add `com.meimodev.mapalusPartner` to the iPhone Maps key (its map is
blank without it), turn on push for its app ID, and test it on a real iPhone.

Intercity backend, live tracking, automatic vouchers, server-side product search, merging two
accounts, offline mode. Known limits: a failed push is not retried, and deleting an account resets its voucher use.
