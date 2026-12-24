# Remaining work

Checked 2026-12-25 against `main` (PR 17), the hosted Supabase project and activid.id. Firebase, Google and Apple
settings could not be checked, so those items come from the earlier plans.

This is the only list of open work. [REVAMP_PLAN.md](REVAMP_PLAN.md) and
[SUPABASE_MIGRATION_PLAN.md](SUPABASE_MIGRATION_PLAN.md) say how things were built and why. Tick an item in the same
change that finishes it.
[GOAL_PROMPT.md](GOAL_PROMPT.md) is a ready `/goal` prompt for section A.

## Where the project stands

- All three apps run on the hosted Supabase project, with all 13 migrations applied. Firebase does only login and push.
- The hosted edge functions behave like the code: `push` is identical, `set-role` is an older layout of the same logic.
- One order runs from checkout to rating on an Android emulator (`it:order`), and push works on Android.
- Both iPhone apps start in the simulator. Neither has run on a real iPhone.
- Intercity rides (Antar Kota) have no backend. They are hidden in both apps, and their screens stay in the code.
- Payment is cash only. Transfer is hidden until the app can show an account to pay to.

## A. Code work, no decision needed

- [x] **A1. Repair the `melos` commands.** Melos 7 reads scripts from the root `pubspec.yaml`, but ours are in
  `melos.yaml`, so every script in the README and CLAUDE.md fails with "no scripts defined". Done when `melos run analyze`,
  `format`, `gen` and `test` work, and one place defines them.
- [x] **A2. Format the six unformatted Dart files**: four in `super_admin`, two tests in commons.
- [x] **A3. Make the image tests reliable.** `orders_screen` (0.13%) and `dashboard_screen` (0.07%) fail because this
  machine draws text slightly differently. Allow a small difference (at most 0.5%) in the shared test setup; do not
  just replace the images. Also remove the four committed files in `apps/mapalus/test/golden/failures/` and ignore that
  folder in git. Done when `flutter test` passes in every package and a real layout change still fails.
- [ ] **A4. Run the checks on every pull request.** The repository has no CI. Add one GitHub Actions workflow: code
  generation, analysis, format, Flutter tests, the database tests and the edge function tests. No secrets.
- [x] **A5. Open an order from the merchant dashboard.** Its order cards do nothing when tapped; the Orders tab does it.
- [ ] **A6. Build the console's "Order" page.** Today it is a placeholder. Read-only (CONTEXT.md, "Admin is not an order
  actor"): recent orders, a status filter, and one order's details with the shop's and courier's contact.
- [ ] **A7. Prepare iPhone push.** Add the push entitlement to both apps, and the `remote-notification` background mode to
  the partner app, which lacks it. Receiving a push stays unchecked until B2.
- [x] **A8. Remove `onPressedSeeTransferStatus`** in the customer app's order controller. Nothing calls it.

## B. Only the owner can do

- [ ] **B0. First: delete the old Firebase functions**, if they are still deployed. The old push function does not check who
  calls it, and this repository is public.
- [ ] **B1. Android signing.** Create the release key and `key.properties`, then add the release and Google Play
  fingerprints to Firebase and to the Maps key. Without them, maps and phone login can fail in the published apps.
- [ ] **B2. Apple.** Create a push key (APNs) and upload it to Firebase; turn on push for both app IDs.
- [ ] **B3. iPhone Maps key.** Add `com.meimodev.mapalusPartner`. Until then the partner app's map is blank.
- [ ] **B4. Legal pages.** Fill in the start date (both pages) and the NIB (terms) in `site/`, get a legal review, and
  confirm that the data agreements with Supabase and Google cover these accounts. Then add the text to
  activid.id/terms and /privacy, which mention Mapalus only in their menus, and add Mapalus to /account-deletion.
- [ ] **B5. Clean the Firebase project.** Delete the Firestore data, Storage files, test accounts and test phone
  numbers. Test logins are still needed for section D, so delete those last.
- [ ] **B6. Accounts and billing.** Firebase Blaze plan (needed for real SMS), SMS limited to Indonesia, a budget alert,
  and Supabase Pro.
- [ ] **B7. Console domain.** Choose where it is hosted and add that domain to Firebase's authorized domains.

## C. Decisions first

- [ ] **C1. Courier ID photos.** The approval page has room for them, but nothing collects them. They are sensitive: this
  needs a private bucket, a retention rule and a change to the privacy policy. Alternative: check IDs in person.
- [ ] **C2. Crash reporting.** There is none, so crashes after launch stay invisible. It adds a service and a line in the
  privacy policy. Recommended before launch.
- [ ] **C3. App icon and splash.** Both apps have them. Confirm the artwork is final: the customer icon is the full word
  "mapalus", which is hard to read at phone size, and neither app has an Android adaptive icon.
- [ ] **C4. Newer Flutter.** 3.41.9 cannot build for the iPhone simulator with Xcode 27.3. Whether a newer version can
  was not tested.
- [ ] **C5. First voucher codes.** None were known to exist when the plans were written.
- [ ] **C6. Public repository.** Anyone can read the code and these plans on GitHub. Confirm that is intended.

## D. Never tested

- [ ] Real SMS; verification and password reset emails; linking a second login
- [ ] Anything on a real iPhone, including push (after B2)
- [ ] Login and a whole order in a signed release build (after B1)
- [ ] A real admin working in the console
- [ ] The WhatsApp and Google Maps buttons on a real phone

## Not planned

Intercity backend, courier payouts, live tracking, automatic vouchers, server-side product search, merging two
accounts, offline mode. Known limits: a failed push is not retried, and deleting an account resets its voucher use.
