---
inclusion: always
---

# MapMinderX (app name "Map Minder") — Project Context

Flutter app: location-aware reminders and journaling. Users save places (entries
with notes) and get reminded when they arrive near them (geofences) or at a
date/time (with Google-Calendar-style repeats). Android + iOS, Firebase backend.
Package / bundle id: `com.mapminder.app`. Firebase project: `mapminder-android`.

Repo: https://github.com/vinikrish/MapMinderX (PUBLIC — never commit secrets).

## Working agreements with the user (important)
- ALWAYS make every change for BOTH Android and iOS, build and install both. If something only applies to one platform, say so explicitly.
- Evidence-based work, no guessing. Verify on device / logs before claiming a fix.
- Free tier only. No paid licenses (rejected Transistor flutter_background_geolocation).
- Minimise wasted effort/credits; confirm scope before big changes.
- Remind the user of `RELEASE_CHECKLIST.md` when handing over a release build.
- Do NOT push to GitHub until the user has tested a fix and confirmed it works. Commit locally only; push when the user says so.

## Toolchain
- Flutter **3.44.9** at `~/dev/flutter-3.44.9/flutter/bin/flutter` (global 3.35.7 can't build for Xcode 27 / iOS 27; the lock file needs 3.44.x). Flutter 3.50.x needs Gradle ≥ 9.3.1 — not adopted.
- Xcode 27.2 at /Applications/Xcode.app (`export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`). No Simulator.app in Xcode 27; use DeviceHub (`/Applications/Xcode.app/Contents/Applications/DeviceHub.app`).
- Gradle 8.12 / AGP 8.9.1 (Flutter warns; upgrade to Gradle ≥ 8.14 / AGP ≥ 8.11.1 is in the backlog). NDK 28.2.
- Android release: `flutter build apk --release` then `adb install -r build/app/outputs/flutter-apk/app-release.apk`. R8/shrink OFF until keep rules are tested.
- iOS simulator: `flutter build ios --simulator --debug`, install with `xcrun simctl`.
- iOS device (free Apple ID, Personal Team `7P3D3RU256`, automatic signing):
  `cd ios && xcodebuild -workspace Runner.xcworkspace -scheme Runner -configuration Release -destination 'id=<UDID>' -allowProvisioningUpdates -allowProvisioningDeviceRegistration build`
  then `xcrun devicectl device install app --device <UDID> <DerivedData>/Build/Products/Release-iphoneos/Runner.app`.
  Free-team installs expire after 7 days → reinstall. Device needs Developer Mode + trusting the developer cert (Settings → General → VPN & Device Management).
- Test devices: Pixel 8a (Android 17 / API 37) via adb; iPad mini 5 Wi-Fi+Cellular (iPadOS 17.3.1, has GPS, no CarPlay). Real iPhone still needed for CarPlay/final iOS checks.
- Tests: `flutter test` (144 passing), `flutter analyze` clean.

## Local secrets (git-ignored; templates in repo; see README "Local secrets")
`lib/app/config/maps_keys.dart` (template `maps_keys.example.dart`), `lib/firebase_options.dart`,
`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`,
`macos/Runner/GoogleService-Info.plist`, `android/local.properties` (`MAPS_API_KEY=`, injected via
`manifestPlaceholders` in `android/app/build.gradle.kts`), `ios/Flutter/Secrets.xcconfig`
(`MAPS_API_KEY =`, included by Debug/Release.xcconfig → Info.plist `GMSApiKey` → AppDelegate).
Backup: encrypted disk image "MapMinder Secrets.asif" (AES-256) in the user's iCloud Drive.
Future Android upload keystore (.jks) + passwords go into that image too (Play App Signing).

## Stack / key decisions
- State: Riverpod. Local DB: Drift (`lib/core/database/app_database.dart`, schemaVersion 3; v2→v3 adds presence columns; other upgrades rebuild the cache). Firestore holds entries and `reminders` (ids `<entryId>_location` / `_time`). Rules in `firestore.rules` (owner-only, published).
- One location reminder + one optional time reminder per place. Defaults: radius 0.5 mi, cooldown 6 h (user tests with 10 min). Distance units miles/km/feet/meters (dropdown pickers).
- Geofencing: `native_geofence` 1.2.1 (newest compatible). Own nearest-N swap (Android limit 100, iOS 20); tracker circle is Android-only (iOS 1.2.1 callbacks can't re-register).
  - Plugin `getGeofences()` reads its OWN cache, not Play services → geofences can silently die after app/Play-services updates. Fix: forced full re-register at most every 12 h (`geofence.lastForcedRefreshAt` pref) + `MY_PACKAGE_REPLACED` added to the plugin's reboot receiver in the manifest. "Monitoring…" log only on real changes.
  - Presence tracking (`lib/features/geofence/domain/presence.dart`, `geofence_event_handler.dart`): places register ENTER+EXIT; EXIT is verified with a fresh fix (ignored if clearly inside & not moving); ENTER is ignored if the user never left and isn't moving (fixes the night-time false alarm at home). Mock locations are ignored. Play services geofencing ignores adb mock locations (can't simulate trips).
- Notifications: flutter_local_notifications 20.1.0. Alert styles: **Standard** and **Attention** (chime `reminder_chime.wav` on both platforms, strong vibration). The Alarm style was REMOVED (it drowned the voice); saved "alarm" falls back to Attention; old alarm channels are deleted on start. iOS uses interruptionLevel timeSensitive (needs paid-account capability to take effect).
- Spoken reminders — local plugin `packages/spoken_alert` (Java + Swift):
  - Settings: "Speak reminders aloud" Off / Only when connected to car or Bluetooth audio (default) / Always; "What to say" notification text (default) / place name only; "Also speak date/time reminders" (default on).
  - Speech uses USAGE_ASSISTANCE_NAVIGATION_GUIDANCE + transient-may-duck focus (plays through Android Auto / car).
  - Android 17 "background audio hardening" refuses focus to background apps without a foreground service → geofence callback calls `NativeGeofenceBackgroundManager.promoteToForeground()` FIRST (geofence events may start an FGS), demotes at the end. Verified on the Pixel: focus granted, speech on Bluetooth.
  - Android Auto mutes normal notification sounds; speech is the in-car solution. CarPlay notifications need Apple entitlements (not pursued); speech via audio route works.
  - Date/time speech, Android: exact alarms (`SpeechSchedule`, `SpeechAlarmReceiver`, `SpeakService` mediaPlayback FGS, `SpeechBootReceiver`), next 50 only, 3 s after the notification, native repeats rolled forward.
  - Place speech, iOS: an app woken in the background by a location event may NOT start audio (audiomxd: "does not have assertions to start mixable playback … Cannot start playing", even with UIBackgroundModes audio). So each place's sentence is pre-recorded while the app is open (`applyTimeReminderSpeech(iosLocationTexts:)`), and the background handler uses it as the notification sound when the speak setting allows (route check works in background). Texts must match exactly: shared `locationNotificationTitle/Body` defaults.
  - Date/time speech, iOS: app can't run at a scheduled time → speech is pre-recorded into `Library/Sounds/mm_speech_<hash>.caf` and used as the notification sound (no car-audio check possible on iOS). `UIBackgroundModes = audio` in Info.plist.
- Place search: Android = `flutter_google_places_sdk` (Places SDK pinned 4.4.1 via resolutionStrategy); iOS = `RestPlacesSearchService` (pure Dart REST, sends `X-Ios-Bundle-Identifier`). Key restrictions verified with curl.
- iOS project: deployment target 15, UIScene lifecycle (`SceneDelegate`), plugin registrant callback for the headless geofence engine in AppDelegate.
- Distance unit once flipped to km without explanation: only the Settings tile writes it; it now logs "Distance units changed in Settings: X -> Y" to the activity log to catch a recurrence.

## Diagnostics that worked
- Activity log (Settings → Reminder activity log) lives in the private Drift DB — not readable via adb on release builds. Use system logs instead:
  - `adb shell dumpsys audio` (AudioHardening lines, requestAudioFocus, TTS players, device ids), `adb shell dumpsys media.audio_flinger` (patches: dev 0x80 = BT A2DP, 0x8000 = remote submix/Android Auto),
  - `adb logcat -b events | grep notification_` (enqueue/alert: buzz,beep,blink), `adb shell dumpsys notification` (channels), `adb shell dumpsys alarm`.
- Reminder readiness screen: test notification, test spoken reminder, scheduled test in 15 s (also tests date/time speech).

## Status (Dec 6, 2026)
- Android: drive/walk tests pass — all saved places fire; spoken reminders work in background over Bluetooth. Not yet re-verified: spoken reminders through Android Auto in the car after the FGS fix; date/time speech on device.
- iOS (iPad, Dec 6–8 trips): geofences fired and notifications were posted for every place, but Do Not Disturb held them all (donotdisturbd "Breakthrough is NOT allowed", suppression: delay). Time Sensitive needs a PAID Apple account (personal team rejected the entitlement). Speech failed with "Cannot start playing" → fixed via recorded notification sounds (Dec 9 build installed; 16 recordings verified). Next: re-test on a trip with DND off.
- iPad diagnostics: copy the app DB with `xcrun devicectl device copy from --domain-type appDataContainer --domain-identifier com.mapminder.app --source Documents/mapminder.sqlite` (+ -wal); system log needs the user to run `sudo log collect --device-udid <UDID> --last 4d --output /tmp/ipadlog.logarchive`, then `log show --info --predicate ...` (unfiltered windows return nothing; always use a predicate).
- Code pushed (main). Secrets backed up (encrypted).

## Next steps / backlog
1. iPad testing results → fix iOS issues.
2. Car test with Android Auto (place reminder speech).
3. Optional: in-app note on iPads without GPS; App Store text "needs GPS-equipped device".
4. Upgrades: native_geofence 1.5.x, flutter_local_notifications 23.x, firebase_auth/google_sign_in UIScene support; Gradle/AGP; add Package.swift to spoken_alert.
5. Move the location permission prompt out of app start (before sign-in).
6. Release: upload keystore + `key.properties`, extra SHA-1s on API keys, R8 keep rules, Play Console FGS declarations (location, mediaPlayback), App Store review notes for background audio. See `RELEASE_CHECKLIST.md`.
