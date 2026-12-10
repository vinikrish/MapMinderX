import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../app/providers.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/notifications/spoken_reminders.dart';
import '../../../../core/permissions/permission_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../entries/presentation/providers/entry_providers.dart';
import '../../../geofence/background/geofence_callback.dart';
import '../../../geofence/data/geofence_sync_service.dart';
import '../../../geofence/data/native_geofence_service.dart';
import '../../../geofence/domain/geofence_event_handler.dart';
import '../../../geofence/domain/presence.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/reminder_repository.dart';
import '../../data/time_reminder_speech.dart';
import '../../domain/reminder.dart';
import '../../domain/reminder_texts.dart';
import '../../domain/repeat_rule.dart';
import '../../domain/time_notification_planner.dart';

// ── services ─────────────────────────────────────────────────────────────────

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return FirestoreReminderRepository();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return const PermissionService();
});

final nativeGeofenceServiceProvider = Provider<NativeGeofenceService>((ref) {
  return NativeGeofenceService();
});

final geofenceSyncServiceProvider = Provider<GeofenceSyncService>((ref) {
  return GeofenceSyncService(
    database: ref.watch(appDatabaseProvider),
    native: ref.watch(nativeGeofenceServiceProvider),
    platformLimit: platformGeofenceLimit,
    trackerSupported: trackerSupportedOnThisPlatform,
  );
});

// ── data ─────────────────────────────────────────────────────────────────────

/// All of the signed-in user's reminders (location and time).
final remindersProvider = StreamProvider<List<Reminder>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  return ref.watch(reminderRepositoryProvider).watchReminders(user.uid);
});

/// Entry id of a tapped notification, waiting to be opened by the router.
final notificationTapProvider = StateProvider<String?>((ref) => null);

/// Current permission state. Invalidate after the user returns from Settings.
final permissionSnapshotProvider =
    FutureProvider.autoDispose<PermissionSnapshot>((ref) {
  return ref.watch(permissionServiceProvider).snapshot();
});

/// Android: whether exact alarms are allowed (always true on iOS).
final exactAlarmsAllowedProvider = FutureProvider.autoDispose<bool>((ref) {
  return ref.watch(notificationServiceProvider).canScheduleExact();
});

/// Recent reminder activity for the diagnostics screen.
final reminderEventLogProvider =
    StreamProvider.autoDispose<List<ReminderEventLog>>((ref) {
  return ref.watch(appDatabaseProvider).watchRecentEvents();
});

// ── sync state ───────────────────────────────────────────────────────────────

class ReminderSyncState {
  const ReminderSyncState({
    required this.geofence,
    required this.scheduledTimeNotifications,
    required this.lastSyncedAt,
    required this.error,
  });

  const ReminderSyncState.initial()
      : geofence = const GeofenceSyncResult.empty(),
        scheduledTimeNotifications = 0,
        lastSyncedAt = null,
        error = null;

  final GeofenceSyncResult geofence;
  final int scheduledTimeNotifications;
  final DateTime? lastSyncedAt;
  final String? error;
}

/// Keeps the OS in line with the user's reminders.
///
/// Runs (debounced, never concurrently) when entries, reminders, settings or
/// the signed-in user change, and when the app returns to the foreground. It
/// (1) rewrites the local reminder index, (2) registers the right geofences
/// with the OS, (3) schedules time-reminder notifications. On sign-out it
/// removes all of that, so no reminder data of a previous user is left.
const _kLastForcedGeofenceRefresh = 'geofence.lastForcedRefreshAt';

class ReminderSyncController extends Notifier<ReminderSyncState> {
  Timer? _debounce;
  bool _running = false;
  bool _runAgain = false;
  _ResumeObserver? _observer;

  @override
  ReminderSyncState build() {
    ref.listen(entriesProvider, (_, __) => requestSync());
    ref.listen(remindersProvider, (_, __) => requestSync());
    ref.listen(settingsProvider, (prev, next) {
      if (prev != next) requestSync();
    });
    ref.listen(authStateProvider, (_, __) => requestSync());

    _observer = _ResumeObserver(() {
      // Follow time zone changes made while the app was in the background.
      unawaited(ref.read(notificationServiceProvider).refreshLocalTimezone());
      requestSync(delay: const Duration(milliseconds: 100));
    });
    WidgetsBinding.instance.addObserver(_observer!);

    ref.onDispose(() {
      _debounce?.cancel();
      final observer = _observer;
      if (observer != null) WidgetsBinding.instance.removeObserver(observer);
    });
    return const ReminderSyncState.initial();
  }

  /// Schedules a sync soon. Multiple calls are merged.
  void requestSync({Duration delay = const Duration(milliseconds: 500)}) {
    _debounce?.cancel();
    _debounce = Timer(delay, () => unawaited(syncNow()));
  }

  Future<void> syncNow() async {
    if (_running) {
      _runAgain = true;
      return;
    }
    _running = true;
    try {
      do {
        _runAgain = false;
        await _runOnce();
      } while (_runAgain);
    } finally {
      _running = false;
    }
  }

  Future<void> _runOnce() async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      await _clearAll();
      return;
    }

    final entries = ref.read(entriesProvider).valueOrNull;
    final reminders = ref.read(remindersProvider).valueOrNull;
    if (entries == null || reminders == null) return; // still loading

    final settings = ref.read(settingsProvider);
    final db = ref.read(appDatabaseProvider);
    final notifications = ref.read(notificationServiceProvider);
    final now = DateTime.now();
    final entryById = {for (final e in entries) e.id: e};

    var geofenceResult = state.geofence;
    var scheduledCount = state.scheduledTimeNotifications;
    String? error;

    // 1) Location reminders -> local index -> OS geofences.
    try {
      final rows = <LocationReminderIndexCompanion>[];
      for (final r in reminders) {
        if (!r.isLocation || !r.enabled) continue;
        final entry = entryById[r.entryId];
        if (entry == null) continue; // place was deleted
        rows.add(LocationReminderIndexCompanion.insert(
          reminderId: r.id,
          entryId: entry.id,
          title: Value(entry.title),
          body: Value(locationReminderBody(entry.notes)),
          latitude: entry.latitude,
          longitude: entry.longitude,
          radiusMeters: r.radiusMeters ?? settings.defaultRadiusMeters,
          cooldownSeconds: Value(settings.cooldown.inSeconds),
          updatedAt: now,
        ));
      }
      await db.replaceLocationIndex(rows);

      // Recent position: picks the nearest places when they do not all fit,
      // and records which places the user is in right now.
      Position? position;
      try {
        position = await Geolocator.getLastKnownPosition();
      } catch (_) {}
      LocationFix? presenceFix;
      if (position != null &&
          !position.isMocked &&
          now.difference(position.timestamp).abs() <
              const Duration(minutes: 2)) {
        presenceFix = LocationFix(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracyMeters: position.accuracy,
          speedMetersPerSecond: position.speed < 0 ? 0 : position.speed,
        );
      }

      // Re-create every geofence at most every 12 hours: Google Play services
      // can drop them (app update, Play services update) while the plugin's
      // own list still shows them. Doing it on every app open is not needed.
      final prefs = ref.read(sharedPreferencesProvider);
      final lastForced = DateTime.tryParse(
          prefs.getString(_kLastForcedGeofenceRefresh) ?? '');
      final force = lastForced == null ||
          now.difference(lastForced) > const Duration(hours: 12);

      geofenceResult = await ref
          .read(geofenceSyncServiceProvider)
          .reconcile(
            userLatitude: position?.latitude,
            userLongitude: position?.longitude,
            forceReregister: force,
            presenceFix: presenceFix,
          );
      if (force && geofenceResult.errors.isEmpty) {
        await prefs.setString(
            _kLastForcedGeofenceRefresh, now.toIso8601String());
      }
    } catch (e) {
      error = 'Location reminders: $e';
      await _safeLog(db, 'error', 'Location reminder sync failed: $e');
    }

    // 2) Time reminders -> scheduled notifications.
    try {
      final inputs = <TimeReminderInput>[];
      for (final r in reminders) {
        if (!r.isTime || !r.enabled) continue;
        final entry = entryById[r.entryId];
        if (entry == null) continue;
        inputs.add(TimeReminderInput(
          reminder: r,
          title: entry.title,
          body: timeReminderBody(entry.notes),
        ));
      }
      final planned = planTimeNotifications(
        inputs: inputs,
        now: now,
        maxTotal: defaultTargetPlatform == TargetPlatform.iOS
            ? kIosMaxScheduledNotifications
            : kAndroidMaxScheduledNotifications,
      );
      // Spoken date/time reminders (a failure must not block notifications).
      var iosSounds = const <String, String>{};
      try {
        final locationTexts = <String>[];
        for (final r in reminders) {
          if (!r.isLocation || !r.enabled) continue;
          final entry = entryById[r.entryId];
          if (entry == null) continue;
          // Must match the text built by the background handler exactly
          // (GeofenceEventHandler substitutes the same defaults).
          locationTexts.add(spokenReminderText(
            title: locationNotificationTitle(entry.title),
            body: locationNotificationBody(locationReminderBody(entry.notes)),
            content: settings.spokenContent,
          ));
        }
        iosSounds = await applyTimeReminderSpeech(
          planned: planned,
          enabled: settings.speakTimeReminders,
          mode: settings.speakMode,
          content: settings.spokenContent,
          now: now,
          iosLocationTexts: locationTexts,
        );
      } catch (e) {
        await _safeLog(db, 'error', 'Spoken date/time reminders: $e');
      }
      scheduledCount = await notifications.replaceScheduledTimeNotifications(
        planned,
        style: settings.alertStyle,
        iosSoundByReminderId: iosSounds,
      );
    } catch (e) {
      error = '${error == null ? '' : '$error; '}Time reminders: $e';
      await _safeLog(db, 'error', 'Time reminder sync failed: $e');
    }

    state = ReminderSyncState(
      geofence: geofenceResult,
      scheduledTimeNotifications: scheduledCount,
      lastSyncedAt: now,
      error: error,
    );
  }

  /// Removes everything reminder-related from the device (sign-out).
  Future<void> _clearAll() async {
    final db = ref.read(appDatabaseProvider);
    try {
      await ref.read(nativeGeofenceServiceProvider).removeAll();
    } catch (e) {
      debugPrint('ReminderSyncController: removeAll failed: $e');
    }
    try {
      await ref
          .read(notificationServiceProvider)
          .cancelAllScheduledTimeNotifications();
    } catch (e) {
      debugPrint('ReminderSyncController: cancel notifications failed: $e');
    }
    try {
      await clearTimeReminderSpeech();
    } catch (e) {
      debugPrint('ReminderSyncController: clearing speech failed: $e');
    }
    try {
      await db.clearLocationIndex();
      await db.clearEvents();
    } catch (e) {
      debugPrint('ReminderSyncController: clearing database failed: $e');
    }
    state = const ReminderSyncState.initial();
  }

  Future<void> _safeLog(AppDatabase db, String kind, String message) async {
    try {
      await db.logEvent(kind, message);
    } catch (_) {}
  }
}

final reminderSyncControllerProvider =
    NotifierProvider<ReminderSyncController, ReminderSyncState>(
        ReminderSyncController.new);

class _ResumeObserver extends WidgetsBindingObserver {
  _ResumeObserver(this._onResume);

  final VoidCallback _onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResume();
  }
}

// ── actions used by the UI ───────────────────────────────────────────────────

/// Creates, updates and removes reminders. The UI calls these; the sync
/// controller then updates the OS automatically.
class ReminderActions {
  ReminderActions(this._ref);

  final Ref _ref;

  String _userId() {
    final user = _ref.read(currentUserProvider);
    if (user == null) throw StateError('Not signed in.');
    return user.uid;
  }

  Reminder? _existing(String id) {
    final list = _ref.read(remindersProvider).valueOrNull ?? const [];
    for (final r in list) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Creates or updates the place's location reminder.
  Future<void> saveLocationReminder({
    required String entryId,
    required double radiusMeters,
    bool enabled = true,
  }) async {
    final uid = _userId();
    final id = Reminder.idFor(entryId, ReminderType.location);
    final now = DateTime.now();
    await _ref.read(reminderRepositoryProvider).upsert(Reminder(
          id: id,
          ownerId: uid,
          entryId: entryId,
          type: ReminderType.location,
          enabled: enabled,
          radiusMeters: radiusMeters,
          createdAt: _existing(id)?.createdAt ?? now,
          updatedAt: now,
        ));
  }

  /// Creates or updates the place's time reminder.
  ///
  /// [scheduledLocal] is a wall-clock local date and time.
  Future<void> saveTimeReminder({
    required String entryId,
    required DateTime scheduledLocal,
    RepeatRule repeat = RepeatRule.none,
    bool enabled = true,
  }) async {
    final uid = _userId();
    final id = Reminder.idFor(entryId, ReminderType.time);
    final now = DateTime.now();
    await _ref.read(reminderRepositoryProvider).upsert(Reminder(
          id: id,
          ownerId: uid,
          entryId: entryId,
          type: ReminderType.time,
          enabled: enabled,
          scheduledLocal: scheduledLocal,
          timezone: _ref.read(notificationServiceProvider).currentTimezoneName,
          repeat: repeat,
          createdAt: _existing(id)?.createdAt ?? now,
          updatedAt: now,
        ));
  }

  /// Turns an existing reminder on or off without losing its settings.
  Future<void> setEnabled(Reminder reminder, bool enabled) {
    return _ref.read(reminderRepositoryProvider).upsert(
          reminder.copyWith(enabled: enabled, updatedAt: DateTime.now()),
        );
  }

  /// Deletes one reminder of a place.
  Future<void> remove(String entryId, ReminderType type) {
    return _ref
        .read(reminderRepositoryProvider)
        .delete(Reminder.idFor(entryId, type));
  }

  /// Deletes every reminder of a place. Call when the place is deleted.
  Future<void> deleteAllForEntry(String entryId) {
    return _ref
        .read(reminderRepositoryProvider)
        .deleteForEntry(entryId, _userId());
  }
}

final reminderActionsProvider = Provider<ReminderActions>((ref) {
  return ReminderActions(ref);
});
