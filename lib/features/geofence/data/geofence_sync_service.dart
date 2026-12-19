import 'package:flutter/foundation.dart';

import '../../../core/database/app_database.dart';
import '../domain/active_geofence_selector.dart';
import '../domain/precise_places.dart';
import '../domain/presence.dart';
import 'native_geofence_service.dart';

/// What a reconcile pass did. Never throws; problems are reported here.
class GeofenceSyncResult {
  const GeofenceSyncResult({
    required this.totalPlaces,
    required this.monitoredPlaces,
    required this.trackerActive,
    required this.created,
    required this.removed,
    required this.errors,
    required this.missingLocationPermission,
    required this.missingBackgroundPermission,
  });

  const GeofenceSyncResult.empty()
      : totalPlaces = 0,
        monitoredPlaces = 0,
        trackerActive = false,
        created = 0,
        removed = 0,
        errors = const [],
        missingLocationPermission = false,
        missingBackgroundPermission = false;

  /// Enabled location reminders the user has.
  final int totalPlaces;

  /// How many of them the OS is monitoring right now.
  final int monitoredPlaces;
  final bool trackerActive;
  final int created;
  final int removed;
  final List<String> errors;
  final bool missingLocationPermission;
  final bool missingBackgroundPermission;

  bool get isOverflowing => monitoredPlaces < totalPlaces;
}

/// Reconciles the OS geofences with the local reminder index.
///
/// Runs in the foreground app (after any change, on resume) and in the
/// background geofence handler (when the tracker circle is left).
class GeofenceSyncService {
  GeofenceSyncService({
    required AppDatabase database,
    required NativeGeofenceService native,
    required this.platformLimit,
    required this.trackerSupported,
    this.preciseSmallPlaces = false,
  })  : _db = database,
        _native = native;

  final AppDatabase _db;
  final NativeGeofenceService _native;

  /// Max simultaneous geofences the OS allows (Android 100, iOS 20).
  final int platformLimit;

  /// Whether the tracker circle can be used on this platform. On iOS the
  /// plugin cannot re-register geofences from a background callback, so the
  /// set is only refreshed while the app is open.
  final bool trackerSupported;

  /// iOS: register small places with a bigger warning area; precise GPS
  /// then detects the real distance (see precise_places.dart).
  final bool preciseSmallPlaces;

  Future<GeofenceSyncResult> reconcile({
    double? userLatitude,
    double? userLongitude,
    bool forceReregister = false,
    LocationFix? presenceFix,
  }) async {
    final rows = await _db.enabledLocationReminders();
    if (presenceFix != null) {
      // A fresh, trusted position tells us which places the user is in now.
      final now = DateTime.now();
      for (final r in rows) {
        final presence = presenceFromFix(presenceFix,
            latitude: r.latitude,
            longitude: r.longitude,
            radiusMeters: r.radiusMeters);
        if (presence != null && presence != r.presence) {
          await _db.setPresence(r.reminderId, presence, now);
        }
      }
    }

    final candidates = rows
        .map((r) => GeofenceCandidate(
              id: r.reminderId,
              latitude: r.latitude,
              longitude: r.longitude,
              radiusMeters: r.radiusMeters,
            ))
        .toList();

    final selection = selectActiveGeofences(
      places: candidates,
      platformLimit: platformLimit,
      userLatitude: userLatitude,
      userLongitude: userLongitude,
      useTracker: trackerSupported,
    );

    final desired = <GeofenceSpec>[
      for (final p in selection.selected)
        GeofenceSpec(
          id: p.id,
          latitude: p.latitude,
          longitude: p.longitude,
          radiusMeters: preciseSmallPlaces && needsPreciseTracking(p.radiusMeters)
              ? preciseOuterRadius(p.radiusMeters)
              : p.radiusMeters,
          triggerOnExit: true,
        ),
      if (selection.tracker != null)
        GeofenceSpec(
          id: kTrackerGeofenceId,
          latitude: selection.tracker!.latitude,
          longitude: selection.tracker!.longitude,
          radiusMeters: selection.tracker!.radiusMeters,
          triggerOnEnter: false,
          triggerOnExit: true,
        ),
    ];

    final applied = await _native.apply(desired, forceReregister: forceReregister);

    final result = GeofenceSyncResult(
      totalPlaces: candidates.length,
      monitoredPlaces: applied.hasPermissionProblem ? 0 : selection.selected.length,
      trackerActive: selection.tracker != null && !applied.hasPermissionProblem,
      created: applied.created,
      removed: applied.removed,
      errors: applied.errors,
      missingLocationPermission: applied.missingLocationPermission,
      missingBackgroundPermission: applied.missingBackgroundPermission,
    );

    await _log(result, applied);
    return result;
  }

  Future<void> _log(GeofenceSyncResult r, GeofenceApplyResult applied) async {
    try {
      if (r.missingLocationPermission || r.missingBackgroundPermission) {
        await _db.logEvent(
          'geofence_permission',
          r.missingLocationPermission
              ? 'Cannot monitor places: location permission is missing.'
              : 'Cannot monitor places: "Allow all the time" location '
                  'permission is missing.',
        );
      } else if (r.errors.isNotEmpty) {
        await _db.logEvent('error', 'Geofence errors: ${r.errors.join('; ')}');
      } else if (applied.changedAnything) {
        await _db.logEvent(
          'geofence_sync',
          'Monitoring ${r.monitoredPlaces} of ${r.totalPlaces} places '
          '(+${r.created} / -${r.removed})'
          '${r.trackerActive ? ', tracker on' : ''}.',
        );
      }
    } catch (e) {
      debugPrint('GeofenceSyncService: failed to log: $e');
    }
  }
}
