# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository layout

Melos-managed Dart/Flutter monorepo (workspace declared in root `pubspec.yaml`):

- `apps/mapalus` — consumer mobile app
- `apps/mapalus_partner` — partner/merchant mobile app
- `apps/super_admin` — admin web console
- `supabase/` — database migrations, access rules, SQL tests and edge functions (`push`, `set-role`, `change-phone`)
- `packages/mapalus_flutter_commons` — shared models, repos, services, theme, widgets, and Riverpod providers used by both apps
- `docs/Mapalus_UI_UX_Architecture.md` — design tokens, navigation model, and per-screen UX spec; treat as source of truth for UI/UX decisions

The three apps consume `mapalus_flutter_commons` via path/workspace dependency. Cross-app behavior changes that touch models, repos, or services almost always belong in the commons package, not in an app.

## Common commands

Use FVM (`.fvmrc` is checked in). All `flutter`/`dart` commands below assume `fvm flutter` / `fvm dart` if FVM is installed.

The melos scripts are in the root `pubspec.yaml`. Without a global `melos`, write `fvm dart run melos run <name>`.

Bootstrap & codegen:
- `melos bootstrap` — resolve all packages
- `melos run gen` — run `build_runner build` in every package, commons first (Freezed, json_serializable, riverpod_generator)
- `melos run build_runner:watch` — same in watch mode
- `melos run build_runner_clean` — clean generated files

Quality:
- `./check.sh` — gen, format, analyze and test for the packages changed since main; run it before a merge, because GitHub only checks the database and edge functions (`./check.sh all` for everything)
- `melos run analyze` — `dart analyze --fatal-infos .` across all packages
- `melos run format` — `dart format --set-exit-if-changed` on `lib` and the test folders
- `melos run test` — `flutter test` per package
- Run a single test: `cd apps/mapalus && fvm flutter test test/path/to_test.dart --plain-name "test name"`

Run an app:
- `./run_app.sh` — interactive: pick app (`mapalus` | `mapalus_partner`), platform (`android` | `ios`), and device. Auto-detects FVM.
- `./run_app.sh mapalus android` — non-interactive, picks first available device
- Direct: `cd apps/mapalus && fvm flutter run`

After editing any file with `part '*.g.dart'` or `part '*.freezed.dart'` (controllers, states, models, providers), re-run `melos run gen` before analyzing or running.

## Architecture

### Per-app module pattern

Each app organizes features under `lib/app/modules/<feature>/` (sometimes nested, e.g. `home/home/`, `home/order/`). A typical module contains:

- `<name>_controller.dart` + `<name>_controller.g.dart` — Riverpod notifier/provider (generated via `riverpod_generator`)
- `<name>_state.dart` + `<name>_state.freezed.dart` — immutable state class (Freezed)
- `<name>_screen.dart` — UI consuming the controller
- `widgets/` — module-private widgets

State management is **Riverpod 3** (`flutter_riverpod`, `riverpod_annotation`). Navigation is **go_router 17**. Despite legacy directory names like `bindings/` in some places, there is no GetX — do not introduce it.

### Shared package (`mapalus_flutter_commons`)

- `models/` — Freezed/json_serializable DTOs split into `request/`, `response/`, `converter/`
- `repos/` — Supabase-backed repositories (data access boundary; UI never calls Supabase or Firebase directly)
- `services/` — cross-cutting services (image picker, image optimization, time picker, etc.)
- `widgets/` — reusable widgets including `input/` and `dialog/`
- `shared/theme/` — design tokens; mirror values from `docs/Mapalus_UI_UX_Architecture.md`
- `shared/extensions/` — Dart/Flutter extensions
- `providers.dart` (+ `providers.g.dart`) — central Riverpod providers exposing repos/services to apps

Barrel export is `mapalus_flutter_commons.dart`. Import that in apps rather than reaching into subpaths when possible.

### Backend

- **Supabase**: database, storage, realtime, scheduled jobs and order logic. Order status changes only through database functions. See ADR-0012 and `docs/SUPABASE_MIGRATION_PLAN.md`.
- **Delivery and payment**: only couriers (kurir) deliver; a shop never does. The customer pays the courier, in cash or by transfer. See ADR-0013.
- **Dispatch**: an order that is due is offered to the best courier first, then to everyone, then to Mapalus' own. Only `private.dispatch_orders()` makes offers. See ADR-0021.
- **Balances**: a courier pays for an order from a topped-up balance at the claim, and the shop is credited at pickup. Only database functions write `balance_entries`. Off until an admin switches it on. See ADR-0014. Couriers and shops ask for a withdrawal in the partner app; an admin approves and transfers it (ADR-0019). They top up there with a photo of the transfer; an admin confirms it (ADR-0020).
- **Firebase**: login (`firebase_auth`, imported only by `AuthRepo`) and push delivery (`firebase_messaging`). Each mobile app needs its own `google-services.json` (`apps/<app>/android/app/`) and `GoogleService-Info.plist` (`apps/<app>/ios/Runner/`).
- **Google Maps**: API keys live in platform-native config (Android manifest, iOS `AppDelegate`); see README "API Keys" section.

### Lints

`analysis_options.yaml` at repo root is shared by all packages via `flutter_lints`. `melos run analyze` uses `--fatal-infos`, so info-level lints break CI.

## Conventions

- New shared models, repos, services, or widgets go in `mapalus_flutter_commons` — not duplicated per app.
- Follow the design tokens in `docs/Mapalus_UI_UX_Architecture.md` (color palette, 8pt spacing grid, 12/16px radii, typography scale) when building UI.
- Generated files (`*.g.dart`, `*.freezed.dart`) are ignored by git; generate them via `melos run gen` after changes — do not hand-edit.

## CodeGraph

Use CodeGraph before grep or reading files to find or understand code. Its index is in `.codegraph/`.

- Ask with the `codegraph_explore` tool, or in a shell with `codegraph explore "<symbol names or question>"`. The answer has the source and the calls between the symbols.
- The index stays on each machine. In a new checkout or worktree, build it once with `codegraph init`.
- If answers look out of date, run `codegraph sync`.
