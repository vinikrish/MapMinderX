import 'package:flutter/material.dart';

import '../../entries/domain/models/entry.dart';

/// Max length of a custom tag name.
const int kCustomTagMaxChars = 20;

/// Colors the user can pick for a tag.
const List<Color> kTagPalette = [
  Color(0xFF1E88E5), // blue
  Color(0xFF26A69A), // teal
  Color(0xFF43A047), // green
  Color(0xFF7CB342), // light green
  Color(0xFFFDD835), // yellow
  Color(0xFFFB8C00), // orange
  Color(0xFFE53935), // red
  Color(0xFFD81B60), // pink
  Color(0xFF8E24AA), // purple
  Color(0xFF5E35B1), // deep purple
  Color(0xFF6D4C41), // brown
  Color(0xFF546E7A), // blue grey
];

/// Starting colors for the built-in tags.
const Map<String, Color> kDefaultTagColors = {
  'Shopping': Color(0xFFFB8C00),
  'Birding': Color(0xFF43A047),
  'Photography': Color(0xFF8E24AA),
  'Travel': Color(0xFF1E88E5),
  'Personal': Color(0xFFD81B60),
  'Other': Color(0xFF546E7A),
};

/// Color for a tag that has none (e.g. a deleted custom tag still on a place).
const Color kUnknownTagColor = Color(0xFF9E9E9E);

/// The user's tag preferences, stored in their account (synced to devices).
class TagSettings {
  const TagSettings({this.customTags = const [], this.colors = const {}});

  /// Custom tags, in the order they were added.
  final List<String> customTags;

  /// Chosen colors (ARGB) by tag name. Missing: default color.
  final Map<String, int> colors;

  /// Built-in tags first, then custom tags.
  List<String> get allTags => [...kDefaultTags, ...customTags];

  bool isCustom(String tag) => customTags.contains(tag);

  Color colorFor(String tag) {
    final chosen = colors[tag];
    if (chosen != null) return Color(chosen);
    return kDefaultTagColors[tag] ??
        (customTags.contains(tag) ? kTagPalette[0] : kUnknownTagColor);
  }

  factory TagSettings.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const TagSettings();
    final custom = (data['customTags'] as List<dynamic>?)
            ?.whereType<String>()
            .toList() ??
        const <String>[];
    final raw = data['tagColors'] as Map<String, dynamic>?;
    final colors = <String, int>{
      if (raw != null)
        for (final e in raw.entries)
          if (e.value is int) e.key: e.value as int,
    };
    return TagSettings(customTags: custom, colors: colors);
  }
}

/// Cleans a typed custom tag name: trims and collapses spaces.
String normalizeTagName(String raw) =>
    raw.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Error message for a custom tag name, or null if it can be added.
String? validateCustomTag(String raw, TagSettings settings) {
  final name = normalizeTagName(raw);
  if (name.isEmpty) return 'Type a tag name';
  if (name.length > kCustomTagMaxChars) {
    return 'At most $kCustomTagMaxChars characters';
  }
  final lower = name.toLowerCase();
  if (settings.allTags.any((t) => t.toLowerCase() == lower)) {
    return 'That tag already exists';
  }
  return null;
}

/// Black or white text, whichever reads better on [background].
Color onTagColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black87;
