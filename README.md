# Mapalus Monorepo

Mobile apps for the Mapalus platform.

## Structure

```
mapalus/
├── apps/
│   ├── mapalus/              # Consumer mobile app
│   └── mapalus_partner/      # Partner mobile app
├── packages/
│   └── mapalus_flutter_commons/  # Shared models, services, repos, theme, widgets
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

## Workspace Scripts

| Command | Description |
|---------|-------------|
| `melos analyze` | Run static analysis on all packages |
| `melos gen` | Run build_runner code generation |
| `melos pub_upgrade` | Upgrade all dependencies |
| `melos format` | Format all Dart files |
| `melos test` | Run tests |

## Build with

- Flutter & Dart
- Riverpod (state management)
- go_router (navigation)
- Firebase (backend)
- Google Maps

## License

Proprietary
