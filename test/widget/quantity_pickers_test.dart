import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/units/distance_unit.dart';
import 'package:mapminder/core/widgets/quantity_pickers.dart';

Widget host(Widget child) => MaterialApp(
      home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
    );

void main() {
  testWidgets('DistancePicker shows 0.5 + mi for the default and offers mi/ft',
      (tester) async {
    await tester.pumpWidget(host(DistancePicker(
      meters: 0.5 * kMetersPerMile,
      primaryUnit: DistanceUnit.miles,
      onChanged: (_) {},
    )));

    expect(find.text('0.5'), findsOneWidget);
    expect(find.text('mi'), findsOneWidget);

    await tester.tap(find.text('mi'));
    await tester.pumpAndSettle();
    expect(find.text('ft'), findsOneWidget);
    expect(find.text('km'), findsNothing);
  });

  testWidgets('choosing a number reports meters', (tester) async {
    double? reported;
    await tester.pumpWidget(host(DistancePicker(
      meters: 0.5 * kMetersPerMile,
      primaryUnit: DistanceUnit.miles,
      onChanged: (m) => reported = m,
    )));

    await tester.tap(find.text('0.5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2').last);
    await tester.pumpAndSettle();

    expect(reported, closeTo(2 * kMetersPerMile, 0.01));
  });

  testWidgets('switching unit converts to the nearest listed number',
      (tester) async {
    double? reported;
    await tester.pumpWidget(host(DistancePicker(
      meters: 0.5 * kMetersPerMile,
      primaryUnit: DistanceUnit.miles,
      onChanged: (m) => reported = m,
    )));

    await tester.tap(find.text('mi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ft').last);
    await tester.pumpAndSettle();

    // 0.5 mi = 2,640 ft; nearest listed value is 2,500 ft.
    expect(find.text('2,500'), findsOneWidget);
    expect(find.text('ft'), findsOneWidget);
    expect(reported, closeTo(2500 * kMetersPerFoot, 0.01));
  });

  testWidgets('kilometers mode offers km and m', (tester) async {
    await tester.pumpWidget(host(DistancePicker(
      meters: 1000,
      primaryUnit: DistanceUnit.kilometers,
      onChanged: (_) {},
    )));
    expect(find.text('1'), findsOneWidget);
    expect(find.text('km'), findsOneWidget);
    await tester.tap(find.text('km'));
    await tester.pumpAndSettle();
    expect(find.text('m'), findsOneWidget);
  });

  testWidgets('an older radius that is not on the list is still shown',
      (tester) async {
    await tester.pumpWidget(host(DistancePicker(
      meters: 500,
      primaryUnit: DistanceUnit.miles,
      onChanged: (_) {},
    )));
    expect(find.text('0.31'), findsOneWidget);
  });

  testWidgets('SpanPicker shows the saved cooldown as 6 hours', (tester) async {
    await tester.pumpWidget(host(SpanPicker(minutes: 360, onChanged: (_) {})));
    expect(find.text('6'), findsOneWidget);
    expect(find.text('hours'), findsOneWidget);
  });

  testWidgets('SpanPicker reports minutes when the user changes number and unit',
      (tester) async {
    int? reported;
    await tester.pumpWidget(
        host(SpanPicker(minutes: 360, onChanged: (m) => reported = m)));

    // 6 hours -> 12 hours
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12').last);
    await tester.pumpAndSettle();
    expect(reported, 12 * 60);

    // 12 hours -> 12 days
    await tester.tap(find.text('hours'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('days').last);
    await tester.pumpAndSettle();
    expect(reported, 12 * 1440);
  });
}
