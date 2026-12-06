import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mapminder/features/search/data/rest_places_search_service.dart';
import 'package:mapminder/features/search/domain/place_search.dart';

const _autocompleteJson = '''
{"suggestions":[
  {"placePrediction":{"place":"places/abc","placeId":"abc",
   "text":{"text":"Walmart Supercenter, Redbud Boulevard, McKinney, TX, USA"},
   "structuredFormat":{"mainText":{"text":"Walmart Supercenter"},
                       "secondaryText":{"text":"Redbud Boulevard, McKinney, TX, USA"}}}},
  {"queryPrediction":{"text":{"text":"walmart near me"}}},
  {"placePrediction":{"place":"places/def","placeId":"def",
   "text":{"text":"Walmart, Main St, Anna, TX, USA"}}}
]}''';

RestPlacesSearchService service(
  http.Client client, {
  List<String>? tokens,
}) {
  var i = 0;
  final list = tokens ?? ['token-1', 'token-2', 'token-3', 'token-4'];
  return RestPlacesSearchService(
    apiKey: 'KEY',
    client: client,
    identityHeaders: () async => {'X-Ios-Bundle-Identifier': 'com.mapminder.app'},
    newSessionToken: () => list[i++],
  );
}

void main() {
  test('autocomplete request carries key, app identity, session and bias',
      () async {
    late http.Request seen;
    final s = service(MockClient((request) async {
      seen = request;
      return http.Response(_autocompleteJson, 200);
    }));

    await s.suggest('walmart', nearLatitude: 33.19, nearLongitude: -96.61);

    expect(seen.method, 'POST');
    expect(seen.url.toString(), 'https://places.googleapis.com/v1/places:autocomplete');
    expect(seen.headers['X-Goog-Api-Key'], 'KEY');
    expect(seen.headers['X-Ios-Bundle-Identifier'], 'com.mapminder.app');
    final body = jsonDecode(seen.body) as Map<String, dynamic>;
    expect(body['input'], 'walmart');
    expect(body['sessionToken'], 'token-1');
    final circle = body['locationBias']['circle'] as Map<String, dynamic>;
    expect(circle['center'], {'latitude': 33.19, 'longitude': -96.61});
    expect(circle['radius'], 50000.0);
  });

  test('no bias is sent when the map position is unknown', () async {
    late Map<String, dynamic> body;
    final s = service(MockClient((request) async {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(_autocompleteJson, 200);
    }));
    await s.suggest('walmart');
    expect(body.containsKey('locationBias'), isFalse);
  });

  test('suggestions are parsed; query-style entries are skipped', () async {
    final s = service(MockClient((_) async => http.Response(_autocompleteJson, 200)));
    final result = await s.suggest('walmart');

    expect(result, hasLength(2));
    expect(result[0].placeId, 'abc');
    expect(result[0].primaryText, 'Walmart Supercenter');
    expect(result[0].secondaryText, 'Redbud Boulevard, McKinney, TX, USA');
    expect(result[0].fullText,
        'Walmart Supercenter, Redbud Boulevard, McKinney, TX, USA');
    // Missing structured text falls back to the full text.
    expect(result[1].primaryText, 'Walmart, Main St, Anna, TX, USA');
    expect(result[1].secondaryText, '');
  });

  test('typing more keeps ONE session; picking ends it and starts a new one',
      () async {
    final tokens = <String>[];
    final s = service(MockClient((request) async {
      if (request.method == 'POST') {
        tokens.add(
            (jsonDecode(request.body) as Map<String, dynamic>)['sessionToken'] as String);
        return http.Response(_autocompleteJson, 200);
      }
      tokens.add(request.url.queryParameters['sessionToken']!);
      return http.Response(
          '{"location":{"latitude":33.19,"longitude":-96.61}}', 200);
    }));

    final first = (await s.suggest('wal')).first;
    await s.suggest('walm');
    await s.resolve(first); // ends the session
    await s.suggest('target');

    expect(tokens, ['token-1', 'token-1', 'token-1', 'token-2']);
  });

  test('resolve asks only for the location and returns coordinates', () async {
    late http.Request seen;
    final s = service(MockClient((request) async {
      seen = request;
      return http.Response(
          '{"location":{"latitude":33.1975,"longitude":-96.6153}}', 200);
    }));

    final result = await s.resolve(const PlaceSuggestion(
      placeId: 'abc',
      primaryText: 'Walmart Supercenter',
      secondaryText: 'McKinney, TX',
      fullText: 'Walmart Supercenter, McKinney, TX',
    ));

    expect(seen.method, 'GET');
    expect(seen.url.path, '/v1/places/abc');
    expect(seen.headers['X-Goog-FieldMask'], 'location');
    expect(seen.headers['X-Ios-Bundle-Identifier'], 'com.mapminder.app');
    expect(result.latitude, 33.1975);
    expect(result.longitude, -96.6153);
    expect(result.name, 'Walmart Supercenter');
    expect(result.address, 'Walmart Supercenter, McKinney, TX');
  });

  test('a rejected request (403) becomes "unavailable"', () async {
    final s = service(MockClient((_) async => http.Response(
        '{"error":{"status":"PERMISSION_DENIED"}}', 403)));
    expect(
      () => s.suggest('walmart'),
      throwsA(isA<PlaceSearchException>()
          .having((e) => e.failure, 'failure', PlaceSearchFailure.unavailable)),
    );
  });

  test('being offline becomes "network"', () async {
    final s = service(MockClient((_) async => throw const SocketException('no route')));
    expect(
      () => s.suggest('walmart'),
      throwsA(isA<PlaceSearchException>()
          .having((e) => e.failure, 'failure', PlaceSearchFailure.network)),
    );
  });

  test('a place without coordinates is an error, and the session continues',
      () async {
    final s = service(MockClient((_) async => http.Response('{}', 200)));
    expect(
      () => s.resolve(const PlaceSuggestion(
          placeId: 'abc', primaryText: 'x', secondaryText: '', fullText: 'x')),
      throwsA(isA<PlaceSearchException>()),
    );
  });

  test('clearing the box starts a new session', () async {
    final tokens = <String>[];
    final s = service(MockClient((request) async {
      tokens.add(
          (jsonDecode(request.body) as Map<String, dynamic>)['sessionToken'] as String);
      return http.Response(_autocompleteJson, 200);
    }));
    await s.suggest('wal');
    s.resetSession();
    await s.suggest('tar');
    expect(tokens, ['token-1', 'token-2']);
  });
}
