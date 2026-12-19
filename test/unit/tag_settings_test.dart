import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/entries/domain/models/entry.dart';
import 'package:mapminder/features/tags/domain/tag_settings.dart';

void main() {
  const settings = TagSettings(
    customTags: ['Groceries'],
    colors: {'Shopping': 0xFF1E88E5},
  );

  test('built-in tags first, then custom ones', () {
    expect(settings.allTags, [...kDefaultTags, 'Groceries']);
  });

  test('chosen color wins, otherwise the default', () {
    expect(settings.colorFor('Shopping'), const Color(0xFF1E88E5));
    expect(settings.colorFor('Travel'), kDefaultTagColors['Travel']);
    expect(settings.colorFor('Groceries'), kTagPalette[0]);
    expect(settings.colorFor('Deleted tag'), kUnknownTagColor);
  });

  test('custom tag validation', () {
    expect(validateCustomTag('   ', settings), isNotNull);
    expect(validateCustomTag('a' * 21, settings), isNotNull);
    expect(validateCustomTag('a' * 20, settings), isNull);
    expect(validateCustomTag('shopping', settings), 'That tag already exists');
    expect(validateCustomTag(' groceries ', settings), 'That tag already exists');
    expect(validateCustomTag('Coffee', settings), isNull);
    expect(normalizeTagName('  Ice   cream '), 'Ice cream');
  });

  test('reads stored data and ignores bad values', () {
    final s = TagSettings.fromMap({
      'customTags': ['A', 3, 'B'],
      'tagColors': {'A': 0xFF000000, 'B': 'red'},
    });
    expect(s.customTags, ['A', 'B']);
    expect(s.colors, {'A': 0xFF000000});
    expect(TagSettings.fromMap(null).customTags, isEmpty);
  });
}
