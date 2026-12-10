import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:native_geofence/native_geofence.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spoken_alert/spoken_alert.dart';

import '../../../core/database/app_database.dart';
import '../../../core/notifications/alert_style.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/notifications/spoken_reminders.dart';
import '../data/geofence_sync_service.dart';
import '../data/native_geofence_service.dart';
import '../domain/active_geofence_selector.dart';
import '../domain/geofence_event_handler.dart';
import '../domain/presence.dart';

/// Whether this platform can re-register geofences from a background callback
/// (the "tracker" refresh). native_geofence 1.2.1 supports it on Android only.
bool get trackerSupportedOnThisPlatform =>
    defaultTargetPlatform == TargetPlatform.android;

int get platformGeofenceLimit => defaultTargetPlatform == TargetPlatform.iOS
    ? kIosGeofenceLimit
    : kAndroidGeofenceLimit;

/// Entry point the OS calls when a monitored geofence fires, even if the app
/// is closed. Runs in a background isolate: no Riverpod, no Firestore.
@pragma('vm:entry-point')
Future<void> mapMinderGeofenceCallback(GeofenceCallbackParams params) async {
  final db = AppDatabase();
  // Android 17 "background audio hardening" ignores audio focus requests from
  // background apps that are not running a foreground service. Without focus,
  // music is not lowered and Android Auto does not open the car's voice
  // channel, so spoken reminders are not heard. Android allows starting a
  // foreground service right after a geofence event, so do it first, before
  // the location check and the speech. (No effect on iOS.)
  var promoted = false;
  if (defaultTargetPlatform == TargetPlatform.android &&
      params.geofences.any((g) => g.id != kTrackerGeofenceId)) {
    try {
      await NativeGeofenceBackgroundManager.instance.promoteToForeground();
      promoted = true;
    } catch (e) {
      try {
        await db.logEvent(
            'error', 'Could not start the foreground service: $e');
      } catch (_) {}
    }
  }
  try {
    final notifications = NotificationService();
    await notifications.initialize(configureTimezone: false);

    // The user's chosen alert style (the handler has no access to app state).
    var style = AlertStyle.attention;
    var speakMode = SpeakMode.carAudioOnly;
    var spokenContent = SpokenContent.notificationText;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      style = AlertStyle.fromName(prefs.getString(kAlertStylePrefsKey));
      final speech = readSpeechSettings(prefs);
      speakMode = speech.mode;
      spokenContent = speech.content;
    } catch (_) {}
    final speaker = ReminderSpeaker();

    // One fresh position per event, fetched only if a decision needs it.
    Future<LocationFix?>? fix;
    final handler = GeofenceEventHandler(
      database: db,
      currentFix: () => fix ??= backgroundFix(),
      showNotification: ({
        required String reminderId,
        required String entryId,
        required String title,
        required String body,
      }) async {
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          await _showIosLocationReminder(
            db: db,
            notifications: notifications,
            reminderId: reminderId,
            entryId: entryId,
            title: title,
            body: body,
            style: style,
            mode: speakMode,
            content: spokenContent,
          );
          return;
        }
        await notifications.showLocationReminder(
          reminderId: reminderId,
          entryId: entryId,
          title: title,
          body: body,
          style: style,
        );
        // Speech is extra: a failure here must not undo the notification.
        final outcome = await speaker.speakReminder(
          title: title,
          body: body,
          mode: speakMode,
          content: spokenContent,
          onError: (e) => db
              .logEvent('error', 'Could not speak "$title": $e',
                  reminderId: reminderId)
              .catchError((Object _) {}),
        );
        if (outcome == SpeakOutcome.spoken ||
            outcome == SpeakOutcome.spokenWithoutFocus) {
          await db
              .logEvent(
                  'location_spoken',
                  outcome == SpeakOutcome.spoken
                      ? 'Spoke "$title" aloud.'
                      : 'Spoke "$title" aloud, but the phone refused audio '
                          'focus (car may not have played it).',
                  reminderId: reminderId)
              .catchError((Object _) {});
        }
      },
    );

    for (final geofence in params.geofences) {
      if (geofence.id == kTrackerGeofenceId) {
        // The user left the tracker circle: recompute the nearest places.
        await _refreshAfterTrackerExit(db, params.location);
        continue;
      }
      if (params.event == GeofenceEvent.enter) {
        await handler.handleEnter(geofence.id);
      } else if (params.event == GeofenceEvent.exit) {
        await handler.handleExit(geofence.id);
      }
    }
  } catch (e, stack) {
    debugPrint('mapMinderGeofenceCallback failed: $e\n$stack');
    try {
      await db.logEvent('error', 'Geofence handler crashed: $e');
    } catch (_) {}
  } finally {
    if (promoted) {
      try {
        await NativeGeofenceBackgroundManager.instance.demoteToBackground();
      } catch (_) {}
    }
    await db.close();
  }
}

/// iOS: an app woken in the background by a location event may not start
/// audio (audiomxd: "Cannot start playing"), so the spoken reminder is the
/// notification's sound, recorded beforehand while the app was open. iOS
/// plays notification sounds itself (speaker, Bluetooth). Checking the audio
/// route is allowed in the background.
Future<void> _showIosLocationReminder({
  required AppDatabase db,
  required NotificationService notifications,
  required String reminderId,
  required String entryId,
  required String title,
  required String body,
  required AlertStyle style,
  required SpeakMode mode,
  required SpokenContent content,
}) async {
  String? sound;
  var reason = '';
  if (mode != SpeakMode.off) {
    try {
      const plugin = SpokenAlert();
      final speak = mode == SpeakMode.always ||
          await plugin.isCarOrBluetoothAudioConnected();
      if (speak) {
        sound = await plugin.existingSpeechSound(
            spokenReminderText(title: title, body: body, content: content));
        if (sound == null) {
          reason = 'the recording is missing (open the app once to prepare it)';
        }
      }
    } catch (e) {
      reason = '$e';
    }
  }
  await notifications.showLocationReminder(
    reminderId: reminderId,
    entryId: entryId,
    title: title,
    body: body,
    style: style,
    iosSound: sound,
  );
  try {
    if (sound != null) {
      await db.logEvent('location_spoken',
          'Spoke "$title" aloud (as the notification sound).',
          reminderId: reminderId);
    } else if (reason.isNotEmpty) {
      await db.logEvent('error', 'Could not speak "$title": $reason',
          reminderId: reminderId);
    }
  } catch (_) {}
}

/// A fresh position for checking geofence events, or null if none is
/// available within 20 seconds.
Future<LocationFix?> backgroundFix() async {
  try {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    if (p.isMocked) return null; // never trust a fake position
    return LocationFix(
      latitude: p.latitude,
      longitude: p.longitude,
      accuracyMeters: p.accuracy,
      speedMetersPerSecond: p.speed < 0 ? 0 : p.speed,
    );
  } catch (e) {
    debugPrint('backgroundFix failed: $e');
    return null;
  }
}

Future<void> _refreshAfterTrackerExit(AppDatabase db, Location? where) async {
  if (!trackerSupportedOnThisPlatform) return;
  final sync = GeofenceSyncService(
    database: db,
    native: NativeGeofenceService(),
    platformLimit: platformGeofenceLimit,
    trackerSupported: true,
  );
  await sync.reconcile(
    userLatitude: where?.latitude,
    userLongitude: where?.longitude,
  );
}
