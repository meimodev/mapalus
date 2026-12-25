# Mapalus Monorepo

Mobile apps and admin console for the Mapalus platform.

## Structure

```
mapalus/
├── apps/
│   ├── mapalus/              # Consumer mobile app
│   ├── mapalus_partner/      # Partner and courier mobile app
│   └── super_admin/          # Admin web console
├── packages/
│   └── mapalus_flutter_commons/  # Shared models, services, repos, theme, widgets
├── supabase/                 # Database, access rules, edge functions
├── pubspec.yaml              # Workspace configuration and melos scripts
└── analysis_options.yaml     # Shared lint rules
```

## Prerequisites

- Flutter SDK (managed via [FVM](https://fvm.app/))
- Dart SDK
- CocoaPods (iOS)
- Firebase project (with google-services.json / GoogleService-Info.plist)

## What is left to do

[docs/REMAINING_WORK.md](docs/REMAINING_WORK.md) lists all open work.

## Getting Started

```bash
# Install Flutter via FVM
fvm install
fvm flutter pub get

# Run code generation
fvm dart run melos run gen

# Run analysis
fvm dart run melos run analyze

# Run a specific app
cd apps/mapalus && fvm flutter run
```

## API Keys

### Google Maps

#### Android
Add to `apps/<app>/android/local.properties`, for both mobile apps:
```
google.maps.api.key=YOUR_GOOGLE_MAPS_API_KEY
```

#### iOS
Create `apps/<app>/ios/Flutter/Config.xcconfig` (gitignored), for both mobile apps:
```
GOOGLE_MAPS_API_KEY=YOUR_GOOGLE_MAPS_API_KEY
```

This value is injected into `Info.plist` at build time.

### Firebase
Place `google-services.json` in `apps/<app>/android/app/` and
`GoogleService-Info.plist` in `apps/<app>/ios/Runner/`.

### Privacy policy and terms

The apps open `https://activid.id/terms` and `https://activid.id/privacy` from the sign-in and profile
screens. **Before launch**, Mapalus must be added to both pages and to `https://activid.id/account-deletion`,
which is the account deletion link for Google Play.

`site/` holds the Mapalus text to add there. Parts to fill in or confirm are marked with `<mark>`.

## Workspace Scripts

The scripts are in the root `pubspec.yaml`. Without a global `melos`, write `fvm dart run melos run <name>`.

| Command | Description |
|---------|-------------|
| `./check.sh` | Check and test the apps your changes touch. Run it before merging: GitHub does not |
| `melos run analyze` | Run static analysis on all packages |
| `melos run gen` | Run build_runner code generation |
| `melos run pub_upgrade` | Upgrade all dependencies |
| `melos run format` | Format all Dart files |
| `melos run test` | Run tests |
| `melos run it:order` | Run a whole order through both apps on a device, using the local database (`supabase start` first) |

## Build with

- Flutter & Dart
- Riverpod (state management)
- go_router (navigation)
- Supabase (database, storage, realtime, edge functions)
- Firebase (login and push delivery)
- Google Maps

## License

Proprietary
