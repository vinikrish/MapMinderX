import 'package:native_geofence/native_geofence.dart';

import '../background/geofence_callback.dart';

/// A geofence we want the OS to monitor.
class GeofenceSpec {
  const GeofenceSpec({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    this.triggerOnEnter = true,
    this.triggerOnExit = false,
  });

  final String id;
  final double latitude;
  final double longitude;
  final double radiusMeters;

  /// Report ENTER (reminders).
  final bool triggerOnEnter;

  /// Report EXIT (reminders, to know the user really left; tracker circle).
  final bool triggerOnExit;

  Set<GeofenceEvent> get triggers => {
        if (triggerOnEnter) GeofenceEvent.enter,
        if (triggerOnExit) GeofenceEvent.exit,
      };
}

/// Outcome of reconciling desired geofences with what the OS has.
class GeofenceApplyResult {
  GeofenceApplyResult();

  int created = 0;
  int removed = 0;
  int unchanged = 0;

  /// Geofences removed and created again only because of [forceReregister]
  /// (same definition). Not a real change.
  int refreshed = 0;
  final List<String> errors = [];
  bool missingLocationPermission = false;
  bool missingBackgroundPermission = false;

  bool get changedAnything => created > 0 || removed > 0;
  bool get hasPermissionProblem =>
      missingLocationPermission || missingBackgroundPermission;
}

/// Thin wrapper over `native_geofence`.
class NativeGeofenceService {
  NativeGeofenceManager get _manager => NativeGeofenceManager.instance;

  /// Call once at app start, before any other method.
  Future<void> initialize() => _manager.initialize();

  Future<List<ActiveGeofence>> registered() => _manager.getRegisteredGeofences();

  Future<void> removeAll() => _manager.removeAllGeofences();

  /// Makes the OS monitor exactly [desired]: removes extras, replaces changed
  /// ones, creates missing ones. Safe to call repeatedly.
  ///
  /// With [forceReregister], every geofence is removed and created again.
  /// The plugin's list comes from its own cache, not from Google Play
  /// services, so after an app update or a Play services reset the cache can
  /// claim geofences exist that the OS no longer monitors.
  Future<GeofenceApplyResult> apply(
    List<GeofenceSpec> desired, {
    bool forceReregister = false,
  }) async {
    final result = GeofenceApplyResult();

    List<ActiveGeofence> current;
    try {
      current = await registered();
    } on NativeGeofenceException catch (e) {
      result.errors.add('list: ${e.code.name} ${e.message ?? ''}');
      return result;
    }

    final desiredById = {for (final d in desired) d.id: d};
    final currentById = {for (final c in current) c.id: c};

    if (forceReregister) {
      // Re-create everything, but count only real differences as changes.
      for (final c in current) {
        if (!desiredById.containsKey(c.id)) result.removed++;
      }
      if (current.isNotEmpty) await removeAll();
      for (final d in desired) {
        final existing = currentById[d.id];
        final same = existing != null && _sameDefinition(existing, d);
        final before = result.created;
        await _create(d, result);
        if (same && result.created > before) {
          result.created--;
          result.refreshed++;
        }
        if (result.hasPermissionProblem) break;
      }
      return result;
    }

    // 1. Remove geofences that are no longer wanted.
    for (final c in current) {
      if (!desiredById.containsKey(c.id)) {
        await _remove(c.id, result);
      }
    }

    // 2. Create new ones; replace ones whose definition changed.
    for (final d in desired) {
      final existing = currentById[d.id];
      if (existing != null && _sameDefinition(existing, d)) {
        result.unchanged++;
        continue;
      }
      if (existing != null) {
        await _remove(d.id, result);
      }
      await _create(d, result);
      if (result.hasPermissionProblem) break; // no point trying the rest
    }
    return result;
  }

  bool _sameDefinition(ActiveGeofence active, GeofenceSpec spec) {
    const positionTolerance = 0.00001; // ~1 m
    const radiusTolerance = 1.0; // meters
    return (active.location.latitude - spec.latitude).abs() < positionTolerance &&
        (active.location.longitude - spec.longitude).abs() < positionTolerance &&
        (active.radiusMeters - spec.radiusMeters).abs() < radiusTolerance &&
        active.triggers.length == spec.triggers.length &&
        active.triggers.containsAll(spec.triggers);
  }

  Future<void> _remove(String id, GeofenceApplyResult result) async {
    try {
      await _manager.removeGeofenceById(id);
      result.removed++;
    } on NativeGeofenceException catch (e) {
      if (e.code == NativeGeofenceErrorCode.geofenceNotFound) return;
      result.errors.add('remove $id: ${e.code.name} ${e.message ?? ''}');
    }
  }

  Future<void> _create(GeofenceSpec spec, GeofenceApplyResult result) async {
    final geofence = Geofence(
      id: spec.id,
      location: Location(latitude: spec.latitude, longitude: spec.longitude),
      radiusMeters: spec.radiusMeters,
      triggers: spec.triggers,
      // iOS: do not fire when the geofence is created while already inside.
      iosSettings: const IosGeofenceSettings(initialTrigger: false),
      androidSettings: const AndroidGeofenceSettings(
        // Android: same, no immediate event for the current position.
        initialTriggers: {},
        // Ask Google Play services to report within ~30 s (default can be
        // minutes). Still battery-friendly: the OS batches location work.
        notificationResponsiveness: Duration(seconds: 30),
      ),
    );

    try {
      await _manager.createGeofence(geofence, mapMinderGeofenceCallback);
      result.created++;
    } on NativeGeofenceException catch (e) {
      switch (e.code) {
        case NativeGeofenceErrorCode.missingLocationPermission:
          result.missingLocationPermission = true;
        case NativeGeofenceErrorCode.missingBackgroundLocationPermission:
          result.missingBackgroundPermission = true;
        default:
          result.errors
              .add('create ${spec.id}: ${e.code.name} ${e.message ?? ''}');
      }
    }
  }
}
