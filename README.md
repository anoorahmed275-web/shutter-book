# ShutterBook — Prototype Build Instructions

This is a **complete Flutter source project** for the ShutterBook app described
in the build prompt. It was generated in an environment without the Flutter
SDK or internet access, so it has **not been compiled or run** — you'll do
that on a machine that has Flutter installed. The steps below take you from
this source to an installable `.apk` in a few minutes.

## Prerequisites

- Flutter SDK installed (`flutter --version` should work). Stable channel,
  reasonably recent (3.27+ recommended — this code uses the newer
  `Color.withValues(alpha:)` API; on an older Flutter, replace those calls
  with `.withOpacity()`).
- Android SDK / Android Studio command-line tools (Flutter's installer sets
  this up if you don't have it: `flutter doctor` will tell you what's missing).

## 1. Scaffold the native Android project

This source only contains the Dart (`lib/`) and config files — not the
native `android/` Gradle project, since that's toolchain-generated and
version-specific. Generate it with:

```bash
cd shutterbook
flutter create --platforms=android --org com.studio --project-name shutterbook .
```

This fills in `android/` around your existing `lib/` and `pubspec.yaml`
without touching them.

Then open `android/app/build.gradle` (or `build.gradle.kts`) and set:
```
applicationId "com.studio.framebook"
minSdkVersion 24   // Android 7.0, per spec
```

## 2. Add the fonts

The design system uses **DM Serif Display** (headings) and **DM Sans**
(body), bundled locally per the spec — no network font loading. Download
both from Google Fonts (they're open-source/free):
- https://fonts.google.com/specimen/DM+Serif+Display
- https://fonts.google.com/specimen/DM+Sans

Place these exact files in `assets/fonts/`:
```
assets/fonts/DMSerifDisplay-Regular.ttf
assets/fonts/DMSans-Regular.ttf
assets/fonts/DMSans-Medium.ttf
assets/fonts/DMSans-Bold.ttf
```
(`pubspec.yaml` already declares these paths.)

## 3. Install packages and generate localization

```bash
flutter pub get
```

`flutter pub get` also runs `flutter gen-l10n` automatically (via
`generate: true` in `pubspec.yaml`), which turns `lib/l10n/app_en.arb` and
`app_kn.arb` into the generated `AppLocalizations` class that `app.dart`
imports.

## 4. Build the APK

```bash
flutter build apk --release
```

The output lands at:
```
build/app/outputs/flutter-apk/app-release.apk
```
Send that file to your client — it installs directly on any Android 7.0+
device (enable "Install from unknown sources" if sideloading).

For a quick local test on a connected device/emulator instead of a release
build:
```bash
flutter run
```

## Notes on package choices

- **Hive adapters** (`lib/models/*.g.dart`) were hand-written to match what
  `hive_generator` would output, since `build_runner` couldn't run here. If
  you'd rather have them generated normally: delete the `*.g.dart` files and
  run `flutter pub run build_runner build --delete-conflicting-outputs`.
- **appflowy_board** (Pipeline/Kanban screen): its public API has shifted
  slightly across versions. `lib/screens/pipeline/pipeline_screen.dart` is
  written against the commonly-documented surface. If `pub get` resolves a
  version with renamed members, you'll get a handful of clear compile errors
  there — the Hive read/write logic around it doesn't change either way.
- Login/Register/Forgot-Password are fully local: passwords are SHA-256
  hashed and stored in Hive, and the "OTP" is hardcoded to `123456` per the
  prototype spec (no real email is sent).

## What's implemented

All 9 screens from the spec: Splash, Register, Login, Forgot Password (OTP),
Home dashboard (live stat cards with tap-through), Pipeline (drag-and-drop
Kanban + tap-to-advance popup), Customers (inline expansion + Add Payment),
Calendar (month view, tap-to-book, colored event tags, English/Kannada
locale), Settings (language, theme, sync placeholder, logout), plus the
app-wide header and centered "New Booking" FAB.

Everything persists to on-device Hive boxes — no backend, no network calls,
matching the "local-only prototype" brief.
