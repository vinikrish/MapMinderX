# Map Minder: release checklist

Review this whenever a store or release build is requested.

## Google Cloud API keys (project "MapMinder")
Current state (test builds, signed with the Android debug key):
- Android key: restricted to package `com.mapminder.app` + debug SHA-1
  `60:46:D5:09:99:4D:E4:31:52:7D:08:66:04:07:78:61:0A:02:BF:A2`
- iOS key: restricted to bundle id `com.mapminder.app`
- Both keys: API restrictions = Maps SDK for Android, Maps SDK for iOS, Places API (New)

Before publishing to Google Play:
- [ ] Add a SECOND Android entry on the Android key with the SHA-1 from
      Play Console -> App integrity -> App signing (Google re-signs the app).
- [ ] Add a THIRD entry for the upload key (the keystore created to sign the
      release) once it exists.
- [ ] Keep the debug SHA-1 entry only while testing debug/sideloaded builds.
- [ ] Test the store (internal testing track) build: map tiles and place
      search must work. A wrong or missing SHA-1 shows a blank map and
      "Search isn't available".

## Signing and build
- [ ] Create a release keystore; replace `signingConfig = debug` in
      `android/app/build.gradle.kts`. Never commit the keystore or passwords.
- [ ] Re-enable R8 (`isMinifyEnabled`, `isShrinkResources`) ONLY together with
      keep rules for native_geofence and flutter_local_notifications, and test
      geofence + scheduled notifications on a real device.
- [ ] Remove the Places SDK pin in `android/build.gradle.kts` if the search
      plugin has been updated for Places SDK 5.x (or 0.3.0 plugin works).

## Play Store / App Store
- [ ] Background location declaration + prominent in-app disclosure (Play).
- [ ] Data Safety form and App Store privacy details (location, account data).
- [ ] Privacy policy URL; account deletion flow in the app.
- [ ] Exact alarm permission (`SCHEDULE_EXACT_ALARM`) justification (Play).
- [ ] App icons/splash/screenshots; versionCode bump.

## iOS
Done (verified on the iOS 27.2 simulator, Xcode 27.2, Flutter 3.44.9):
- App builds and launches; Firebase config is packaged; UIScene lifecycle
  adopted (iOS 27 requires it); deployment target is iOS 15.

Still open:
- [ ] Switch the team to Flutter 3.44.9 everywhere (Android build also verified
      with it; Gradle 8.12 / AGP 8.9.1 only produce "upgrade soon" warnings).
- [ ] Upgrade plugins for UIScene + newer APIs: native_geofence (1.5.x),
      flutter_local_notifications (23.x), firebase_auth / google_sign_in
      (log warns "deprecated application lifecycle events"). Re-test Android.
- [ ] iOS place search: the current plugin uses the legacy Places iOS SDK
      (likely unusable on a 2025 Google project). Needs the new Places SDK
      for iOS; test on a real iPhone before shipping.
- [ ] iOS notification chime: add a sound file to the Xcode project (Android
      already has `reminder_chime.wav`); Alarm style is Android-only for now.
- [ ] iOS geofencing with >20 places only refreshes when the app opens until
      native_geofence is upgraded (callbacks can re-register geofences).
- [ ] Real iPhone test of "Always" location, geofence events, notifications,
      Google Sign-In (needs Apple ID signing; paid Apple Developer Program
      needed for TestFlight / App Store).
- [ ] Location permission is requested at first launch, before sign-in. Move it
      to a contextual explanation (both platforms).
- [ ] Add a new Apple "Privacy Manifest" review before App Store submission.

## Firebase
- [ ] Publish `firestore.rules` changes whenever they change; add Storage rules
      before photos ship.
- [ ] Enforce App Check only after a Play Integrity / App Attest setup is tested.

## Spoken reminders (added Dec 2026)
- [ ] Android: drive with Android Auto connected; confirm a location reminder is spoken through the car speakers and the activity log shows "Spoke ... aloud".
- [ ] iOS (real iPhone only): confirm speech with CarPlay / Bluetooth while the app is in the background.
- [ ] App Store review: Info.plist has `UIBackgroundModes = audio`, used only for spoken reminder prompts. Explain this in the review notes.
- [ ] Local plugin `packages/spoken_alert` has CocoaPods support only; add a `Package.swift` before Flutter drops CocoaPods.
- [ ] iOS: add the "Time Sensitive Notifications" capability (entitlement `com.apple.developer.usernotifications.time-sensitive`) once on a paid Apple Developer account, so Attention reminders break through Focus. Until then iOS delivers them as normal notifications (chime still plays).
- [ ] Google Play Console: declare foreground service types `location` (geofence handling) and `mediaPlayback` (spoken date/time reminders) under App content > Foreground service permissions, with a short video of a spoken reminder.
- [ ] Spoken date/time reminders: test on Android (app closed, screen off) and on iPhone/iPad (recorded notification sound).

## Secrets backup
- [ ] Keep the encrypted disk image "MapMinder Secrets" (Disk Utility, AES-256, read/write) in cloud storage; password in a password manager.
- [ ] When the Android upload keystore (.jks) is created for the Play Store release: add the .jks and a note with store password, key alias and key password to the disk image. Keystore passwords live in android/key.properties (git-ignored).
- [ ] Enroll in Play App Signing (default for new apps). A lost upload key can then be reset via Play Console > Setup > App signing.
- [ ] iOS spoken place reminders use a pre-recorded notification sound (iOS forbids starting audio after a background location wake: audiomxd "Cannot start playing"). Verify on a real device: open the app once after adding/editing places so recordings exist (Library/Sounds/mm_speech_*.caf).
- [ ] iOS Focus / Do Not Disturb hides reminders unless Time Sensitive is allowed. Time Sensitive needs a PAID Apple Developer account (personal teams are rejected). Then add `com.apple.developer.usernotifications.time-sensitive` in Runner.entitlements.

## Google Play (existing Play Console account)
- [ ] Create the upload keystore (.jks) + android/key.properties (git-ignored); add its SHA-1 (and Play App Signing SHA-1 after first upload) to the Android Maps key restriction and to Firebase (Google Sign-In).
- [ ] Build an App Bundle: `flutter build appbundle --release`; enable R8 only after testing keep rules.
- [ ] Closed testing track: invite >= 12 testers (Google accounts), keep them opted in 14 consecutive days (personal accounts created after 13 Nov 2023). Sideloaded APK testers do NOT count.
- [ ] Testers who had the sideloaded APK must uninstall it first (different signature).
- [ ] Play Console: Data safety form, foreground service declarations (location, mediaPlayback), background location declaration + video, privacy policy URL, content rating, target audience.
- [ ] Apply for production access from the Dashboard.

## Apple App Store
- [ ] Apple Developer Program ($99/yr); identity check 1–2 days.
- [ ] App Store Connect app record (bundle id com.mapminder.app); Time Sensitive capability; distribution signing.
- [ ] TestFlight: internal testers (no review) → external testers (beta review for the first build, usually < 1 day). Builds expire after 90 days.
- [ ] App Store submission: screenshots, privacy policy URL, App Privacy answers, review notes explaining "Always" location and background audio (spoken reminders).
