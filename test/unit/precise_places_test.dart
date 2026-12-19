import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/database/app_database.dart';
import 'package:mapminder/features/geofence/domain/precise_places.dart';

void main() {
  test('small places get precise tracking and a bigger warning area', () {
    expect(needsPreciseTracking(402), isTrue); // 0.25 mi
    expect(needsPreciseTracking(1609), isFalse); // 1 mi
    expect(preciseOuterRadius(100), 1200);
    expect(preciseOuterRadius(402), 1202);
    expect(preciseOuterRadius(805), 1605);
  });

  test('fires are parsed and bad ones skipped', () {
    expect(
        PreciseFire.fromMap({'id': 'a', 'atMs': '1000', 'spoken': '1'})!.spoken,
        isTrue);
    expect(PreciseFire.fromMap({'id': 'a'}), isNull);
  });

  group('importPreciseFires', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.replaceLocationIndex([
        LocationReminderIndexCompanion.insert(
          reminderId: 'b_location',
          entryId: 'b',
          title: const Value("Brookshire's"),
          latitude: 33.0,
          longitude: -96.0,
          radiusMeters: 402,
          updatedAt: DateTime(2026, 12, 1),
        ),
      ]);
    });
    tearDown(() => db.close());

    test('sets cooldown, presence and logs at the fire time', () async {
      final at = DateTime(2026, 12, 12, 9, 22, 27);
      final n = await importPreciseFires(db, [
        PreciseFire(reminderId: 'b_location', at: at, spoken: true),
        PreciseFire(reminderId: 'gone_location', at: at, spoken: false),
      ]);
      expect(n, 1);
      final row = (await db.locationReminderById('b_location'))!;
      expect(row.lastTriggeredAt, at);
      expect(row.presence, 'inside');
      final logs = await db.allEvents();
      expect(logs.map((e) => e.kind), ['location_fired', 'location_spoken']);
      expect(logs.first.occurredAt, at);
      expect(logs.first.message, contains('precise GPS'));
    });

    test('an older fire does not move the cooldown back', () async {
      final newer = DateTime(2026, 12, 12, 10);
      await db.markLocationTriggered('b_location', newer);
      await importPreciseFires(db, [
        PreciseFire(
            reminderId: 'b_location', at: DateTime(2026, 12, 12, 9), spoken: false),
      ]);
      expect((await db.locationReminderById('b_location'))!.lastTriggeredAt,
          newer);
    });
  });
}
