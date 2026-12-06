import 'package:flutter/foundation.dart';

/// TEMPLATE. Copy to maps_keys.dart and fill in your keys.
/// maps_keys.dart is not checked in (see .gitignore and README.md).
///
/// Google Maps Platform keys used by Places search.
///
/// These are the SAME restricted client keys already embedded in
/// AndroidManifest.xml and AppDelegate.swift (keep them in sync). They are
/// safe to ship only because they are restricted in Google Cloud Console:
///  * Android key: restricted to package `com.mapminder.app` + the app's
///    signing certificate SHA-1, and to the Maps/Places APIs.
///  * iOS key: restricted to bundle id `com.mapminder.app`, and to the
///    Maps/Places APIs.
/// The native Places SDK sends the app's identity with every request, which is
/// what makes those restrictions enforceable (plain REST calls cannot).
const String kAndroidMapsApiKey = 'YOUR_ANDROID_MAPS_API_KEY';
const String kIosMapsApiKey = 'YOUR_IOS_MAPS_API_KEY';

String mapsApiKeyForPlatform() {
  return defaultTargetPlatform == TargetPlatform.iOS
      ? kIosMapsApiKey
      : kAndroidMapsApiKey;
}
