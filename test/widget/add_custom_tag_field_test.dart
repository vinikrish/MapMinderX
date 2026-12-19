import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/tags/domain/tag_settings.dart';
import 'package:mapminder/features/tags/presentation/widgets/tag_widgets.dart';

void main() {
  testWidgets('no default color: palette icon, Add asks for a color first',
      (tester) async {
    final added = <(String, Color)>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AddCustomTagField(onAdd: (name, color) async {
          added.add((name, color));
          return null;
        }),
      ),
    ));

    // Palette icon instead of a pre-chosen color.
    expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
    expect(find.byType(CircleAvatar), findsNothing);

    await tester.enterText(find.byType(TextField), 'Coffee');
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    // The picker opened; nothing added yet.
    expect(find.text('Pick a tag color'), findsOneWidget);
    expect(added, isEmpty);

    // Pick the third palette color.
    final swatches = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(InkWell));
    await tester.tap(swatches.at(2));
    await tester.pumpAndSettle();

    expect(added.single.$1, 'Coffee');
    expect(added.single.$2, kTagPalette[2]);
    // Ready for the next tag: no color chosen again.
    expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
  });

  testWidgets('cancelling the picker adds nothing', (tester) async {
    final added = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AddCustomTagField(onAdd: (name, color) async {
          added.add(name);
          return null;
        }),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'Coffee');
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(added, isEmpty);
    expect(find.text('Coffee'), findsOneWidget); // text kept
  });
}
