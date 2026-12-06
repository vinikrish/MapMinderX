/// Distance units the user can choose in Settings.
///
/// All distances are STORED in meters. This type only converts for display
/// and input, so changing the unit never changes saved data.
const double kMetersPerMile = 1609.344;
const double kMetersPerFoot = 0.3048;

enum DistanceUnit {
  miles('Miles', 'mi'),
  kilometers('Kilometers', 'km'),
  feet('Feet', 'ft'),
  meters('Meters', 'm');

  const DistanceUnit(this.label, this.symbol);

  final String label;
  final String symbol;

  /// Converts [meters] into this unit.
  double fromMeters(double meters) {
    switch (this) {
      case DistanceUnit.miles:
        return meters / kMetersPerMile;
      case DistanceUnit.kilometers:
        return meters / 1000;
      case DistanceUnit.feet:
        return meters / kMetersPerFoot;
      case DistanceUnit.meters:
        return meters;
    }
  }

  /// Converts [value] expressed in this unit into meters.
  double toMeters(double value) {
    switch (this) {
      case DistanceUnit.miles:
        return value * kMetersPerMile;
      case DistanceUnit.kilometers:
        return value * 1000;
      case DistanceUnit.feet:
        return value * kMetersPerFoot;
      case DistanceUnit.meters:
        return value;
    }
  }

  /// Human-friendly text for [meters], e.g. "0.5 mi", "328 ft", "1.61 km".
  ///
  /// Very short distances switch to the small unit of the same system
  /// (feet for miles, meters for kilometers) so they stay readable.
  String format(double meters) {
    switch (this) {
      case DistanceUnit.miles:
        if (meters < kMetersPerMile / 10) {
          return '${_thousands((meters / kMetersPerFoot).round())} ft';
        }
        return '${_trim(meters / kMetersPerMile)} mi';
      case DistanceUnit.kilometers:
        if (meters < 1000) return '${_thousands(meters.round())} m';
        return '${_trim(meters / 1000)} km';
      case DistanceUnit.feet:
        return '${_thousands((meters / kMetersPerFoot).round())} ft';
      case DistanceUnit.meters:
        return '${_thousands(meters.round())} m';
    }
  }

  static DistanceUnit fromName(String? name) {
    for (final unit in DistanceUnit.values) {
      if (unit.name == name) return unit;
    }
    return DistanceUnit.miles;
  }
}

/// Up to two decimals, trailing zeros removed: 0.50 -> "0.5", 1.00 -> "1".
String _trim(double value) {
  var text = value.toStringAsFixed(2);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    text = text.replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}

String _thousands(int value) {
  final text = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
    buffer.write(text[i]);
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}
