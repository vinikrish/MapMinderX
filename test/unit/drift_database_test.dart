import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  group('Drift Database Unit Tests', () {
    test('LocationReminderIndex insert and query', () async {
      final now = DateTime.now();
      await database.into(database.locationReminderIndex).insert(
            LocationReminderIndexCompanion.insert(
              reminderId: 'rem_1',
              entryId: 'entry_100',
              latitude: 37.7749,
              longitude: -122.4194,
              radiusMeters: 150.0,
              updatedAt: now,
            ),
          );

      final reminders = await database.select(database.locationReminderIndex).get();
      expect(reminders.length, equals(1));
      expect(reminders.first.reminderId, equals('rem_1'));
      expect(reminders.first.entryId, equals('entry_100'));
      expect(reminders.first.enabled, isTrue);
    });

    test('ActiveGeofences insert and query', () async {
      final now = DateTime.now();
      await database.into(database.activeGeofences).insert(
            ActiveGeofencesCompanion.insert(
              geofenceId: 'rem_1',
              entryId: 'entry_100',
              latitude: 37.7749,
              longitude: -122.4194,
              radiusMeters: 150.0,
              registeredAt: now,
            ),
          );

      final geofences = await database.select(database.activeGeofences).get();
      expect(geofences.length, equals(1));
      expect(geofences.first.geofenceId, equals('rem_1'));
    });

    test('PendingEntrySync insert and query', () async {
      final now = DateTime.now();
      await database.into(database.pendingEntrySync).insert(
            PendingEntrySyncCompanion.insert(
              entryId: 'entry_100',
              mutationType: 'CREATE',
              payloadJson: '{"title": "Test Entry"}',
              createdAt: now,
            ),
          );

      final pending = await database.select(database.pendingEntrySync).get();
      expect(pending.length, equals(1));
      expect(pending.first.entryId, equals('entry_100'));
      expect(pending.first.mutationType, equals('CREATE'));
    });
  });
}
