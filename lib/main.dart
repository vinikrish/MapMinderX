import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/notifications/notification_service.dart';
import 'features/reminders/presentation/providers/reminder_providers.dart';
import 'features/settings/presentation/providers/settings_providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await _activateAppCheck();

  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );

  await _initializeReminders(container);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MapMinderApp(),
    ),
  );
}

/// App Check must never stop the app from starting (for example a sideloaded
/// release build cannot pass Play Integrity). Enforcement is a Firebase
/// console setting, not something the app depends on to run.
Future<void> _activateAppCheck() async {
  try {
    if (kDebugMode) {
      await FirebaseAppCheck.instance.activate(
        androidProvider: AndroidProvider.debug,
        appleProvider: AppleProvider.debug,
      );
    } else {
      await FirebaseAppCheck.instance.activate(
        androidProvider: AndroidProvider.playIntegrity,
        appleProvider: AppleProvider.deviceCheck,
      );
    }
  } catch (e) {
    debugPrint('App Check activation failed: $e');
  }
}

/// Prepares notifications and the geofence plugin. Failures are logged and
/// never block the app: the rest of Map Minder still works without them.
Future<void> _initializeReminders(ProviderContainer container) async {
  final notifications = container.read(notificationServiceProvider);

  void openEntry(String payload) {
    final entryId = entryIdFromPayload(payload);
    if (entryId != null) {
      container.read(notificationTapProvider.notifier).state = entryId;
    }
  }

  try {
    await notifications.initialize(onTap: openEntry);
    // The app may have been started by tapping a notification.
    final launchPayload = await notifications.launchPayload();
    if (launchPayload != null) openEntry(launchPayload);
  } catch (e) {
    debugPrint('Notification setup failed: $e');
  }

  try {
    await container.read(nativeGeofenceServiceProvider).initialize();
  } catch (e) {
    debugPrint('Geofence setup failed: $e');
  }
}
