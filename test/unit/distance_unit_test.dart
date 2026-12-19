import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/units/distance_unit.dart';
import 'package:mapminder/features/settings/domain/app_settings.dart';

void main() {
  group('DistanceUnit conversions', () {
    test('default radius is half a mile in meters', () {
      expect(kDefaultRadiusMeters, closeTo(804.672, 0.001));
    });

    test('round trips through every unit', () {
      for (final unit in DistanceUnit.values) {
        expect(unit.toMeters(unit.fromMeters(1234.5)), closeTo(1234.5, 1e-9));
      }
    });

    test('known values', () {
      expect(DistanceUnit.miles.fromMeters(1609.344), closeTo(1, 1e-9));
      expect(DistanceUnit.kilometers.toMeters(2), 2000);
      expect(DistanceUnit.feet.fromMeters(0.3048), closeTo(1, 1e-9));
    });
  });

  group('DistanceUnit.format for the radius presets', () {
    test('miles', () {
      expect(DistanceUnit.miles.format(100), '328 ft');
      expect(DistanceUnit.miles.format(500), '0.31 mi');
      expect(DistanceUnit.miles.format(kRadiusPresetsMeters[2]), '0.5 mi');
      expect(DistanceUnit.miles.format(kRadiusPresetsMeters[3]), '1 mi');
      expect(DistanceUnit.miles.format(kRadiusPresetsMeters[4]), '5 mi');
    });

    test('kilometers', () {
      expect(DistanceUnit.kilometers.format(100), '100 m');
      expect(DistanceUnit.kilometers.format(kRadiusPresetsMeters[2]), '805 m');
      expect(DistanceUnit.kilometers.format(kRadiusPresetsMeters[3]), '1.61 km');
      expect(DistanceUnit.kilometers.format(kRadiusPresetsMeters[4]), '8.05 km');
    });

    test('feet', () {
      expect(DistanceUnit.feet.format(100), '328 ft');
      expect(DistanceUnit.feet.format(kRadiusPresetsMeters[2]), '2,640 ft');
      expect(DistanceUnit.feet.format(kRadiusPresetsMeters[4]), '26,400 ft');
    });

    test('meters', () {
      expect(DistanceUnit.meters.format(100), '100 m');
      expect(DistanceUnit.meters.format(kRadiusPresetsMeters[3]), '1,609 m');
    });
  });

  test('cooldown descriptions', () {
    expect(AppSettings.describeCooldown(30), '30 minutes');
    expect(AppSettings.describeCooldown(60), '1 hour');
    expect(AppSettings.describeCooldown(360), '6 hours');
    expect(AppSettings.describeCooldown(1440), '1 day');
    expect(const AppSettings().cooldown, const Duration(minutes: 30));
  });
}
