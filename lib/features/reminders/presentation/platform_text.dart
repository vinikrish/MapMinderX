import 'package:flutter/foundation.dart';

/// True on iOS. Used to pick wording that matches each platform.
bool get isIOSPlatform => defaultTargetPlatform == TargetPlatform.iOS;

/// True on Android.
bool get isAndroidPlatform => defaultTargetPlatform == TargetPlatform.android;

/// How the "background location" choice is named on this platform.
String get alwaysLocationLabel =>
    isIOSPlatform ? 'Always' : 'Allow all the time';
