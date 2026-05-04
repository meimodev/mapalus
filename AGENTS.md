# AGENTS.md — Mapalus

## Project overview

Flutter monorepo (Melos) with two apps and one shared package:

| Package | Purpose |
|---|---|
| `apps/mapalus` | Consumer app |
| `apps/mapalus_partner` | Partner (merchant/driver) app + Firebase Functions |
| `packages/mapalus_flutter_commons` | Shared models, repos, services, widgets, theme |

Backend: Firebase (Auth, Firestore, Messaging, App Check, Storage, Functions).

## Setup & commands

### FVM
Flutter version is pinned in `.fvmrc` (3.41.9). Always run Flutter/Dart through FVM:
```sh
fvm flutter  # wrap any flutter command
fvm dart     # wrap any dart command
```

### First-time setup
```sh
fvm dart pub global activate melos
melos bootstrap
```

### Key commands (run from repo root)
```sh
melos analyze          # static analysis (dart analyze --fatal-infos .)
melos format           # format all Dart files (dart format --set-exit-if-changed .)
melos gen              # run build_runner codegen in all packages
melos test             # run all tests
melos clean            # flutter clean in all packages
```

`melos gen` must be re-run after any change to:
- Models annotated with `@freezed` / `@JsonSerializable`
- Providers annotated with `@riverpod`
- GoRouter annotated with `@riverpod`

### Running a single app
```sh
./run_app.sh mapalus android       # consumer on Android
./run_app.sh mapalus_partner ios   # partner on iOS
./run_app.sh                       # interactive mode (prompts for app + platform)
```

The script auto-detects FVM, lists available devices/emulators, and can launch emulators.

### iOS prerequisite
```sh
cd apps/mapalus/ios && pod install   # or apps/mapalus_partner/ios
```

## Architecture conventions

### Code generation (critical)

The project uses three code generators. NEVER edit generated files — only source files:

| Generator | Source pattern | Generated files |
|---|---|---|
| freezed | `@freezed class Foo with _$Foo` | `foo.freezed.dart` |
| json_serializable | `@JsonSerializable()` | `foo.g.dart` |
| riverpod_generator | `@riverpod` | `foo.g.dart` |

Generated files (`.g.dart`, `.freezed.dart`) are gitignored. After modifying source annotations, run `melos gen` from the affected package directory or the repo root.

Source files use `part` directives:
```dart
part 'foo.freezed.dart';
part 'foo.g.dart';
```

### Module structure (apps)

Each feature module under `app/modules/<name>/` follows a consistent pattern:
- `<name>_screen.dart` — UI (uses `ConsumerStatefulWidget` or `ConsumerWidget`)
- `<name>_controller.dart` — state management (typically a `@riverpod`-annotated class)
- `modules.dart` barrel file at `app/modules/` re-exports all modules

### Shared package imports

Import from the shared package via barrel files only — not individual source files:
```dart
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
```

The top-level barrel is `mapalus_flutter_commons.dart`, which re-exports everything including common third-party packages (Firebase, Hive, CachedNetworkImage, etc.).

### State management

Riverpod everywhere. All providers use `@riverpod` annotation (code-generated). No manual `Provider(...)` definitions in new code. Screens extend `ConsumerWidget` or `ConsumerStatefulWidget`.

### Routing

go_router with `@riverpod` annotation on the router itself. Route name constants live in `routes.dart`. The router source is `app_router.dart` with `part 'app_router.g.dart'`.

### Design system (do not ad-lib)

Theme is in `packages/mapalus_flutter_commons/lib/shared/theme/`:
- Primary palette: background `#1C1612`, surface `#252018`, foreground `#E8E3D8`, accent orange `#F59500`
- Fonts: Inter (body), Georgia (display)
- 12px border radius, 8px grid spacing
- Use `context.h1`, `context.h2`, etc. via theme extensions

Reuse existing shared widgets (`button_widget.dart`, `card_order.dart`, `checkbox_widget.dart`, `chip_category.dart`, `loading_wrapper.dart`, `screen_wrapper.dart`, etc.) before writing new ones.

### Shared widgets (reuse, extend, add)

Always prefer widgets from `packages/mapalus_flutter_commons/lib/widgets/` over writing new ones.
When a task needs a widget:

1. **Reuse** — check if a matching widget already exists in the shared package
2. **Extend** — if similar in function, extend the existing widget (add parameters, optional behavior) rather than duplicating
3. **Add** — if nothing matches, create the widget in the shared package so it's reusable across both apps

New shared widgets must be exported from the `widgets.dart` barrel file.

## Lint rules

- `prefer_const_constructors` enforced — always use `const` where possible
- `require_trailing_commas` enforced — every parameter list must have a trailing comma
- `avoid_print` enabled
- `use_super_parameters` enabled
- Sort dependencies alphabetically per `sort_pub_dependencies`

## Firebase Functions

Located in `apps/mapalus_partner/functions/` (Node.js 18). The function `sendPushNotification` is deployed as an `onCall` HTTPS function. Deploying requires `firebase-tools` and the partner app's Firebase project.

## Tests

Tests use the standard `flutter test` runner. Currently minimal test coverage (placeholder `widget_test.dart` in each app). Run tests per package with `melos test` from root.
