import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../domain/place_search.dart';

/// Place search that calls Google's Places API (New) over HTTPS.
///
/// Used on iOS, where the available Places plugin only supports the retired
/// legacy API. Every request carries the app's identity (iOS bundle id) so the
/// API key's "iOS apps" restriction is enforced. This was verified against the
/// live API: the correct identity is accepted; a missing or wrong one gets
/// HTTP 403.
///
/// Billing: all keystroke requests of one search share a session token and the
/// session ends with one Place Details call that asks only for the location
/// (the cheapest "Essentials" tier).
class RestPlacesSearchService implements PlaceSearchService {
  RestPlacesSearchService({
    required this.apiKey,
    required this.identityHeaders,
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
    String Function()? newSessionToken,
  })  : _client = client ?? http.Client(),
        _newToken = newSessionToken ?? _randomUuid {
    _sessionToken = _newToken();
  }

  final String apiKey;

  /// Headers that identify this app to Google, for example
  /// `X-Ios-Bundle-Identifier` or `X-Android-Package` + `X-Android-Cert`.
  final Future<Map<String, String>> Function() identityHeaders;

  final Duration timeout;
  final http.Client _client;
  final String Function() _newToken;
  late String _sessionToken;

  static const _host = 'places.googleapis.com';

  /// Radius of the soft "prefer results near here" circle (Google's maximum).
  static const double _biasRadiusMeters = 50000;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    double? nearLatitude,
    double? nearLongitude,
  }) async {
    final body = <String, Object?>{
      'input': query,
      'sessionToken': _sessionToken,
      if (nearLatitude != null && nearLongitude != null)
        'locationBias': {
          'circle': {
            'center': {'latitude': nearLatitude, 'longitude': nearLongitude},
            'radius': _biasRadiusMeters,
          },
        },
    };

    final response = await _send(() async => _client.post(
          Uri.https(_host, '/v1/places:autocomplete'),
          headers: await _headers(withJson: true),
          body: jsonEncode(body),
        ));

    final json = _decode(response);
    final suggestions = (json['suggestions'] as List<dynamic>? ?? const []);
    final result = <PlaceSuggestion>[];
    for (final item in suggestions) {
      final prediction =
          (item as Map<String, dynamic>)['placePrediction'] as Map<String, dynamic>?;
      if (prediction == null) continue; // skip query-style suggestions
      final placeId = prediction['placeId'] as String?;
      final fullText = (prediction['text'] as Map<String, dynamic>?)?['text'] as String?;
      if (placeId == null || fullText == null) continue;
      final structured = prediction['structuredFormat'] as Map<String, dynamic>?;
      final main = (structured?['mainText'] as Map<String, dynamic>?)?['text'] as String?;
      final secondary =
          (structured?['secondaryText'] as Map<String, dynamic>?)?['text'] as String?;
      result.add(PlaceSuggestion(
        placeId: placeId,
        primaryText: main ?? fullText,
        secondaryText: secondary ?? '',
        fullText: fullText,
      ));
    }
    return result;
  }

  @override
  Future<PlaceSearchResult> resolve(PlaceSuggestion suggestion) async {
    final response = await _send(() async => _client.get(
          Uri.https(
            _host,
            '/v1/places/${suggestion.placeId}',
            {'sessionToken': _sessionToken},
          ),
          headers: {
            ...await _headers(withJson: false),
            // Only the location is requested: cheapest billing tier. The name
            // and address come from the suggestion itself.
            'X-Goog-FieldMask': 'location',
          },
        ));

    final location = _decode(response)['location'] as Map<String, dynamic>?;
    final lat = (location?['latitude'] as num?)?.toDouble();
    final lng = (location?['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      throw const PlaceSearchException(
          PlaceSearchFailure.unavailable, 'no location in response');
    }
    _sessionToken = _newToken(); // the billing session is over
    return PlaceSearchResult(
      placeId: suggestion.placeId,
      name: suggestion.primaryText,
      address: suggestion.fullText,
      latitude: lat,
      longitude: lng,
    );
  }

  @override
  void resetSession() => _sessionToken = _newToken();

  // ── helpers ────────────────────────────────────────────────────────────────

  Future<Map<String, String>> _headers({required bool withJson}) async => {
        if (withJson) 'Content-Type': 'application/json',
        'X-Goog-Api-Key': apiKey,
        ...await identityHeaders(),
      };

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(timeout);
    } on TimeoutException {
      throw const PlaceSearchException(PlaceSearchFailure.network, 'timeout');
    } on SocketException catch (e) {
      throw PlaceSearchException(PlaceSearchFailure.network, e.message);
    } on http.ClientException catch (e) {
      throw PlaceSearchException(PlaceSearchFailure.network, e.message);
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode != 200) {
      developer.log('Places API error ${response.statusCode}: ${response.body}',
          name: 'places');
      throw PlaceSearchException(
        PlaceSearchFailure.unavailable,
        'HTTP ${response.statusCode}',
      );
    }
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw const PlaceSearchException(
          PlaceSearchFailure.unavailable, 'bad response');
    }
  }
}

/// Random (version 4) UUID, as required for Places session tokens.
String _randomUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int from, int to) => bytes
      .sublist(from, to)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}
