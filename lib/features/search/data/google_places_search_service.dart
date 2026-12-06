import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart'
    as places;

import '../domain/place_search.dart';

/// Place search backed by Google's native Places SDK (Places API (New)).
///
/// Billing: all keystroke requests of one search share one session token and
/// the session ends with a single Place Details call that asks only for the
/// location (the cheapest "Essentials" tier). See [resolve].
class GooglePlacesSearchService implements PlaceSearchService {
  GooglePlacesSearchService({
    required String apiKey,
    places.FlutterGooglePlacesSdk? sdk,
  }) : _sdk = sdk ?? places.FlutterGooglePlacesSdk(apiKey, useNewApi: true);

  final places.FlutterGooglePlacesSdk _sdk;

  /// The first request of every search starts a new session token; later
  /// requests (more typing) reuse it.
  bool _startNewSession = true;

  /// Half-size of the bias box around the map center, in degrees (~55 km).
  static const double _biasDegrees = 0.5;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    double? nearLatitude,
    double? nearLongitude,
  }) async {
    final hasCenter = nearLatitude != null && nearLongitude != null;
    try {
      final response = await _sdk.findAutocompletePredictions(
        query,
        newSessionToken: _startNewSession,
        origin: hasCenter
            ? places.LatLng(lat: nearLatitude, lng: nearLongitude)
            : null,
        locationBias: hasCenter
            ? places.LatLngBounds(
                southwest: places.LatLng(
                  lat: nearLatitude - _biasDegrees,
                  lng: nearLongitude - _biasDegrees,
                ),
                northeast: places.LatLng(
                  lat: nearLatitude + _biasDegrees,
                  lng: nearLongitude + _biasDegrees,
                ),
              )
            : null,
      );
      _startNewSession = false;
      return [
        for (final p in response.predictions)
          PlaceSuggestion(
            placeId: p.placeId,
            primaryText: p.primaryText,
            secondaryText: p.secondaryText,
            fullText: p.fullText,
          ),
      ];
    } on PlatformException catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<PlaceSearchResult> resolve(PlaceSuggestion suggestion) async {
    try {
      // Only the location is requested: it is billed at the cheapest tier.
      // Name and address come from the suggestion itself.
      final response = await _sdk.fetchPlace(
        suggestion.placeId,
        fields: [places.PlaceField.Location],
      );
      final latLng = response.place?.latLng;
      if (latLng == null) {
        throw const PlaceSearchException(
            PlaceSearchFailure.unavailable, 'no location in response');
      }
      _startNewSession = true; // the session is over
      return PlaceSearchResult(
        placeId: suggestion.placeId,
        name: suggestion.primaryText,
        address: suggestion.fullText,
        latitude: latLng.lat,
        longitude: latLng.lng,
      );
    } on PlatformException catch (e) {
      throw _translate(e);
    }
  }

  @override
  void resetSession() => _startNewSession = true;

  PlaceSearchException _translate(PlatformException e) {
    debugPrint('Places SDK error: ${e.code} ${e.message}');
    final text = '${e.code} ${e.message}'.toLowerCase();
    final offline = text.contains('network') ||
        text.contains('timeout') ||
        text.contains('timed out') ||
        text.contains('unable to resolve host');
    return PlaceSearchException(
      offline ? PlaceSearchFailure.network : PlaceSearchFailure.unavailable,
      '${e.code}: ${e.message}',
    );
  }
}
