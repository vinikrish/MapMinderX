import '../../../core/geo/geo_utils.dart';

/// OS limits on simultaneously monitored geofences per app.
const int kAndroidGeofenceLimit = 100;
const int kIosGeofenceLimit = 20;

/// Reserved geofence id for the "tracker": a large circle around the user's
/// position. Leaving it wakes the app so the active set can be recomputed.
const String kTrackerGeofenceId = 'mm_tracker';

/// A place that wants to be monitored.
class GeofenceCandidate {
  const GeofenceCandidate({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });

  final String id;
  final double latitude;
  final double longitude;
  final double radiusMeters;
}

/// The tracker circle (only present when places exceed the OS limit).
class TrackerSpec {
  const TrackerSpec({
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });

  final double latitude;
  final double longitude;
  final double radiusMeters;
}

class GeofenceSelection {
  const GeofenceSelection({
    required this.selected,
    required this.total,
    this.tracker,
  });

  /// Places to register with the OS.
  final List<GeofenceCandidate> selected;

  /// Number of places that wanted monitoring.
  final int total;

  /// Present only when [total] exceeds what the OS can monitor.
  final TrackerSpec? tracker;

  /// True when some places are not currently monitored.
  bool get isOverflowing => selected.length < total;
}

/// Chooses which places the OS should monitor right now.
///
/// * If everything fits within [platformLimit], everything is monitored and
///   no tracker is needed.
/// * Otherwise the places nearest to the user (measured to the edge of each
///   circle) are monitored, one slot is reserved for the tracker, and the
///   tracker radius guarantees that the user cannot reach any unmonitored
///   place before the app gets a chance to recompute.
///
/// When the user's position is unknown and the places do not fit, the choice
/// is stable (sorted by id) but arbitrary, and no tracker is created.
GeofenceSelection selectActiveGeofences({
  required List<GeofenceCandidate> places,
  required int platformLimit,
  double? userLatitude,
  double? userLongitude,
  double minTrackerRadiusMeters = 1000,
  double maxTrackerRadiusMeters = 50000,
  bool useTracker = true,
}) {
  if (places.length <= platformLimit) {
    return GeofenceSelection(
      selected: List.unmodifiable(places),
      total: places.length,
    );
  }

  // One slot is reserved for the tracker, unless the platform cannot use it.
  final slots = useTracker ? platformLimit - 1 : platformLimit;

  if (userLatitude == null || userLongitude == null) {
    final sorted = [...places]..sort((a, b) => a.id.compareTo(b.id));
    return GeofenceSelection(
      selected: sorted.take(platformLimit).toList(),
      total: places.length,
    );
  }


  double edgeDistance(GeofenceCandidate p) {
    final d = distanceMeters(
        userLatitude, userLongitude, p.latitude, p.longitude);
    final edge = d - p.radiusMeters;
    return edge < 0 ? 0 : edge;
  }

  final ranked = [...places]..sort((a, b) {
      final byDistance = edgeDistance(a).compareTo(edgeDistance(b));
      return byDistance != 0 ? byDistance : a.id.compareTo(b.id);
    });

  final selected = ranked.take(slots).toList();
  if (!useTracker) {
    return GeofenceSelection(selected: selected, total: places.length);
  }
  final nearestUnselectedEdge = edgeDistance(ranked[slots]);

  // Leaving a circle of radius r means the user moved at most r from its
  // center, so the nearest unmonitored place is still at least
  // (nearestUnselectedEdge - r) away. Choosing r <= nearestUnselectedEdge / 2
  // keeps that margin >= r.
  var trackerRadius = nearestUnselectedEdge / 2;
  if (trackerRadius < minTrackerRadiusMeters) {
    trackerRadius = minTrackerRadiusMeters;
  }
  if (trackerRadius > maxTrackerRadiusMeters) {
    trackerRadius = maxTrackerRadiusMeters;
  }

  return GeofenceSelection(
    selected: selected,
    total: places.length,
    tracker: TrackerSpec(
      latitude: userLatitude,
      longitude: userLongitude,
      radiusMeters: trackerRadius,
    ),
  );
}
