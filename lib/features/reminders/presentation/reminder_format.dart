import 'package:flutter/material.dart';

import '../domain/recurrence_engine.dart';
import '../domain/reminder.dart';

/// "Mon, Jan 5, 2026" in the user's language.
String formatLocalDate(BuildContext context, DateTime value) {
  return MaterialLocalizations.of(context).formatMediumDate(value);
}

/// "9:00 AM" (or "09:00" when the phone uses a 24-hour clock).
String formatLocalTime(BuildContext context, DateTime value) {
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(value),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

/// Date and time together, e.g. "Mon, Jan 5, 2026 · 9:00 AM".
String formatLocalDateTime(BuildContext context, DateTime value) {
  return '${formatLocalDate(context, value)} · ${formatLocalTime(context, value)}';
}

/// Next time a time reminder will go off after [now], or null if it is over.
DateTime? nextOccurrenceOf(Reminder reminder, DateTime now) {
  final start = reminder.scheduledLocal;
  if (start == null) return null;
  final next = RecurrenceEngine.occurrences(
    start: start,
    rule: reminder.repeat,
    after: now,
    limit: 1,
  );
  return next.isEmpty ? null : next.first;
}
