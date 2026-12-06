import '../../../core/geo/geo_utils.dart';

/// A fresh position reading from the phone.
class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    this.speedMetersPerSecond = 0,
  });

  final double latitude;
  final double longitude;

  /// Radius of 68% confidence reported by the OS.
  final double accuracyMeters;
  final double speedMetersPerSecond;
}

typedef CurrentFix = Future<LocationFix?> Function();

const String kPresenceInside = 'inside';
const String kPresenceOutside = 'outside';

/// Fixes less precise than this are not trusted to decide anything.
const double kTrustedAccuracyMeters = 100;

/// At or above this speed the user is clearly travelling (walking briskly,
/// cycling, driving), not lying in bed while the GPS jumps.
const double kMovingSpeedMetersPerSecond = 1.5;

/// True when [fix] is precise and well inside the place (in the inner three
/// quarters of the radius even after allowing for its error).
bool isClearlyInside(
  LocationFix fix, {
  required double latitude,
  required double longitude,
  required double radiusMeters,
}) {
  if (fix.accuracyMeters > kTrustedAccuracyMeters) return false;
  final d = distanceMeters(fix.latitude, fix.longitude, latitude, longitude);
  return d + fix.accuracyMeters <= 0.75 * radiusMeters;
}

bool isMoving(LocationFix fix) =>
    fix.speedMetersPerSecond >= kMovingSpeedMetersPerSecond;

/// Inside/outside from a trusted [fix], or null when the fix is too vague.
String? presenceFromFix(
  LocationFix fix, {
  required double latitude,
  required double longitude,
  required double radiusMeters,
}) {
  if (fix.accuracyMeters > kTrustedAccuracyMeters) return null;
  final d = distanceMeters(fix.latitude, fix.longitude, latitude, longitude);
  return d <= radiusMeters ? kPresenceInside : kPresenceOutside;
}
