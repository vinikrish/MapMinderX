# mapminder

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Local secrets (not in Git)

API keys and Firebase config are kept out of the repository. After cloning, create:

| File | How |
|------|-----|
| `lib/app/config/maps_keys.dart` | Copy `maps_keys.example.dart` and fill in the Android and iOS Maps keys |
| `lib/firebase_options.dart` | Run `flutterfire configure` (project `mapminder-android`) |
| `android/app/google-services.json` | Download from Firebase console (Android app) |
| `ios/Runner/GoogleService-Info.plist` | Download from Firebase console (iOS app) |
| `android/local.properties` | Add a line `MAPS_API_KEY=<Android Maps key>` |
| `ios/Flutter/Secrets.xcconfig` | Copy `Secrets.example.xcconfig` and fill in the iOS Maps key |

Toolchain: Flutter 3.44.9, Xcode 27.2 (see RELEASE_CHECKLIST.md).
