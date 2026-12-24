# Integration tests drive the real app against the Firebase emulator, with a mandatory human gate

> **The emulator part is superseded** (2026-12-24): Supabase refuses the unsigned tokens of the Firebase emulator, so the smoke tests start the apps signed out against the hosted project, and `apps/mapalus/integration_test/order_test.dart` runs a whole order through both apps on the local Supabase stack, with locally signed logins ([ADR-0012](0012-firebase-login-supabase-data.md)). The human gate stays.

The repo had exactly one integration test
(`apps/mapalus_partner/integration_test/partner_location_picker_test.dart`): a
semi-automated smoke test that boots a **faked harness** — `pumpWidget` a
`ProviderScope` whose data boundary (`partnerRepoProvider`,
`localStorageServiceProvider`, `partnerModeProvider`) is overridden with spies,
no real `main()`/`bootstrap()`, no Firebase, no Hive, no login. Only the data
edge is faked; the controller logic and the live `GoogleMap` picker run for
real, with an ad-hoc `print()` + fixed timed pump where the human must pan the
map by hand.

`mapalus` and `super_admin` had no integration-test scaffolding at all, and the
faked-harness pattern was inlined into the single test rather than shared. We
want all three apps able to add integration tests cheaply, with a consistent
rule for when a real person must step in.

## Decision

Future integration tests drive the **real app** (real `main()`/`bootstrap()`,
real repos and security rules) against the **Firebase Local Emulator Suite**,
not the faked harness. A mandatory, standardised **human gate** stops the test
only when a real person is genuinely required.

- **Real-app + emulator over faked harness.** Tests exercise the real
  repositories, Firestore reads/writes, and security rules. The emulator suite
  runs **Auth + Firestore + Storage + Functions**. The faked-harness pattern is
  retired as the default (the existing partner map test is migrated onto the
  shared `humanGate`).
- **`--dart-define=useFirebaseEmulator=true` toggle.** Each app's `bootstrap()`
  reads the flag; when set it calls a shared `connectEmulators()` in
  `mapalus_flutter_commons` `lib/` (Firebase SDKs only — production-safe) that
  points Auth/Firestore/Storage/Functions at `10.0.2.2` (Android) or `localhost`
  (iOS/web). When the flag is absent the production path is byte-for-byte
  unchanged.
- **Shared test utilities live in `commons/lib/testing/`.** `humanGate`,
  `emulatorLogin`, `seed.dart` (typed `seedPartner/seedOrder/seedDriver/
  seedAdmin`), `clearEmulator()`, and bounded pump loops live in one place all
  three apps import. This **accepts `integration_test` into commons's
  production dependency graph** (a path package's deps are transitive — see
  Alternatives). Mitigation: the helpers are exposed only via a dedicated
  `package:mapalus_flutter_commons/testing.dart` entrypoint, kept **out** of the
  main barrel (`mapalus_flutter_commons.dart`), so app code cannot import them by
  accident.
- **`humanGate` is an interactive overlay, not a timer.** It inserts an overlay
  into the app's root `Overlay` showing the instruction plus a "Lanjutkan"
  button, then pumps until the human taps it (5-minute timeout →
  `TestFailure`). It does not swap the root widget, so app state survives the
  pause. It is **mandatory** for: native gestures & OS dialogs (map pan/zoom,
  photo picker, permission prompts), other-device / cross-app confirmation, real
  FCM push receipt, and real OTP entry.
- **Gate only when the thing is the subject.** A test whose *purpose* is the
  real OTP flow gates for SMS entry; every other test that merely needs a
  logged-in user uses `emulatorLogin` with the Auth emulator's fictional test
  numbers / seeded email-password (super_admin) and never gates. Same principle
  across all four trigger categories.
- **Programmatic seed + REST clear.** Tests seed via the real repos against the
  emulator in their arrange step and wipe state through the emulator's REST
  clear endpoint in `setUp`/`tearDown`. No committed data export.
- **melos scripts, no new shell script.** `melos run emulators` starts the
  suite (building the partner `functions/`); `melos run it` runs the tests.
  Mobile apps run via `flutter test integration_test/` on-device; `super_admin`
  (Flutter web) runs via `flutter drive` + chromedriver with a `test_driver/`
  file.

## Alternatives rejected

- **Keep the faked harness as the default.** Fast and hermetic, but it never
  exercises the real repos, Firestore queries, or security rules — exactly the
  integration surface most likely to break. It also can't cover cross-persona
  flows (consumer places, kurir claims) that span real data. The emulator gives
  that fidelity while still running locally and offline-ish.
- **Real production Firebase project / a dedicated test project + build flavor.**
  Strongest isolation, but native flavor config across three apps (two mobile +
  web) plus per-flavor `google-services.json` is heavy, and hitting a live
  project from tests risks polluting real data and costs. The emulator is
  disposable and resets per run.
- **Separate test entrypoint per app (`app_test_main.dart`) so no emulator code
  ships.** Avoids the dart-define-in-bootstrap touch, but duplicates bootstrap
  wiring three times and drifts from the real cold-start path. The flag-gated
  shared `connectEmulators()` keeps a single bootstrap and is inert in
  production.
- **A dev-only `packages/mapalus_test_support` package for the helpers.** The
  leak-free way to share test code (added as a `dev_dependency`, never in any
  app's production graph). Rejected in favour of keeping one home in commons,
  accepting `integration_test` in commons production deps. The barrel-exclusion
  mitigation contains the blast radius; if release builds ever choke on the
  `IntegrationTestPlugin` or `melos analyze --fatal-infos` flags a reachable test
  import, extracting the `testing/` directory into its own package is the escape
  hatch.
- **`humanGate` as a console `print` + fixed timed pump (the existing pattern),
  or a blocking `stdin.readLineSync()`.** The timer races the human (too short
  fails, too long wastes); stdin is unreliable under the `integration_test`
  binding on-device. The on-screen tap-to-continue resumes exactly when the
  human is done and works identically on mobile and web.
- **Exercise real SMS OTP everywhere.** The Auth emulator's fictional test
  numbers make routine login fully automatable; forcing a human to type a code
  to satisfy every login precondition would make the suite unusable. Real OTP
  gates only when the OTP flow itself is under test.

## Consequences

- `mapalus_flutter_commons` gains `integration_test`/`flutter_test` in its
  production `dependencies`. This is the accepted leak: both mobile apps inherit
  them transitively. Watch release builds and `--fatal-infos` analyze; the
  documented escape hatch is extracting `commons/lib/testing/` into a dev-only
  package.
- `bootstrap()` in all three apps now branches on `useFirebaseEmulator`. The
  default (flag absent) is unchanged production behaviour; the branch is the only
  emulator code in the shipped path.
- Running the suite requires the Firebase CLI and, for `super_admin`,
  chromedriver. The Functions emulator requires `npm install` in
  `apps/mapalus_partner/functions`. These are documented as prerequisites for
  `melos run emulators`.
- `firebase.json` for each app gains an `emulators` block; `firestore.rules` and
  `storage.rules` must exist for the emulator to enforce them. Tests run against
  the **real** rules, so a rules change can now break a test.
- The human gate makes some tests non-headless by design — they cannot run in
  unattended CI. Fully-automated tests (no gate) remain CI-eligible; gated tests
  are a developer-run tier.
