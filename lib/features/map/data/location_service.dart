import 'package:geolocator/geolocator.dart';

/// Why the device location is unavailable.
enum LocationProblem {
  /// A location was found.
  none,

  /// The app is not allowed to use location.
  permissionDenied,

  /// Location services are switched off on the device.
  servicesOff,

  /// Allowed and on, but no position could be determined (no GPS fix, no
  /// simulated location in a simulator, ...).
  noFix,
}

class LocateResult {
  const LocateResult(this.position, this.problem);

  final Position? position;
  final LocationProblem problem;
}

/// Wraps [Geolocator] and handles permission flows.
class LocationService {
  /// Finds the current position and, when that is not possible, says why.
  Future<LocateResult> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocateResult(null, LocationProblem.servicesOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return const LocateResult(null, LocationProblem.permissionDenied);
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocateResult(position, LocationProblem.none);
    } catch (_) {
      // A fresh fix failed or timed out: fall back to the last known one.
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) return LocateResult(last, LocationProblem.none);
      } catch (_) {}
      return const LocateResult(null, LocationProblem.noFix);
    }
  }

  /// Requests location permission, handling the initial "never asked" state.
  /// Returns the resulting [LocationPermission].
  Future<LocationPermission> requestPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationPermission.denied;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission;
  }

  /// Returns `true` when the app has at least while-in-use location permission.
  Future<bool> hasPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  /// Gets the device's current position, or `null` if permission is denied
  /// or location services are off.
  Future<Position?> getCurrentPosition() async {
    final permission = await requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Streams position updates at high accuracy.
  /// Callers should check permission before subscribing.
  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    );
  }
}
