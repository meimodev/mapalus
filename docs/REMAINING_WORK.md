# Remaining work

Checked 2026-12-25 against the code, the hosted Supabase project and activid.id. Firebase, Google and Apple
settings could not be checked, so those items come from the earlier plans.

This is the only list of open work. [REVAMP_PLAN.md](REVAMP_PLAN.md) and
[SUPABASE_MIGRATION_PLAN.md](SUPABASE_MIGRATION_PLAN.md) say how things were built and why. Tick an item in the same
change that finishes it.

## Where the project stands

- All three apps run on the hosted Supabase project, with all 24 migrations applied. Firebase does only login and push.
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
- Couriers and shops ask for their balance in the app, and an admin approves, transfers and records it (ADR-0019). They top up there
  with a photo of the transfer, which an admin confirms (ADR-0020). Couriers give their bank account at sign-up. The five migrations are
  on the hosted database since 2026-12-30. **Still to do:** fill in Mapalus's bank account in the console,
  Saldo → Pengaturan. Nobody can top up without it.

- The best courier is asked first (ADR-0021, built 2026-12-31): `20261231150000_courier_dispatch.sql` and the new `push` are on
  the hosted project since 2026-12-31. **Still to do:** see B13.

## A. Code work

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
- [x] **A9. Change a verified phone number.** Built 2027-01-01 (ADR-0022): in both apps with an SMS code to the new number, and by an
  admin in the console for a courier or shop that lost the SIM. **Still to do:** see B14.

## B. Only the owner can do

- [x] **B0. Delete the old Firebase functions.** Done 2026-12-25: `sendPushNotification`, which let anyone send a push, was
  still deployed. The project now has no functions.
- [ ] **B1. Android signing.** Create the release key and `key.properties`, then add the release and Google Play
  fingerprints to Firebase and to the Maps key. Without them, maps and phone login can fail in the published apps.
- [ ] **B9. Google sign-in on Android.** The debug key is in Firebase, the new `google-services.json` is in both apps, and Google's
  account window opens in both on a Samsung (2026-12-31). Still to do: turn off "Email/Password" under Authentication →
  Sign-in method; at the release, add the release and Google Play keys (B1) and download the files again.
- [x] **B11. Verified phone on the hosted database.** `20261231090000_verified_phone.sql` is there since 2026-12-31.
- [x] **B12. Confirmed SIM number on the hosted database.** `20261231120000_confirmed_phone.sql` is there since 2026-12-31.
  On the first real phone (Galaxy A54, Tri) Android had no number for the SIM, so such customers still need the SMS.
- [ ] **B14. Change of number with real logins.** `20270101090000_change_phone.sql` and the edge function `change-phone` are on the hosted
  project since 2027-01-01. Use only a console built after that: an older one can no longer save a courier's details, as it still sends the phone.
  **Still to do**, as no test reaches Firebase itself: change a number in an app, also some days after signing in; try a number that
  another account has; change one in the console, and then the same one again, which a broken-off change depends on.
- [ ] **B10. Sign in with Apple.** Apple asks for a login like it next to Google (App Review guideline 4.8). Decide before the
  customer app goes to the App Store: build it, or leave Google out on iPhone.
- [ ] **B2. Apple.** Create a push key (APNs) and upload it to Firebase; turn on push for the customer app's ID.
- **B3. iPhone Maps key.** Dropped: only the partner app needed it. See "Not planned".
- [ ] **B4. Legal pages.** Fill in the start date (both pages) and the NIB (terms) in `site/`, get a legal review, which must
  now cover the courier ID photos and that they are kept (ADR-0018), the location of couriers on duty (ADR-0021), and the number of the SIM that Android gives the app, and confirm that the data agreements with Supabase and Google cover these accounts. Then add the text to
  activid.id/terms and /privacy, which mention Mapalus only in their menus, and add Mapalus to /account-deletion.
- [ ] **B5. Clean the Firebase project.** Delete the Firestore data, Storage files, test accounts and test phone
  numbers. Test logins are still needed for section D, so delete those last.
- [ ] **B6. Accounts and billing.** Firebase Blaze plan (on), a budget alert, and Supabase Pro. In Firebase: Authentication >
  Settings > SMS region policy, allow only Indonesia; on 2026-12-31 it also allowed countries nearby. The apps send one code a
  minute and five in four hours per phone, but someone who goes around the app is stopped only by Firebase: this policy, its app
  check, and its own limits.
- [ ] **B7. Console domain.** Choose where it is hosted and add that domain to Firebase's authorized domains.
- [ ] **B8. Full-screen alarm.** Fill in Google Play's declaration for `USE_FULL_SCREEN_INTENT` for the partner app. Without
  it the order alarm is only a banner.
- [ ] **B13. Courier dispatch.** The migration, `push` and the Google key (`routes_key` in the Vault) are on the hosted project since
  2026-12-31. Still to do: mark the two Mapalus couriers in the console (Kurir → "Kurir Mapalus (cadangan)"). At the release, fill in Google Play's declaration for the location service.

## C. Decisions, made 2026-12-29

- [x] **C1. Courier ID photos.** Signing up as a courier needs a photo of the KTP and a selfie with it, kept until the courier
  asks to delete them or deletes the account (ADR-0018, changed 2026-12-30). The migration `20261229090000_courier_id_photos.sql` is on the hosted database since 2026-12-29.
- [ ] **C2. Crash reporting: at the release.** Add Crashlytics to both mobile apps, with a line in the privacy policy. The
  Crashlytics line in `apps/mapalus/android/settings.gradle` stays for that.
- [x] **C3. App icon and splash.** The artwork is final: the customer icon keeps the full word. Both apps have an Android
  adaptive icon, drawn from `assets/icons/icon-foreground-1024x1024.png`.
- [x] **C4. Newer Flutter.** On 3.47.8, which builds the customer app for the iPhone simulator with Xcode 27.3 again. Flutter now
  gets most iPhone plugins through Swift packages instead of CocoaPods. After pulling this, run `fvm install`,
  delete `build/unit_test_assets` in each package (its old shaders break the tests), and run `melos run gen` once.
- [x] **C5. First voucher codes: none until the courier balance is on.** Before that, nothing pays the shop or the courier back for the
  discount. When you make one: every customer sees a code that works and can use it once, and it loses money above 15% of
  the food price plus Rp 3,000. A code for a few people needs a rule in the database first.
- [x] **C6. Public repository.** It stays public, on purpose. No private keys were found in the code or its history.
- [ ] **C8. Turn on the courier balance.** Built and switched off. The lawyer agreed (2026-12-26), and every admin may record money.
  Still needed: an accountant's answer, a separate bank account, and the steps in
  [COURIER_BALANCE_PLAN.md](COURIER_BALANCE_PLAN.md), "Turning it on".
- [x] **C7. Pin the package versions.** `pubspec.lock` is in git, so every machine and every check uses the same versions.
  Update them on purpose with `fvm flutter pub upgrade`.

## D. Never tested

- [x] The courier's order alarm from a real Firebase push. Done 2026-12-29 on a Samsung (Galaxy A54): it rang within seconds with
  the phone locked, asleep for 8 minutes, and in deep sleep with the app closed.
- [ ] The order alarm on other phone brands, on older Android, and after days without opening the app; the shop's alarm from a
  real push
- [x] A courier's position on a real phone. Done 2026-12-31 on a Samsung (Galaxy A54), local database.
  **Screen locked:** a position every 5 minutes until the phone left the Wi-Fi after 37 minutes. The app stayed alive without a network for
  almost 4 hours and sent its position by itself within about a minute of being back. **App swiped away:** Android ends it and the
  position stops until the courier opens the app again (ADR-0021).
- [ ] A courier's position on other phone brands, while riding on mobile data, and the "Buka Mapalus Partner" notification on a real phone
- [x] Google accepts the key. Done 2026-12-31: one request from the hosted database, for two fixed points, came back with a travel time.
- [ ] Travel times from Google in the ranking of a real order
- [x] Google sign-in and registration on a real phone. Done 2026-12-31 on a Samsung (Galaxy A54), customer app, with the hosted project. The
  phone sheet refused a wrong code and a number that another account has.
- [ ] **Real SMS: unresolved, waits for a number that is not Tri.** Firebase refused both tries on 2026-12-31, both to a Tri number
  (0895), with `17499 Error code:39`, after the app's own checks passed. Firebase does not document this error, but its FAQ says that some
  carriers are unavailable in a region because of poor delivery. The SMS region policy allows Indonesia, so that is probably not it.
  - **Next:** in the customer app, Profil > "Hubungkan nomor HP", send one code to a Telkomsel, Indosat or XL number.
  - **It arrives:** keep SMS, and find another way for Tri numbers, such as a code by WhatsApp.
  - **Codes by WhatsApp:** the choice is Fazpass (2026-12-31), not built. First ask them the questions in
    [WHATSAPP_LOGIN_RESEARCH.md](WHATSAPP_LOGIN_RESEARCH.md).
  - **Same refusal:** ask Firebase support, with the project ID, and plan another way to send codes for everyone.
  - Solve it before launch: without the SMS nobody can sign in by phone or become a courier, and on an iPhone nobody with a Google
    login can order.
- [ ] A phone number that is accepted on a real phone, and the sheet at the first order (the hosted database has no shops yet)
- [ ] The customer app on a real iPhone, including push (after B2)
- [ ] Login and a whole order in a signed release build (after B1)
- [ ] A real admin working in the console
- [ ] The WhatsApp and Google Maps buttons on a real phone
- [ ] A courier signing up with their own KTP on a real phone, with the front camera, and an admin reading it in the console

## Not planned

The partner app on iPhone, for now. To bring it back: add `com.meimodev.mapalusPartner` to the iPhone Maps key (its map is
blank without it), turn on push for its app ID, and test it on a real iPhone.

Intercity backend, live tracking, automatic vouchers, server-side product search, merging two
accounts, offline mode. Known limits: a failed push is not retried, and deleting an account resets its voucher use.
