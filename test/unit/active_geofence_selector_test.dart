import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/geo/geo_utils.dart';
import 'package:mapminder/features/geofence/domain/active_geofence_selector.dart';

/// A place [northMeters] north of (33.0, -96.0).
GeofenceCandidate place(String id, double northMeters, {double radius = 800}) {
  return GeofenceCandidate(
    id: id,
    latitude: 33.0 + northMeters / 111195.0,
    longitude: -96.0,
    radiusMeters: radius,
  );
}

void main() {
  group('distanceMeters', () {
    test('one degree of latitude is about 111 km', () {
      expect(distanceMeters(0, 0, 1, 0), closeTo(111195, 200));
    });
    test('same point is zero', () {
      expect(distanceMeters(33, -96, 33, -96), 0);
    });
  });

  group('selectActiveGeofences', () {
    test('everything is monitored when it fits, with no tracker', () {
      final places = [place('a', 1000), place('b', 50000)];
      final s = selectActiveGeofences(places: places, platformLimit: 20);
      expect(s.selected, hasLength(2));
      expect(s.tracker, isNull);
      expect(s.isOverflowing, isFalse);
    });

    test('exactly at the limit still fits', () {
      final places = [for (var i = 0; i < 20; i++) place('p$i', i * 1000.0)];
      final s = selectActiveGeofences(places: places, platformLimit: 20);
      expect(s.selected, hasLength(20));
      expect(s.tracker, isNull);
    });

    test('over the limit: nearest places win and one slot is for the tracker',
        () {
      // 30 places in a line going north, user at the origin.
      final places = [
        for (var i = 0; i < 30; i++) place('p${i.toString().padLeft(2, '0')}', 5000.0 * (i + 1)),
      ];
      final s = selectActiveGeofences(
        places: places,
        platformLimit: 20,
        userLatitude: 33.0,
        userLongitude: -96.0,
      );
      expect(s.selected, hasLength(19));
      expect(s.tracker, isNotNull);
      expect(s.total, 30);
      expect(s.isOverflowing, isTrue);
      // The 19 nearest are p00..p18.
      expect(s.selected.map((p) => p.id).toSet(),
          {for (var i = 0; i < 19; i++) 'p${i.toString().padLeft(2, '0')}'});
    });

    test('a place the user is inside of always counts as nearest', () {
      final places = [
        for (var i = 0; i < 30; i++) place('far$i', 100000.0 + i * 1000),
        place('here', 100, radius: 500),
      ];
      final s = selectActiveGeofences(
        places: places,
        platformLimit: 20,
        userLatitude: 33.0,
        userLongitude: -96.0,
      );
      expect(s.selected.any((p) => p.id == 'here'), isTrue);
    });

    test('tracker radius keeps the user from reaching an unmonitored place',
        () {
      final places = [
        for (var i = 0; i < 25; i++) place('p$i', 4000.0 * (i + 1)),
      ];
      final s = selectActiveGeofences(
        places: places,
        platformLimit: 20,
        userLatitude: 33.0,
        userLongitude: -96.0,
      );
      final tracker = s.tracker!;
      final unselected =
          places.where((p) => !s.selected.any((q) => q.id == p.id));
      for (final p in unselected) {
        final edge = distanceMeters(
                tracker.latitude, tracker.longitude, p.latitude, p.longitude) -
            p.radiusMeters;
        // Even at the very edge of the tracker circle the user is still
        // outside every unmonitored place.
        expect(edge - tracker.radiusMeters, greaterThanOrEqualTo(0));
      }
    });

    test('tracker radius is clamped to a sensible range', () {
      // Very dense: unmonitored places are right next to the user.
      final dense = [
        for (var i = 0; i < 30; i++) place('d$i', 10.0 * i, radius: 5),
      ];
      final s = selectActiveGeofences(
        places: dense,
        platformLimit: 20,
        userLatitude: 33.0,
        userLongitude: -96.0,
      );
      expect(s.tracker!.radiusMeters, greaterThanOrEqualTo(1000));
    });

    test('unknown user position: stable arbitrary choice, no tracker', () {
      final places = [for (var i = 0; i < 25; i++) place('p${i.toString().padLeft(2, '0')}', i * 1000.0)];
      final a = selectActiveGeofences(places: places, platformLimit: 20);
      final b = selectActiveGeofences(places: places.reversed.toList(), platformLimit: 20);
      expect(a.selected, hasLength(20));
      expect(a.tracker, isNull);
      expect(a.selected.map((p) => p.id).toList(),
          b.selected.map((p) => p.id).toList());
    });

    test('platforms without tracker use every slot', () {
      final places = [for (var i = 0; i < 25; i++) place('p$i', 3000.0 * (i + 1))];
      final s = selectActiveGeofences(
        places: places,
        platformLimit: 20,
        userLatitude: 33.0,
        userLongitude: -96.0,
        useTracker: false,
      );
      expect(s.selected, hasLength(20));
      expect(s.tracker, isNull);
    });
  });
}
