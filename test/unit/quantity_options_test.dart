import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/notifications/alert_style.dart';
import 'package:mapminder/core/units/distance_unit.dart';
import 'package:mapminder/core/units/quantity_options.dart';
import 'package:mapminder/features/settings/domain/app_settings.dart';

void main() {
  group('distance units offered', () {
    test('pairs follow the preferred unit', () {
      expect(distanceUnitsFor(DistanceUnit.miles),
          [DistanceUnit.miles, DistanceUnit.feet]);
      expect(distanceUnitsFor(DistanceUnit.kilometers),
          [DistanceUnit.kilometers, DistanceUnit.meters]);
      expect(distanceUnitsFor(DistanceUnit.feet),
          [DistanceUnit.feet, DistanceUnit.miles]);
      expect(distanceUnitsFor(DistanceUnit.meters),
          [DistanceUnit.meters, DistanceUnit.kilometers]);
    });

    test('every listed number stays inside the supported range', () {
      for (final unit in DistanceUnit.values) {
        final values = distanceValuesFor(unit);
        expect(values, isNotEmpty);
        for (final v in values) {
          final meters = unit.toMeters(v);
          expect(meters, greaterThanOrEqualTo(kMinRadiusMeters - 0.5),
              reason: '$v ${unit.symbol}');
          expect(meters, lessThanOrEqualTo(kMaxRadiusMeters + 0.5),
              reason: '$v ${unit.symbol}');
        }
        // strictly ascending, no duplicates
        for (var i = 1; i < values.length; i++) {
          expect(values[i], greaterThan(values[i - 1]));
        }
      }
    });
  });

  group('choiceFromMeters', () {
    test('the 0.5 mile default is shown as 0.5 mi', () {
      final c = choiceFromMeters(kDefaultRadiusMeters, DistanceUnit.miles);
      expect(c, const DistanceChoice(0.5, DistanceUnit.miles));
    });

    test('the same distance in kilometers mode', () {
      final c = choiceFromMeters(kMetersPerMile, DistanceUnit.kilometers);
      expect(c.unit, DistanceUnit.kilometers);
      // 1 mile is 1.61 km, which is not a listed number, so it is kept as is.
      expect(c.value, closeTo(1.61, 0.01));
    });

    test('500 m in meters mode is exact', () {
      expect(choiceFromMeters(500, DistanceUnit.meters),
          const DistanceChoice(500, DistanceUnit.meters));
    });

    test('a short distance falls back to the small unit', () {
      final c = choiceFromMeters(152.4, DistanceUnit.miles); // 500 ft
      expect(c, const DistanceChoice(500, DistanceUnit.feet));
    });

    test('an old value not on the lists is kept, not rounded away', () {
      // 500 m viewed in miles is about 0.31 mi.
      final c = choiceFromMeters(500, DistanceUnit.miles);
      expect(c.unit, DistanceUnit.miles);
      expect(c.meters, closeTo(500, 5));
      expect(distanceValuesIncluding(c.unit, c.value), contains(c.value));
    });

    test('100 m (the old smallest preset) is still representable', () {
      final c = choiceFromMeters(100, DistanceUnit.miles);
      expect(c.meters, closeTo(100, 1));
    });
  });

  group('convertChoice', () {
    test('0.5 mi -> feet lands on the nearest listed number', () {
      final c = convertChoice(
          const DistanceChoice(0.5, DistanceUnit.miles), DistanceUnit.feet);
      expect(c.unit, DistanceUnit.feet);
      expect(c.value, 2500); // 2,640 ft is nearest to 2,500
    });

    test('the converted value is always inside the allowed range', () {
      for (final from in DistanceUnit.values) {
        for (final v in distanceValuesFor(from)) {
          for (final to in distanceUnitsFor(from)) {
            final c = convertChoice(DistanceChoice(v, from), to);
            expect(c.meters, greaterThanOrEqualTo(kMinRadiusMeters - 0.5));
            expect(c.meters, lessThanOrEqualTo(kMaxRadiusMeters + 0.5));
          }
        }
      }
    });
  });

  test('formatQuantity', () {
    expect(formatQuantity(0.5), '0.5');
    expect(formatQuantity(1), '1');
    expect(formatQuantity(1.25), '1.25');
    expect(formatQuantity(1500), '1,500');
    expect(formatQuantity(0.1), '0.1');
  });

  test('clampRadiusMeters', () {
    expect(clampRadiusMeters(10), kMinRadiusMeters);
    expect(clampRadiusMeters(1e9), kMaxRadiusMeters);
    expect(clampRadiusMeters(800), 800);
  });

  group('time spans (cooldown)', () {
    test('saved minutes show in the largest even unit', () {
      expect(spanFromMinutes(360), const SpanChoice(6, SpanUnit.hours));
      expect(spanFromMinutes(1440), const SpanChoice(1, SpanUnit.days));
      expect(spanFromMinutes(2880), const SpanChoice(2, SpanUnit.days));
      expect(spanFromMinutes(30), const SpanChoice(30, SpanUnit.minutes));
      expect(spanFromMinutes(60), const SpanChoice(1, SpanUnit.hours));
    });

    test('all previous presets round-trip exactly', () {
      for (final m in kCooldownPresetsMinutes) {
        expect(spanFromMinutes(m).totalMinutes, m);
      }
    });

    test('every choice the dropdowns can produce round-trips', () {
      for (final unit in SpanUnit.values) {
        for (final v in unit.options) {
          final minutes = SpanChoice(v, unit).totalMinutes;
          expect(clampCooldownMinutes(minutes), minutes);
          // Showing it again may use a bigger unit, but never changes the span.
          expect(spanFromMinutes(minutes).totalMinutes, minutes);
        }
      }
    });

    test('changing unit keeps the number when allowed, else clamps', () {
      expect(convertSpanUnit(const SpanChoice(6, SpanUnit.hours), SpanUnit.days),
          const SpanChoice(6, SpanUnit.days));
      expect(
          convertSpanUnit(const SpanChoice(45, SpanUnit.minutes), SpanUnit.days),
          const SpanChoice(30, SpanUnit.days));
    });

    test('limits', () {
      expect(clampCooldownMinutes(0), 1);
      expect(clampCooldownMinutes(10 * 1000000), kMaxCooldownMinutes);
    });

    test('unit labels follow the number', () {
      expect(SpanUnit.hours.label(1), 'hour');
      expect(SpanUnit.hours.label(2), 'hours');
    });
  });

  group('alert styles', () {
    test('each kind and style has its own channel', () {
      final ids = {
        for (final kind in AlertKind.values)
          for (final style in AlertStyle.values) alertChannelId(kind, style),
      };
      expect(ids, hasLength(4));
      expect(ids.intersection(kRemovedAlertChannelIds.toSet()), isEmpty);
    });

    test('the standard channel ids are the ones the app always used', () {
      expect(alertChannelId(AlertKind.location, AlertStyle.standard),
          'mapminder_location_reminders');
      expect(alertChannelId(AlertKind.time, AlertStyle.standard),
          'mapminder_time_reminders');
    });

    test('unknown or missing saved style falls back to attention', () {
      expect(AlertStyle.fromName(null), AlertStyle.attention);
      expect(AlertStyle.fromName('nonsense'), AlertStyle.attention);
      // The removed alarm style falls back to attention.
      expect(AlertStyle.fromName('alarm'), AlertStyle.attention);
      expect(const AppSettings().alertStyle, AlertStyle.attention);
    });
  });
}
