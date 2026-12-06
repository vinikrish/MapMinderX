import 'dart:io';
// ignore_for_file: avoid_print
// Live check of the iOS place search against Google's real Places API (New).
//
//   dart run tool/places_smoke.dart
//
// Uses the same service class as the iOS app, with the iOS key and bundle id.
// It sends a handful of real requests (well inside the free monthly allowance).
import 'package:mapminder/features/search/data/rest_places_search_service.dart';
import 'package:mapminder/features/search/domain/place_search.dart';

// Pass the key: dart run tool/places_smoke.dart (with MAPS_IOS_KEY set).
final _iosKey = Platform.environment['MAPS_IOS_KEY'] ?? '';

Future<void> main() async {
  final service = RestPlacesSearchService(
    apiKey: _iosKey,
    identityHeaders: () async => {'X-Ios-Bundle-Identifier': 'com.mapminder.app'},
  );

  final suggestions = await service.suggest(
    'walmart mckinney',
    nearLatitude: 33.19,
    nearLongitude: -96.61,
  );
  print('suggestions: ${suggestions.length}');
  for (final s in suggestions) {
    print('  - ${s.primaryText}  |  ${s.secondaryText}');
  }

  final result = await service.resolve(suggestions.first);
  print('resolved: ${result.name} -> ${result.latitude}, ${result.longitude}');
  print('address : ${result.address}');

  // A wrong app identity must be rejected.
  final wrong = RestPlacesSearchService(
    apiKey: _iosKey,
    identityHeaders: () async => {'X-Ios-Bundle-Identifier': 'com.someone.else'},
  );
  try {
    await wrong.suggest('walmart');
    print('FAIL: wrong identity was accepted');
  } on PlaceSearchException catch (e) {
    print('wrong identity rejected as expected: ${e.failure}');
  }
}
