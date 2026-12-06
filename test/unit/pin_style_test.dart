import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/entries/domain/models/entry.dart';
import 'package:mapminder/features/map/presentation/widgets/map_pin.dart';

Entry _entry(List<String> tags) => Entry(
      id: 'e1',
      ownerId: 'u1',
      title: 'Place',
      latitude: 1,
      longitude: 2,
      tags: tags,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  test('first known tag wins', () {
    final style = pinStyleFor(_entry(['Travel', 'Shopping']), false);
    expect(style.tag, 'Travel');
    expect(style.icon, Icons.flight);
  });

  test('unknown tags are skipped, then the first known tag is used', () {
    final style = pinStyleFor(_entry(['Mystery', 'Birding']), false);
    expect(style.tag, 'Birding');
    expect(style.icon, Icons.flutter_dash);
  });

  test('only unknown tags give the generic pin', () {
    final style = pinStyleFor(_entry(['Mystery']), false);
    expect(style.tag, isNull);
    expect(style.icon, Icons.place);
  });

  test('no tags give the generic pin', () {
    expect(pinStyleFor(_entry([]), false), const PinStyle());
  });

  test('badge follows the reminder flag', () {
    expect(pinStyleFor(_entry(['Personal']), true).hasReminderBadge, isTrue);
    expect(pinStyleFor(_entry(['Personal']), false).hasReminderBadge, isFalse);
    expect(pinStyleFor(_entry([]), true),
        const PinStyle(hasReminderBadge: true));
  });

  test('there are 14 distinct pin variants', () {
    expect(PinStyle.all.toSet().length, 14);
  });
}
