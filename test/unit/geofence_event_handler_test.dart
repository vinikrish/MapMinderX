import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/database/app_database.dart';
import 'package:mapminder/features/geofence/domain/geofence_event_handler.dart';

void main() {
  late AppDatabase db;
  late List<String> shown;
  late DateTime clockNow;
  late GeofenceEventHandler handler;
  var failNotification = false;

  LocationReminderIndexCompanion row({
    String id = 'e1_location',
    int cooldownSeconds = 6 * 3600,
  }) {
    return LocationReminderIndexCompanion.insert(
      reminderId: id,
      entryId: 'e1',
      title: const Value('Walmart'),
      body: const Value("You're near this saved place."),
      latitude: 33.0,
      longitude: -96.0,
      radiusMeters: 804.672,
      cooldownSeconds: Value(cooldownSeconds),
      updatedAt: DateTime(2026, 11, 28),
    );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    shown = [];
    failNotification = false;
    clockNow = DateTime(2026, 11, 29, 10, 0);
    handler = GeofenceEventHandler(
      database: db,
      clock: () => clockNow,
      showNotification: ({
        required String reminderId,
        required String entryId,
        required String title,
        required String body,
      }) async {
        if (failNotification) throw Exception('blocked');
        shown.add('$title|$entryId');
      },
    );
    await db.replaceLocationIndex([row()]);
  });

  tearDown(() => db.close());

  test('first entry shows the notification with the place title', () async {
    expect(await handler.handleEnter('e1_location'), GeofenceOutcome.fired);
    expect(shown, ['Walmart|e1']);
  });

  test('re-entering inside the cooldown is suppressed', () async {
    await handler.handleEnter('e1_location');
    await handler.handleExit('e1_location'); // the user really left
    clockNow = clockNow.add(const Duration(hours: 5, minutes: 59));
    expect(await handler.handleEnter('e1_location'),
        GeofenceOutcome.suppressedCooldown);
    expect(shown, hasLength(1));
  });

  test('re-entering after the cooldown notifies again', () async {
    await handler.handleEnter('e1_location');
    await handler.handleExit('e1_location'); // the user really left
    clockNow = clockNow.add(const Duration(hours: 6, minutes: 1));
    expect(await handler.handleEnter('e1_location'), GeofenceOutcome.fired);
    expect(shown, hasLength(2));
  });

  test('cooldown follows the per-reminder setting', () async {
    await db.replaceLocationIndex([row(cooldownSeconds: 1800)]);
    await handler.handleEnter('e1_location');
    await handler.handleExit('e1_location'); // the user really left
    clockNow = clockNow.add(const Duration(minutes: 31));
    expect(await handler.handleEnter('e1_location'), GeofenceOutcome.fired);
  });

  test('syncing the index does NOT reset a running cooldown', () async {
    await handler.handleEnter('e1_location');
    await handler.handleExit('e1_location'); // the user really left
    // The app re-syncs reminders (for example after the user edits settings).
    await db.replaceLocationIndex([row()]);
    clockNow = clockNow.add(const Duration(hours: 1));
    expect(await handler.handleEnter('e1_location'),
        GeofenceOutcome.suppressedCooldown);
  });

  test('unknown or removed reminders are ignored', () async {
    expect(await handler.handleEnter('nope'), GeofenceOutcome.unknownReminder);
    await db.replaceLocationIndex([]);
    expect(await handler.handleEnter('e1_location'),
        GeofenceOutcome.unknownReminder);
    expect(shown, isEmpty);
  });

  test('a failed notification does not start the cooldown', () async {
    failNotification = true;
    expect(await handler.handleEnter('e1_location'),
        GeofenceOutcome.notificationFailed);
    failNotification = false;
    clockNow = clockNow.add(const Duration(minutes: 1));
    expect(await handler.handleEnter('e1_location'), GeofenceOutcome.fired);
  });

  test('every outcome is written to the event log', () async {
    await handler.handleEnter('e1_location');
    await handler.handleExit('e1_location'); // the user really left
    await handler.handleEnter('e1_location');
    final kinds = (await db.select(db.reminderEventLogs).get())
        .map((e) => e.kind)
        .toList();
    expect(kinds, containsAll(['location_fired', 'location_suppressed']));
  });

  test('index sync keeps the presence state', () async {
    await handler.handleEnter('e1_location');
    await db.replaceLocationIndex([row()]);
    expect((await db.locationReminderById('e1_location'))!.presence, 'inside');
  });

  test('index sync removes rows that are no longer wanted', () async {
    await db.replaceLocationIndex([row(id: 'other_location')]);
    final ids = (await db.enabledLocationReminders())
        .map((r) => r.reminderId)
        .toList();
    expect(ids, ['other_location']);
  });
}
