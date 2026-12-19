import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/database/app_database.dart';
import 'package:mapminder/features/geofence/data/geofence_sync_service.dart';
import 'package:mapminder/features/geofence/data/native_geofence_service.dart';

/// Records what would be registered with the OS.
class _FakeNative extends NativeGeofenceService {
  List<GeofenceSpec> applied = [];
  @override
  Future<GeofenceApplyResult> apply(List<GeofenceSpec> desired,
      {bool forceReregister = false}) async {
    applied = desired;
    return GeofenceApplyResult();
  }
}

void main() {
  late AppDatabase db;
  late _FakeNative native;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    native = _FakeNative();
    await db.replaceLocationIndex([
      for (final (id, r) in [('small', 402.0), ('big', 1609.0)])
        LocationReminderIndexCompanion.insert(
          reminderId: id,
          entryId: id,
          title: Value(id),
          latitude: 33.0,
          longitude: -96.0,
          radiusMeters: r,
          updatedAt: DateTime(2026, 12, 1),
        ),
    ]);
  });
  tearDown(() => db.close());

  Map<String, double> radii() =>
      {for (final g in native.applied) g.id: g.radiusMeters};

  test('Android (no precise tracking): real radius for every place', () async {
    await GeofenceSyncService(
      database: db,
      native: native,
      platformLimit: 100,
      trackerSupported: false,
    ).reconcile();
    expect(radii(), {'small': 402.0, 'big': 1609.0});
  });

  test('iOS: small places get the bigger warning area, big ones unchanged',
      () async {
    await GeofenceSyncService(
      database: db,
      native: native,
      platformLimit: 20,
      trackerSupported: false,
      preciseSmallPlaces: true,
    ).reconcile();
    expect(radii(), {'small': 1202.0, 'big': 1609.0});
  });
}
