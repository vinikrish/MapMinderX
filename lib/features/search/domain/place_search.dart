/// One line in the autocomplete list.
class PlaceSuggestion {
  const PlaceSuggestion({
    required this.placeId,
    required this.primaryText,
    required this.secondaryText,
    required this.fullText,
  });

  final String placeId;

  /// e.g. "Walmart Supercenter"
  final String primaryText;

  /// e.g. "W University Dr, McKinney, TX, USA"
  final String secondaryText;

  /// Primary and secondary text together.
  final String fullText;
}

/// A suggestion the user picked, resolved to coordinates.
class PlaceSearchResult {
  const PlaceSearchResult({
    required this.placeId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String placeId;

  /// Short name (the suggestion's primary text).
  final String name;

  /// Readable address (the suggestion's full text).
  final String address;
  final double latitude;
  final double longitude;
}

/// Why a search could not be completed (never shown raw to the user).
enum PlaceSearchFailure {
  /// The device appears to be offline.
  network,

  /// Search is unavailable: the Places API may not be enabled for the key,
  /// the key may be restricted, or a quota was reached.
  unavailable,
}

class PlaceSearchException implements Exception {
  const PlaceSearchException(this.failure, [this.detail]);

  final PlaceSearchFailure failure;
  final String? detail;

  @override
  String toString() => 'PlaceSearchException($failure, $detail)';
}

/// Address / place search with autocomplete.
abstract class PlaceSearchService {
  /// Suggestions for [query], biased towards the given position (if any).
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    double? nearLatitude,
    double? nearLongitude,
  });

  /// Looks up the coordinates of a picked suggestion. This ends the current
  /// billing session; the next [suggest] starts a new one.
  Future<PlaceSearchResult> resolve(PlaceSuggestion suggestion);

  /// Abandons the current session (user cleared the search).
  void resetSession();
}
