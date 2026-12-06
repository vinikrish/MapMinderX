import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/database/app_database.dart';
import 'package:mapminder/features/geofence/domain/geofence_event_handler.dart';
import 'package:mapminder/features/geofence/domain/presence.dart';

// Home at 33.0, -96.0 with a 0.5 mile radius.
const _lat = 33.0;
const _lng = -96.0;
const _radius = 804.672;

LocationFix _atHome({double speed = 0, double accuracy = 20}) => LocationFix(
    latitude: _lat,
    longitude: _lng,
    accuracyMeters: accuracy,
    speedMetersPerSecond: speed);

// ~2.2 km north: clearly outside.
LocationFix _away() => const LocationFix(
    latitude: 33.02, longitude: _lng, accuracyMeters: 15);

void main() {
  late AppDatabase db;
  late List<String> shown;
  LocationFix? fix;
  late GeofenceEventHandler handler;
  var now = DateTime(2026, 12, 4, 19, 0);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    shown = [];
    fix = null;
    now = DateTime(2026, 12, 4, 19, 0);
    handler = GeofenceEventHandler(
      database: db,
      clock: () => now,
      currentFix: () async => fix,
      showNotification: ({
        required String reminderId,
        required String entryId,
        required String title,
        required String body,
      }) async =>
          shown.add(title),
    );
    await db.replaceLocationIndex([
      LocationReminderIndexCompanion.insert(
        reminderId: 'home_location',
        entryId: 'home',
        title: const Value('1814 Walnut Way'),
        latitude: _lat,
        longitude: _lng,
        radiusMeters: _radius,
        cooldownSeconds: const Value(600),
        updatedAt: now,
      ),
    ]);
  });
  tearDown(() => db.close());

  Future<String?> presence() async =>
      (await db.locationReminderById('home_location'))!.presence;

  test('night at home: GPS jump out and back does not notify', () async {
    // Arrived home at 7 PM.
    expect(await handler.handleEnter('home_location'), GeofenceOutcome.fired);
    shown.clear();
    // 10:26 PM the phone wrongly reports "left"; a fresh fix shows home.
    now = DateTime(2026, 12, 4, 22, 26);
    fix = _atHome();
    expect(await handler.handleExit('home_location'), isFalse);
    expect(await presence(), kPresenceInside);
    // 10:27 PM it reports "entered" again.
    now = DateTime(2026, 12, 4, 22, 27);
    expect(await handler.handleEnter('home_location'),
        GeofenceOutcome.ignoredNeverLeft);
    expect(shown, isEmpty);
  });

  test('entered without any exit while still at home is ignored', () async {
    await db.setPresence('home_location', kPresenceInside, now);
    fix = null; // even when no position is available
    expect(await handler.handleEnter('home_location'),
        GeofenceOutcome.ignoredNeverLeft);
    expect(shown, isEmpty);
  });

  test('real trip: leave, come back, notifies', () async {
    await db.setPresence('home_location', kPresenceInside, now);
    fix = _away();
    expect(await handler.handleExit('home_location'), isTrue);
    expect(await presence(), kPresenceOutside);
    now = now.add(const Duration(hours: 1));
    fix = null; // not needed: we saw the user leave
    expect(await handler.handleEnter('home_location'), GeofenceOutcome.fired);
    expect(shown, ['1814 Walnut Way']);
    expect(await presence(), kPresenceInside);
  });

  test('exit is accepted when no position is available', () async {
    await db.setPresence('home_location', kPresenceInside, now);
    fix = null;
    expect(await handler.handleExit('home_location'), isTrue);
    expect(await presence(), kPresenceOutside);
  });

  test('driving in after a missed exit still notifies', () async {
    await db.setPresence('home_location', kPresenceInside, now);
    fix = _atHome(speed: 12); // ~27 mph
    expect(await handler.handleEnter('home_location'), GeofenceOutcome.fired);
  });

  test('unknown presence + fix near the edge notifies (real arrival)', () async {
    // 700 m from the center of an 805 m circle.
    fix = const LocationFix(
        latitude: _lat + 0.0063, longitude: _lng, accuracyMeters: 20);
    expect(await handler.handleEnter('home_location'), GeofenceOutcome.fired);
  });

  test('unknown presence + clearly at home and still is ignored', () async {
    fix = _atHome();
    expect(await handler.handleEnter('home_location'),
        GeofenceOutcome.ignoredNeverLeft);
  });

  test('vague fix does not count as "clearly inside"', () async {
    fix = _atHome(accuracy: 500);
    expect(await handler.handleEnter('home_location'), GeofenceOutcome.fired);
  });

  group('presenceFromFix', () {
    test('inside / outside / too vague', () {
      expect(
          presenceFromFix(_atHome(),
              latitude: _lat, longitude: _lng, radiusMeters: _radius),
          kPresenceInside);
      expect(
          presenceFromFix(_away(),
              latitude: _lat, longitude: _lng, radiusMeters: _radius),
          kPresenceOutside);
      expect(
          presenceFromFix(_atHome(accuracy: 300),
              latitude: _lat, longitude: _lng, radiusMeters: _radius),
          isNull);
    });
  });
}
