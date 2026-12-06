import 'distance_unit.dart';

/// Smallest and largest reminder distance the app accepts, in meters.
/// 100 m is the smallest radius the phone's geofencing reports reliably.
const double kMinRadiusMeters = 100;
const double kMaxRadiusMeters = 25 * kMetersPerMile;

// ── distance ─────────────────────────────────────────────────────────────────

/// A distance as the user picks it: a number and a unit.
class DistanceChoice {
  const DistanceChoice(this.value, this.unit);

  final double value;
  final DistanceUnit unit;

  double get meters => unit.toMeters(value);

  @override
  bool operator ==(Object other) =>
      other is DistanceChoice && other.value == value && other.unit == unit;

  @override
  int get hashCode => Object.hash(value, unit);

  @override
  String toString() => 'DistanceChoice($value ${unit.symbol})';
}

/// The two units offered for a given preferred unit:
/// miles + feet, kilometers + meters (and the reverse for feet / meters).
List<DistanceUnit> distanceUnitsFor(DistanceUnit primary) {
  switch (primary) {
    case DistanceUnit.miles:
      return [DistanceUnit.miles, DistanceUnit.feet];
    case DistanceUnit.kilometers:
      return [DistanceUnit.kilometers, DistanceUnit.meters];
    case DistanceUnit.feet:
      return [DistanceUnit.feet, DistanceUnit.miles];
    case DistanceUnit.meters:
      return [DistanceUnit.meters, DistanceUnit.kilometers];
  }
}

/// Numbers offered in the dropdown for [unit]. Every value is between
/// [kMinRadiusMeters] and [kMaxRadiusMeters].
List<double> distanceValuesFor(DistanceUnit unit) {
  switch (unit) {
    case DistanceUnit.miles:
      return const [
        0.1, 0.25, 0.5, 0.75, //
        1, 1.25, 1.5, 1.75, 2, 2.5,
        3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
        16, 17, 18, 19, 20, 21, 22, 23, 24, 25,
      ];
    case DistanceUnit.kilometers:
      return const [
        0.1, 0.2, 0.25, 0.3, 0.4, 0.5, 0.75, //
        1, 1.25, 1.5, 1.75, 2, 2.5,
        3, 4, 5, 6, 7, 8, 9, 10, 12, 14, 16, 18, 20,
        22, 24, 26, 28, 30, 32, 34, 36, 38, 40,
      ];
    case DistanceUnit.feet:
      return const [
        350, 400, 450, 500, 600, 700, 800, 900, 1000, //
        1250, 1500, 1750, 2000, 2500, 3000, 3500, 4000, 4500, 5000,
      ];
    case DistanceUnit.meters:
      return const [
        100, 150, 200, 250, 300, 350, 400, 450, 500, //
        600, 700, 800, 900, 1000, 1250, 1500, 1750, 2000,
        2500, 3000, 3500, 4000, 4500, 5000,
      ];
  }
}

/// Keeps [meters] inside the supported range.
double clampRadiusMeters(double meters) {
  if (meters < kMinRadiusMeters) return kMinRadiusMeters;
  if (meters > kMaxRadiusMeters) return kMaxRadiusMeters;
  return meters;
}

/// Shows an existing distance in the dropdowns.
///
/// Prefers an exact match in the preferred unit, then in the second unit.
/// If the saved distance is not on either list (for example an older 500 m
/// reminder viewed in miles), the nearest sensible number in the preferred
/// unit is returned as an EXTRA value so nothing is silently changed.
DistanceChoice choiceFromMeters(double meters, DistanceUnit primary) {
  final units = distanceUnitsFor(primary);
  for (final unit in units) {
    for (final value in distanceValuesFor(unit)) {
      final candidate = unit.toMeters(value);
      if ((candidate - meters).abs() / meters < 0.005) {
        return DistanceChoice(value, unit);
      }
    }
  }
  // Not on a list: express it in the preferred unit (or its small unit if it
  // would round to nothing).
  final small = units.last;
  final useSmall = units.first.fromMeters(meters) < 0.1;
  final unit = useSmall ? small : units.first;
  final raw = unit.fromMeters(meters);
  final decimals = raw >= 100 ? 0 : (raw >= 10 ? 1 : 2);
  final rounded = double.parse(raw.toStringAsFixed(decimals));
  return DistanceChoice(rounded, unit);
}

/// The number list for [unit], with [current] added if it is not on it.
List<double> distanceValuesIncluding(DistanceUnit unit, double current) {
  final values = [...distanceValuesFor(unit)];
  if (!values.any((v) => (v - current).abs() < 1e-9)) {
    values.add(current);
    values.sort();
  }
  return values;
}

/// Converts a choice to another unit, landing on the nearest listed number
/// that is inside the supported range.
DistanceChoice convertChoice(DistanceChoice from, DistanceUnit to) {
  final meters = clampRadiusMeters(from.meters);
  final target = to.fromMeters(meters);
  double best = distanceValuesFor(to).first;
  var bestDiff = double.infinity;
  for (final v in distanceValuesFor(to)) {
    final diff = (v - target).abs();
    if (diff < bestDiff) {
      best = v;
      bestDiff = diff;
    }
  }
  return DistanceChoice(best, to);
}

/// Text for a number in a dropdown: 0.5, 1, 1,500.
String formatQuantity(double value) {
  if (value == value.roundToDouble()) {
    final whole = value.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
      buffer.write(whole[i]);
    }
    return buffer.toString();
  }
  var text = value.toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  return text.replaceFirst(RegExp(r'\.$'), '');
}

// ── time spans (cooldown) ────────────────────────────────────────────────────

enum SpanUnit {
  minutes('minutes', 'minute', 1),
  hours('hours', 'hour', 60),
  days('days', 'day', 1440);

  const SpanUnit(this.plural, this.singular, this.inMinutes);

  final String plural;
  final String singular;

  /// Length of one unit, in minutes.
  final int inMinutes;

  String label(int value) => value == 1 ? singular : plural;

  /// Numbers offered in the dropdown.
  List<int> get options {
    switch (this) {
      case SpanUnit.minutes:
        return List.generate(59, (i) => i + 1); // 1..59
      case SpanUnit.hours:
        return List.generate(48, (i) => i + 1); // 1..48
      case SpanUnit.days:
        return List.generate(30, (i) => i + 1); // 1..30
    }
  }
}

/// A time span as the user picks it: a number and a unit.
class SpanChoice {
  const SpanChoice(this.value, this.unit);

  final int value;
  final SpanUnit unit;

  int get totalMinutes => value * unit.inMinutes;

  @override
  bool operator ==(Object other) =>
      other is SpanChoice && other.value == value && other.unit == unit;

  @override
  int get hashCode => Object.hash(value, unit);

  @override
  String toString() => 'SpanChoice($value ${unit.plural})';
}

/// Smallest and largest cooldown: 1 minute to 30 days.
const int kMinCooldownMinutes = 1;
const int kMaxCooldownMinutes = 30 * 1440;

int clampCooldownMinutes(int minutes) {
  if (minutes < kMinCooldownMinutes) return kMinCooldownMinutes;
  if (minutes > kMaxCooldownMinutes) return kMaxCooldownMinutes;
  return minutes;
}

/// Shows saved minutes using the largest unit that divides them evenly:
/// 1440 -> 1 day, 360 -> 6 hours, 45 -> 45 minutes.
SpanChoice spanFromMinutes(int minutes) {
  final m = clampCooldownMinutes(minutes);
  if (m % 1440 == 0 && m ~/ 1440 <= 30) return SpanChoice(m ~/ 1440, SpanUnit.days);
  if (m % 60 == 0 && m ~/ 60 <= 48) return SpanChoice(m ~/ 60, SpanUnit.hours);
  if (m < 60) return SpanChoice(m, SpanUnit.minutes);
  // Not representable exactly (cannot be produced by the pickers): round to
  // the nearest hour so the dropdowns always show a valid value.
  final hours = (m / 60).round().clamp(1, 48);
  return SpanChoice(hours, SpanUnit.hours);
}

/// Changes the unit, keeping the number if it is allowed, else the nearest
/// allowed number.
SpanChoice convertSpanUnit(SpanChoice from, SpanUnit to) {
  final allowed = to.options;
  final value = from.value.clamp(allowed.first, allowed.last);
  return SpanChoice(value, to);
}
