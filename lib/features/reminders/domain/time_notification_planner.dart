import 'recurrence_engine.dart';
import 'reminder.dart';

/// iOS keeps at most 64 pending local notifications per app. We stay below it.
const int kIosMaxScheduledNotifications = 60;

/// Android has no comparable low cap; keep a generous but bounded number.
const int kAndroidMaxScheduledNotifications = 400;

/// A time reminder together with the text to show.
class TimeReminderInput {
  const TimeReminderInput({
    required this.reminder,
    required this.title,
    required this.body,
  });

  final Reminder reminder;
  final String title;
  final String body;
}

/// One concrete notification to schedule with the OS.
class PlannedNotification {
  const PlannedNotification({
    required this.reminderId,
    required this.entryId,
    required this.title,
    required this.body,
    required this.when,
    this.nativeRepeat,
  });

  final String reminderId;
  final String entryId;
  final String title;
  final String body;

  /// Wall-clock local time of this (first) occurrence.
  final DateTime when;

  /// Non-null: the OS repeats this notification forever on its own
  /// (a single slot, no refills needed). Null: fires once.
  final NativeRepeat? nativeRepeat;
}

/// Decides exactly which notifications to hand to the OS.
///
/// * Simple endless repeats ("every day", "every week", ...) use one native
///   repeating notification each. They never run out and need no refills.
/// * Everything else (every N units, end date, end after N times, one-shot)
///   is expanded into explicit upcoming occurrences, up to
///   [perReminderWindow] each and within [horizon].
/// * The total is capped at [maxTotal]; native repeats are kept first, then
///   the earliest explicit occurrences.
///
/// Explicit occurrences are refilled whenever the app is opened or any
/// reminder changes, so complex repeats need the app to be opened at least
/// once per window (roughly a month for daily-style rules).
List<PlannedNotification> planTimeNotifications({
  required List<TimeReminderInput> inputs,
  required DateTime now,
  required int maxTotal,
  int perReminderWindow = 30,
  Duration horizon = const Duration(days: 366),
}) {
  final natives = <PlannedNotification>[];
  final explicit = <PlannedNotification>[];
  final limitDate = now.add(horizon);

  for (final input in inputs) {
    final reminder = input.reminder;
    if (!reminder.enabled || !reminder.isTime) continue;
    final start = reminder.scheduledLocal;
    if (start == null) continue;

    final native = RecurrenceEngine.nativeRepeatFor(start, reminder.repeat);

    PlannedNotification make(DateTime when, {NativeRepeat? repeat}) {
      return PlannedNotification(
        reminderId: reminder.id,
        entryId: reminder.entryId,
        title: input.title,
        body: input.body,
        when: when,
        nativeRepeat: repeat,
      );
    }

    if (native != null) {
      // Weekly rules with several weekdays need one native repeat per weekday.
      final count = native == NativeRepeat.weekly
          ? (reminder.repeat.weekdays.isEmpty
              ? 1
              : reminder.repeat.weekdays.length)
          : 1;
      final firsts = RecurrenceEngine.occurrences(
        start: start,
        rule: reminder.repeat,
        after: now,
        limit: count,
      );
      for (final first in firsts) {
        natives.add(make(first, repeat: native));
      }
    } else {
      final upcoming = RecurrenceEngine.occurrences(
        start: start,
        rule: reminder.repeat,
        after: now,
        limit: perReminderWindow,
      );
      for (final when in upcoming) {
        if (when.isAfter(limitDate)) break;
        explicit.add(make(when));
      }
    }
  }

  natives.sort((a, b) => a.when.compareTo(b.when));
  explicit.sort((a, b) => a.when.compareTo(b.when));

  final result = <PlannedNotification>[...natives.take(maxTotal)];
  final room = maxTotal - result.length;
  if (room > 0) result.addAll(explicit.take(room));
  return result;
}
