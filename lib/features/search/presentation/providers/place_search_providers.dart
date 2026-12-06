import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../app/config/maps_keys.dart';
import '../../data/google_places_search_service.dart';
import '../../data/rest_places_search_service.dart';
import '../../domain/place_search.dart';

/// Minimum characters before the first suggestion request is sent.
const int kMinSearchCharacters = 2;

/// Android uses Google's native Places SDK (via a plugin). iOS calls the
/// Places API (New) directly, because the iOS plugin only supports the retired
/// legacy API.
final placeSearchServiceProvider = Provider<PlaceSearchService>((ref) {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return RestPlacesSearchService(
      apiKey: mapsApiKeyForPlatform(),
      identityHeaders: () async {
        final info = await PackageInfo.fromPlatform();
        // On iOS, packageName is the bundle identifier.
        return {'X-Ios-Bundle-Identifier': info.packageName};
      },
    );
  }
  return GooglePlacesSearchService(apiKey: mapsApiKeyForPlatform());
});

/// Wait this long after the last keystroke before asking Google. Fewer
/// requests, less cost, no flicker. Tests override it.
final placeSearchDebounceProvider = Provider<Duration>((ref) {
  return const Duration(milliseconds: 300);
});

class PlaceSearchState {
  const PlaceSearchState({
    this.query = '',
    this.suggestions = const [],
    this.isLoading = false,
    this.searchedQuery,
    this.failure,
    this.isResolving = false,
  });

  /// What the user has typed.
  final String query;
  final List<PlaceSuggestion> suggestions;

  /// A suggestion request is pending or in flight.
  final bool isLoading;

  /// The query that [suggestions] answers (null until a request completed).
  final String? searchedQuery;
  final PlaceSearchFailure? failure;

  /// A picked suggestion is being turned into coordinates.
  final bool isResolving;

  /// The search finished for the current text and found nothing.
  bool get hasNoMatches =>
      !isLoading &&
      failure == null &&
      searchedQuery != null &&
      searchedQuery == query.trim() &&
      suggestions.isEmpty;

  PlaceSearchState copyWith({
    String? query,
    List<PlaceSuggestion>? suggestions,
    bool? isLoading,
    String? searchedQuery,
    PlaceSearchFailure? failure,
    bool clearFailure = false,
    bool clearSearchedQuery = false,
    bool? isResolving,
  }) {
    return PlaceSearchState(
      query: query ?? this.query,
      suggestions: suggestions ?? this.suggestions,
      isLoading: isLoading ?? this.isLoading,
      searchedQuery:
          clearSearchedQuery ? null : (searchedQuery ?? this.searchedQuery),
      failure: clearFailure ? null : (failure ?? this.failure),
      isResolving: isResolving ?? this.isResolving,
    );
  }
}

/// Drives the map search box: debounces typing, ignores out-of-date answers,
/// and resolves the picked suggestion.
class PlaceSearchController extends AutoDisposeNotifier<PlaceSearchState> {
  Timer? _debounce;
  int _requestId = 0;

  @override
  PlaceSearchState build() {
    ref.onDispose(() => _debounce?.cancel());
    return const PlaceSearchState();
  }

  /// Call on every change of the text box. [nearLatitude]/[nearLongitude] is
  /// the current map center, used to rank nearby results first.
  void onQueryChanged(
    String text, {
    double? nearLatitude,
    double? nearLongitude,
  }) {
    _debounce?.cancel();
    final query = text.trim();
    final requestId = ++_requestId;

    if (query.length < kMinSearchCharacters) {
      state = PlaceSearchState(query: text);
      return;
    }

    state = state.copyWith(
      query: text,
      isLoading: true,
      clearFailure: true,
    );

    _debounce = Timer(ref.read(placeSearchDebounceProvider), () async {
      try {
        final results = await ref.read(placeSearchServiceProvider).suggest(
              query,
              nearLatitude: nearLatitude,
              nearLongitude: nearLongitude,
            );
        if (requestId != _requestId) return; // a newer search replaced this
        state = state.copyWith(
          suggestions: results,
          isLoading: false,
          searchedQuery: query,
          clearFailure: true,
        );
      } on PlaceSearchException catch (e) {
        if (requestId != _requestId) return;
        state = state.copyWith(
          suggestions: const [],
          isLoading: false,
          failure: e.failure,
        );
      } catch (_) {
        if (requestId != _requestId) return;
        state = state.copyWith(
          suggestions: const [],
          isLoading: false,
          failure: PlaceSearchFailure.unavailable,
        );
      }
    });
  }

  /// Turns the picked suggestion into coordinates. Returns null on failure
  /// (the failure is also reflected in the state).
  Future<PlaceSearchResult?> select(PlaceSuggestion suggestion) async {
    _debounce?.cancel();
    _requestId++; // drop any pending suggestion answer
    state = state.copyWith(
      isResolving: true,
      isLoading: false,
      clearFailure: true,
    );
    try {
      final result =
          await ref.read(placeSearchServiceProvider).resolve(suggestion);
      state = state.copyWith(
        isResolving: false,
        suggestions: const [],
        query: suggestion.primaryText,
        clearSearchedQuery: true,
      );
      return result;
    } on PlaceSearchException catch (e) {
      state = state.copyWith(isResolving: false, failure: e.failure);
    } catch (_) {
      state = state.copyWith(
          isResolving: false, failure: PlaceSearchFailure.unavailable);
    }
    return null;
  }

  /// Clears the search box and abandons the billing session.
  void clear() {
    _debounce?.cancel();
    _requestId++;
    ref.read(placeSearchServiceProvider).resetSession();
    state = const PlaceSearchState();
  }
}

final placeSearchControllerProvider =
    NotifierProvider.autoDispose<PlaceSearchController, PlaceSearchState>(
        PlaceSearchController.new);
