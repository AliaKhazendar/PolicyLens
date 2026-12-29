# policylens

## Optional Supabase setup

Run `flutter run` without configuration for the existing demo. The screens
continue to use the mock analysis service in both modes.

From the repository root in PowerShell, run these commands once.

```powershell
flutter pub get
Copy-Item config/example.json config/local.json
```

Edit the ignored `config/local.json`. Set `SUPABASE_URL` to the HTTPS project
origin and `SUPABASE_PUBLISHABLE_KEY` to the project's `sb_publishable_` key.
Use the Supabase dashboard Connect dialog. Dart defines are compiled into
the app. Never supply a secret or service-role key.

```powershell
flutter run --dart-define-from-file=config/local.json --dart-define=SUPABASE_SMOKE_TEST=true
```

Look for `Catalog check passed. Application found.` in the console.
The check reads IDs and English names from public.applications. An empty result means the
endpoint responded but no row was visible. On failure check the URL, key,
network and anonymous catalog read policy. Omit the smoke flag for normal
configured runs. Stop and relaunch after editing Dart defines.

Run `flutter analyze` and `flutter test` without defines. Tests use mocked HTTP.

### Live catalog check without a device

Run this separate test from PowerShell with the configured file above.

```powershell
flutter test --no-pub -r expanded --dart-define-from-file=config/local.json tool/catalog_live_test.dart
```

Alternatively, supply the two public settings through session variables.

```powershell
$env:SUPABASE_URL = Read-Host 'SUPABASE_URL'
$env:SUPABASE_PUBLISHABLE_KEY = Read-Host 'SUPABASE_PUBLISHABLE_KEY'
flutter test --no-pub -r expanded "--dart-define=SUPABASE_URL=$env:SUPABASE_URL" "--dart-define=SUPABASE_PUBLISHABLE_KEY=$env:SUPABASE_PUBLISHABLE_KEY" tool/catalog_live_test.dart
```

This test uses the same read-only catalog query as the app and checks for
exactly seven distinct IDs and the expected seven names. It runs in the
Flutter test runner without an emulator or desktop app build.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
