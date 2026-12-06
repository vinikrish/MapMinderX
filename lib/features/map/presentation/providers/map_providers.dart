import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/location_service.dart';

/// Singleton [LocationService] instance.
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// One-shot provider that fetches the current device position.
/// Returns null when permission is denied or location is unavailable.
final currentLocationProvider = FutureProvider<Position?>((ref) async {
  return ref.read(locationServiceProvider).getCurrentPosition();
});
