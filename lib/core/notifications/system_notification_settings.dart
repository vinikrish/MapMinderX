import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

/// Opens the operating system's own sound / vibration settings for a
/// notification channel (Android) or the app's notification settings (iOS).
///
/// This is where the user can pick any sound, change vibration, or allow the
/// notification to appear on the lock screen.
Future<void> openSystemNotificationSettings(String androidChannelId) async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    final info = await PackageInfo.fromPlatform();
    await AndroidIntent(
      action: 'android.settings.CHANNEL_NOTIFICATION_SETTINGS',
      arguments: <String, dynamic>{
        'android.provider.extra.APP_PACKAGE': info.packageName,
        'android.provider.extra.CHANNEL_ID': androidChannelId,
      },
      flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
    ).launch();
    return;
  }
  await openAppSettings();
}
