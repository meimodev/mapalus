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
├── pubspec.yaml              # Workspace configuration
├── melos.yaml                # Multi-package orchestration
└── analysis_options.yaml     # Shared lint rules
```

## Prerequisites

- Flutter SDK (managed via [FVM](https://fvm.app/))
- Dart SDK
- CocoaPods (iOS)
- Firebase project (with google-services.json / GoogleService-Info.plist)

## Getting Started

```bash
# Install Flutter via FVM
fvm install
fvm flutter pub get

# Run code generation
melos gen

# Run analysis
melos analyze

# Run a specific app
cd apps/mapalus && fvm flutter run
```

## API Keys

### Google Maps

#### Android
Add to `apps/mapalus/android/local.properties`:
```
google.maps.api.key=YOUR_GOOGLE_MAPS_API_KEY
```

#### iOS
Create `apps/mapalus/ios/Flutter/Config.xcconfig` (gitignored):
```
GOOGLE_MAPS_API_KEY=YOUR_GOOGLE_MAPS_API_KEY
```

This value is injected into `Info.plist` at build time.

### Firebase
Place `google-services.json` in `apps/<app>/android/app/` and
`GoogleService-Info.plist` in `apps/<app>/ios/Runner/`.

### Privacy policy and terms

The pages are plain HTML in `site/`, opened from the sign-in and profile screens. Unfinished parts are
highlighted with `<mark>`, and the deploy stops while any are left:

`npx firebase-tools deploy --only hosting --project mapalus-a26af`

They are then at `https://mapalus-a26af.web.app/syarat` and `/privasi`. Google Play's account deletion
link is `/privasi#hapus-akun`.

## Workspace Scripts

| Command | Description |
|---------|-------------|
| `melos analyze` | Run static analysis on all packages |
| `melos gen` | Run build_runner code generation |
| `melos pub_upgrade` | Upgrade all dependencies |
| `melos format` | Format all Dart files |
| `melos test` | Run tests |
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
