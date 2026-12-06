import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/search/domain/place_search.dart';
import 'package:mapminder/features/search/presentation/providers/place_search_providers.dart';

class FakeSearchService implements PlaceSearchService {
  final List<String> queries = [];
  int resets = 0;
  Future<List<PlaceSuggestion>> Function(String query)? onSuggest;
  Future<PlaceSearchResult> Function(PlaceSuggestion s)? onResolve;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    double? nearLatitude,
    double? nearLongitude,
  }) {
    queries.add(query);
    return onSuggest?.call(query) ?? Future.value(const []);
  }

  @override
  Future<PlaceSearchResult> resolve(PlaceSuggestion suggestion) {
    return onResolve?.call(suggestion) ??
        Future.value(PlaceSearchResult(
          placeId: suggestion.placeId,
          name: suggestion.primaryText,
          address: suggestion.fullText,
          latitude: 33.1,
          longitude: -96.6,
        ));
  }

  @override
  void resetSession() => resets++;
}

PlaceSuggestion suggestion(String name) => PlaceSuggestion(
      placeId: 'id-$name',
      primaryText: name,
      secondaryText: 'McKinney, TX, USA',
      fullText: '$name, McKinney, TX, USA',
    );

void main() {
  late FakeSearchService fake;
  late ProviderContainer container;

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

  setUp(() {
    fake = FakeSearchService();
    container = ProviderContainer(overrides: [
      placeSearchServiceProvider.overrideWithValue(fake),
      placeSearchDebounceProvider
          .overrideWithValue(const Duration(milliseconds: 10)),
    ]);
    // autoDispose provider: keep it alive for the test.
    container.listen(placeSearchControllerProvider, (_, __) {});
    addTearDown(container.dispose);
  });

  PlaceSearchController notifier() =>
      container.read(placeSearchControllerProvider.notifier);
  PlaceSearchState state() => container.read(placeSearchControllerProvider);

  test('does not search until enough characters are typed', () async {
    notifier().onQueryChanged('w');
    await settle();
    expect(fake.queries, isEmpty);
    expect(state().isLoading, isFalse);
    expect(state().suggestions, isEmpty);
  });

  test('rapid typing sends ONE request for the final text', () async {
    notifier().onQueryChanged('wa');
    notifier().onQueryChanged('wal');
    notifier().onQueryChanged('walm');
    await settle();
    expect(fake.queries, ['walm']);
  });

  test('shows suggestions for the query', () async {
    fake.onSuggest = (_) async => [suggestion('Walmart'), suggestion('Walgreens')];
    notifier().onQueryChanged('wal');
    expect(state().isLoading, isTrue);
    await settle();
    expect(state().isLoading, isFalse);
    expect(state().suggestions.map((s) => s.primaryText),
        ['Walmart', 'Walgreens']);
    expect(state().failure, isNull);
  });

  test('an old slow answer never replaces a newer one', () async {
    final slow = Completer<List<PlaceSuggestion>>();
    fake.onSuggest = (q) {
      if (q == 'wal') return slow.future;
      return Future.value([suggestion('Walmart')]);
    };
    notifier().onQueryChanged('wal');
    await Future<void>.delayed(const Duration(milliseconds: 20)); // request sent
    notifier().onQueryChanged('walm');
    await settle();
    slow.complete([suggestion('STALE')]);
    await settle();
    expect(state().suggestions.map((s) => s.primaryText), ['Walmart']);
  });

  test('no results is reported as "no matches"', () async {
    fake.onSuggest = (_) async => const [];
    notifier().onQueryChanged('zzzzqq');
    await settle();
    expect(state().hasNoMatches, isTrue);
  });

  test('typing again hides the stale "no matches" message', () async {
    fake.onSuggest = (_) async => const [];
    notifier().onQueryChanged('zzzzqq');
    await settle();
    notifier().onQueryChanged('zzzzqqx');
    expect(state().hasNoMatches, isFalse);
  });

  test('offline and unavailable errors are reported, not thrown', () async {
    fake.onSuggest = (_) async =>
        throw const PlaceSearchException(PlaceSearchFailure.network);
    notifier().onQueryChanged('wal');
    await settle();
    expect(state().failure, PlaceSearchFailure.network);
    expect(state().suggestions, isEmpty);

    fake.onSuggest = (_) async => throw StateError('boom');
    notifier().onQueryChanged('walm');
    await settle();
    expect(state().failure, PlaceSearchFailure.unavailable);
  });

  test('selecting a suggestion returns coordinates and closes the list',
      () async {
    fake.onSuggest = (_) async => [suggestion('Walmart')];
    notifier().onQueryChanged('wal');
    await settle();

    final result = await notifier().select(state().suggestions.first);
    expect(result, isNotNull);
    expect(result!.name, 'Walmart');
    expect(result.address, 'Walmart, McKinney, TX, USA');
    expect(result.latitude, 33.1);
    expect(state().suggestions, isEmpty);
    expect(state().isResolving, isFalse);
  });

  test('a failed lookup of the picked place reports a failure', () async {
    fake.onResolve = (_) async =>
        throw const PlaceSearchException(PlaceSearchFailure.unavailable);
    final result = await notifier().select(suggestion('Walmart'));
    expect(result, isNull);
    expect(state().failure, PlaceSearchFailure.unavailable);
    expect(state().isResolving, isFalse);
  });

  test('clearing resets the state and the billing session', () async {
    fake.onSuggest = (_) async => [suggestion('Walmart')];
    notifier().onQueryChanged('wal');
    await settle();
    notifier().clear();
    expect(state().suggestions, isEmpty);
    expect(state().query, '');
    expect(fake.resets, 1);
  });
}
