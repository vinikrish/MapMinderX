import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/search/domain/place_search.dart';
import 'package:mapminder/features/search/presentation/providers/place_search_providers.dart';
import 'package:mapminder/features/search/presentation/widgets/place_search_bar.dart';

class FakeSearch implements PlaceSearchService {
  PlaceSearchFailure? failWith;
  List<PlaceSuggestion> results = const [];
  int resets = 0;

  @override
  Future<List<PlaceSuggestion>> suggest(String query,
      {double? nearLatitude, double? nearLongitude}) async {
    if (failWith != null) throw PlaceSearchException(failWith!);
    return results;
  }

  @override
  Future<PlaceSearchResult> resolve(PlaceSuggestion s) async =>
      PlaceSearchResult(
        placeId: s.placeId,
        name: s.primaryText,
        address: s.fullText,
        latitude: 33.19,
        longitude: -96.61,
      );

  @override
  void resetSession() => resets++;
}

Future<FakeSearch> pumpBar(
  WidgetTester tester, {
  required void Function(PlaceSearchResult) onSelected,
  VoidCallback? onCleared,
}) async {
  final fake = FakeSearch();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      placeSearchServiceProvider.overrideWithValue(fake),
      placeSearchDebounceProvider
          .overrideWithValue(const Duration(milliseconds: 10)),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: PlaceSearchBar(
          mapCenter: () => null,
          onPlaceSelected: onSelected,
          onCleared: onCleared,
        ),
      ),
    ),
  ));
  return fake;
}

void main() {
  testWidgets('typing shows suggestions; tapping one selects it',
      (tester) async {
    PlaceSearchResult? picked;
    final fake = await pumpBar(tester, onSelected: (r) => picked = r);
    fake.results = const [
      PlaceSuggestion(
        placeId: 'a',
        primaryText: 'Walmart Supercenter',
        secondaryText: 'W University Dr, McKinney, TX',
        fullText: 'Walmart Supercenter, W University Dr, McKinney, TX',
      ),
    ];

    expect(find.text('Search for a place or address'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'walm');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.text('Walmart Supercenter'), findsOneWidget);
    expect(find.text('W University Dr, McKinney, TX'), findsOneWidget);

    await tester.tap(find.text('Walmart Supercenter'));
    await tester.pump();
    await tester.pump();

    expect(picked, isNotNull);
    expect(picked!.latitude, 33.19);
    expect(picked!.address, startsWith('Walmart Supercenter'));
    // Suggestions are closed and the box shows the chosen name.
    expect(find.text('W University Dr, McKinney, TX'), findsNothing);
    expect(find.widgetWithText(TextField, 'Walmart Supercenter'), findsOneWidget);
  });

  testWidgets('shows a friendly message when search is unavailable',
      (tester) async {
    final fake = await pumpBar(tester, onSelected: (_) {});
    fake.failWith = PlaceSearchFailure.unavailable;

    await tester.enterText(find.byType(TextField), 'walm');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.textContaining("Search isn't available right now"),
        findsOneWidget);
  });

  testWidgets('shows an offline message', (tester) async {
    final fake = await pumpBar(tester, onSelected: (_) {});
    fake.failWith = PlaceSearchFailure.network;

    await tester.enterText(find.byType(TextField), 'walm');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.textContaining('offline'), findsOneWidget);
  });

  testWidgets('clear button empties the box and notifies the map',
      (tester) async {
    var cleared = false;
    final fake = await pumpBar(
      tester,
      onSelected: (_) {},
      onCleared: () => cleared = true,
    );

    await tester.enterText(find.byType(TextField), 'walm');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();

    expect(cleared, isTrue);
    expect(fake.resets, 1);
    expect(find.widgetWithText(TextField, 'walm'), findsNothing);
    expect(find.text('Search for a place or address'), findsOneWidget);
  });
}
