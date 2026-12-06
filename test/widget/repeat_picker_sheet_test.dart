import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/reminders/domain/repeat_rule.dart';
import 'package:mapminder/features/reminders/presentation/widgets/repeat_picker_sheet.dart';

void main() {
  testWidgets('custom sheet returns "every 2 weeks on Mon+Fri, 5 times"',
      (tester) async {
    RepeatRule? result;
    // 2026-01-05 is a Monday, so Monday is selected by default.
    final start = DateTime(2026, 1, 5, 9);

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await showCustomRepeatSheet(
                  context,
                  initial: RepeatRule.none,
                  start: start,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('repeat_unit')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('week').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('repeat_interval')), '2');
    await tester.pump();

    await tester.tap(find.widgetWithText(FilterChip, 'Fri'));
    await tester.pump();

    await tester.tap(find.text('After'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('repeat_count')), '5');

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(
      result,
      const RepeatRule(
        unit: RepeatUnit.week,
        interval: 2,
        weekdays: {DateTime.monday, DateTime.friday},
        endType: RepeatEnd.afterCount,
        endCount: 5,
      ),
    );
  });

  testWidgets('custom sheet rejects an interval below 1', (tester) async {
    RepeatRule? result;
    var closed = false;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () async {
              result = await showCustomRepeatSheet(
                context,
                initial: RepeatRule.none,
                start: DateTime(2026, 1, 5, 9),
              );
              closed = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('repeat_interval')), '0');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(closed, isFalse);
    expect(find.text('Enter a number that is 1 or more.'), findsOneWidget);
    expect(result, isNull);
  });
}
