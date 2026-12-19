import 'package:drift/drift.dart' show Value;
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
import '../domain/announcement_planner.dart';
import '../domain/precise_places.dart';
import '../domain/geofence_event_handler.dart';
import '../domain/presence.dart';
import 'background_notes.dart';

/// Whether this platform can re-register geofences from a background callback
/// (the "tracker" refresh). native_geofence 1.2.1 supports it on Android only.
bool get trackerSupportedOnThisPlatform =>
    defaultTargetPlatform == TargetPlatform.android;

/// iOS: small places use a warning area + precise GPS (PreciseTracker).
bool get preciseTrackingOnThisPlatform =>
    defaultTargetPlatform == TargetPlatform.iOS;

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
    await importBackgroundNotes(db);
    final notifications = NotificationService();
    await notifications.initialize(configureTimezone: false);

    // The user's chosen alert style (the handler has no access to app state).
    var style = AlertStyle.attention;
    var speakMode = SpeakMode.carAudioOnly;
    var spokenContent = SpokenContent.notificationText;
    var speakAsCall = kDefaultSpeakAsCall;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      style = AlertStyle.fromName(prefs.getString(kAlertStylePrefsKey));
      final speech = readSpeechSettings(prefs);
      speakMode = speech.mode;
      spokenContent = speech.content;
      speakAsCall = speech.asCall;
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
        var route = 'unknown';
        // Start it after the notification sound so the two do not overlap
        // (Android Auto mutes the sound; the short wait is harmless there).
        if (speakMode != SpeakMode.off) {
          await Future<void>.delayed(style == AlertStyle.attention
              ? kChimeDuration
              : kStandardSoundDuration);
        }
        final outcome = await speaker.speakReminder(
          title: title,
          body: body,
          mode: speakMode,
          content: spokenContent,
          asCall: speakAsCall,
          onRoute: (r) => route = r,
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
                      ? 'Spoke "$title" aloud via ${describeSpeechRoute(route)} '
                          '(audio focus granted).'
                      : 'Spoke "$title" via ${describeSpeechRoute(route)}, but '
                          'the phone refused audio focus (it may not have '
                          'been heard).',
                  reminderId: reminderId)
              .catchError((Object _) {});
        }
      },
    );

    // Several places in one event (e.g. two shops in one mall): oldest
    // place first. Each is handled (and on Android spoken) before the next.
    final created = <String, DateTime?>{};
    for (final g in params.geofences) {
      if (g.id == kTrackerGeofenceId) continue;
      created[g.id] = (await db.locationReminderById(g.id))?.entryCreatedAt;
    }
    final ordered = [
      ...params.geofences.where((g) => g.id == kTrackerGeofenceId),
      ...orderByPlaceAge(created.keys.toList(), (id) => created[id])
          .map((id) => params.geofences.firstWhere((g) => g.id == id)),
    ];
    if (preciseTrackingOnThisPlatform) {
      // Fires posted by precise tracking since the last time: add them to
      // the cooldowns and the activity log first.
      try {
        final fires = await const SpokenAlert().takePreciseFires();
        await importPreciseFires(
            db, [for (final m in fires) ?PreciseFire.fromMap(m)]);
      } catch (_) {}
    }
    for (final geofence in ordered) {
      if (preciseTrackingOnThisPlatform && geofence.id != kTrackerGeofenceId) {
        final row = await db.locationReminderById(geofence.id);
        if (row != null && needsPreciseTracking(row.radiusMeters)) {
          // The warning area of a small place: follow the position with GPS;
          // the reminder fires at the real distance (PreciseTracker).
          if (params.event == GeofenceEvent.enter) {
            var started = false;
            try {
              started = await const SpokenAlert().startPreciseTracking();
            } catch (_) {}
            // iOS may report the same warning area twice in a row: log it
            // at most once per place per 10 minutes.
            final kind = started ? 'location_approach' : 'error';
            final last = await db.lastEventAt(kind, geofence.id);
            if (last == null ||
                DateTime.now().difference(last) > const Duration(minutes: 10)) {
              await db.logEvent(
                kind,
                started
                    ? 'Near "${row.title}": watching your position precisely.'
                    : 'Near "${row.title}", but precise tracking could not '
                        'start (open the app once to set it up).',
                reminderId: geofence.id,
              );
            }
          }
          continue;
        }
      }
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
        final text =
            spokenReminderText(title: title, body: body, content: content);
        sound = await plugin.existingSpeechSound(text);
        if (sound == null) {
          // Missing (e.g. a place added on another device): try to record it
          // now. Recording does not play audio, so iOS may allow it in the
          // background; give up after a few seconds and use the chime.
          try {
            sound = await plugin
                .prepareSpeechSound(text)
                .timeout(const Duration(seconds: 6));
          } catch (_) {}
          if (sound == null) {
            reason = 'its recording is missing and could not be made in time '
                '(open the app once to prepare it)';
          }
        }
      }
    } catch (e) {
      reason = '$e';
    }
  }
  // Several places firing together play one after another (oldest place
  // first), each as a notification scheduled for its turn.
  var durationMs = (style == AlertStyle.attention
          ? kChimeDuration
          : kStandardSoundDuration)
      .inMilliseconds;
  if (sound != null) {
    try {
      durationMs = await const SpokenAlert().soundDurationMs(sound) ?? durationMs;
    } catch (_) {}
  }
  var waitMs = 0;
  try {
    waitMs = await _queueIosAnnouncement(
      db: db,
      notifications: notifications,
      reminderId: reminderId,
      entryId: entryId,
      title: title,
      body: body,
      style: style,
      sound: sound,
      durationMs: durationMs,
    );
  } catch (e) {
    // Never lose the reminder because of the queue.
    await notifications.showLocationReminder(
      reminderId: reminderId,
      entryId: entryId,
      title: title,
      body: body,
      style: style,
      iosSound: sound,
    );
    try {
      await db.logEvent('error', 'Announcement queue failed: $e',
          reminderId: reminderId);
    } catch (_) {}
  }
  final when = waitMs > 2500 ? ' in ${(waitMs / 1000).round()} s, after the others' : '';
  try {
    if (sound != null) {
      await db.logEvent('location_spoken',
          'Spoke "$title" aloud (as the notification sound)$when.',
          reminderId: reminderId);
    } else if (reason.isNotEmpty) {
      await db.logEvent('error', 'Could not speak "$title": $reason',
          reminderId: reminderId);
    }
  } catch (_) {}
}

/// Length of the Map Minder chime (reminder_chime.wav, 2.6 s) and a rough
/// length for the phone's standard notification sound.
const Duration kChimeDuration = Duration(milliseconds: 2700);
const Duration kStandardSoundDuration = Duration(milliseconds: 1500);

/// iOS: puts a place reminder in the announcement queue and (re)schedules
/// every waiting notification for its turn. Returns the wait in ms.
Future<int> _queueIosAnnouncement({
  required AppDatabase db,
  required NotificationService notifications,
  required String reminderId,
  required String entryId,
  required String title,
  required String body,
  required AlertStyle style,
  required String? sound,
  required int durationMs,
}) async {
  final now = DateTime.now();
  await db.deleteAnnouncementsEndedBefore(
      now.subtract(const Duration(minutes: 2)));
  final rows = await db.announcements();
  final placeCreatedAt =
      (await db.locationReminderById(reminderId))?.entryCreatedAt;
  final layout = layoutAnnouncements(
    existing: [
      for (final r in rows)
        Announcement(
          id: r.reminderId,
          startAt: DateTime.fromMillisecondsSinceEpoch(r.startAtMs),
          duration: Duration(milliseconds: r.durationMs),
          placeCreatedAt: r.entryCreatedAt,
        ),
    ],
    newItem: Announcement(
      id: reminderId,
      startAt: now,
      duration: Duration(milliseconds: durationMs),
      placeCreatedAt: placeCreatedAt,
    ),
    now: now,
  );

  // Move waiting ones whose turn changed.
  for (final r in rows) {
    final at = layout[r.reminderId];
    if (at == null || r.reminderId == reminderId) continue;
    if (at.millisecondsSinceEpoch == r.startAtMs) continue;
    await db.putAnnouncement(r.copyWith(startAtMs: at.millisecondsSinceEpoch).toCompanion(true));
    await notifications.showLocationReminderAt(
      reminderId: r.reminderId,
      entryId: r.entryId,
      title: r.title,
      body: r.body,
      at: at,
      style: AlertStyle.fromName(r.style),
      iosSound: r.sound,
    );
  }

  final at = layout[reminderId]!;
  await db.putAnnouncement(AnnouncementQueueCompanion.insert(
    reminderId: reminderId,
    entryId: entryId,
    title: title,
    body: body,
    sound: Value(sound),
    style: style.name,
    entryCreatedAt: Value(placeCreatedAt),
    startAtMs: at.millisecondsSinceEpoch,
    durationMs: durationMs,
  ));
  await notifications.showLocationReminderAt(
    reminderId: reminderId,
    entryId: entryId,
    title: title,
    body: body,
    at: at,
    style: style,
    iosSound: sound,
  );
  return at.difference(now).inMilliseconds;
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
