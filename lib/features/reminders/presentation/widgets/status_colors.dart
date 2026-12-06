import 'package:flutter/material.dart';

/// Green / amber / red used for status banners and icons. Picks lighter
/// shades in dark mode so text stays readable.
class StatusColors {
  const StatusColors._(this.success, this.warning, this.error);

  final Color success;
  final Color warning;
  final Color error;

  static StatusColors of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark
        ? const StatusColors._(
            Color(0xFF81C784),
            Color(0xFFFFB74D),
            Color(0xFFEF9A9A),
          )
        : const StatusColors._(
            Color(0xFF2E7D32),
            Color(0xFFB26A00),
            Color(0xFFC62828),
          );
  }
}
