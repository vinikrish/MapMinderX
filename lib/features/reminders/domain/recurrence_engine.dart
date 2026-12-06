import 'repeat_rule.dart';

/// Native repeating notification kinds that both Android and iOS can keep
/// alive indefinitely using a single scheduled slot.
enum NativeRepeat { daily, weekly, monthly, yearly }

/// Computes reminder occurrences from a [RepeatRule].
///
/// All values are WALL-CLOCK local times (a plain [DateTime] with no time zone
/// meaning). "9:00 AM" always stays 9:00 AM, including across daylight-saving
/// changes and when the device time zone changes. Converting a wall-clock time
/// to an absolute instant happens later, at scheduling time.
class RecurrenceEngine {
  const RecurrenceEngine._();

  /// Occurrences strictly after [after], ascending, at most [limit] of them.
  ///
  /// [start] is the first occurrence. End conditions are honoured; for
  /// [RepeatEnd.afterCount] the count includes occurrences before [after].
  static List<DateTime> occurrences({
    required DateTime start,
    required RepeatRule rule,
    required DateTime after,
    int limit = 50,
    int maxIterations = 20000,
  }) {
    final result = <DateTime>[];
    var produced = 0;
    var iterations = 0;

    for (final occurrence in _generate(start, rule)) {
      if (++iterations > maxIterations) break;

      if (rule.repeats) {
        if (rule.endType == RepeatEnd.afterCount) {
          final count = rule.endCount ?? 0;
          if (count > 0 && produced >= count) break;
        }
        if (rule.endType == RepeatEnd.onDate && rule.endDate != null) {
          final d = rule.endDate!;
          final endOfDay = DateTime(d.year, d.month, d.day, 23, 59, 59);
          if (occurrence.isAfter(endOfDay)) break;
        }
      }
      produced++;

      if (occurrence.isAfter(after)) {
        result.add(occurrence);
        if (result.length >= limit) break;
      }
    }
    return result;
  }

  /// Whether this rule can be scheduled as ONE native repeating notification.
  ///
  /// Only simple, endless, every-1-unit rules qualify. Day-of-month values
  /// that do not exist in every month (29-31) and Feb 29 are excluded because
  /// platform behaviour for the missing days is not guaranteed.
  static NativeRepeat? nativeRepeatFor(DateTime start, RepeatRule rule) {
    if (!rule.repeats) return null;
    if (rule.safeInterval != 1) return null;
    if (rule.endType != RepeatEnd.never) return null;
    switch (rule.unit) {
      case RepeatUnit.none:
        return null;
      case RepeatUnit.day:
        return NativeRepeat.daily;
      case RepeatUnit.week:
        return NativeRepeat.weekly;
      case RepeatUnit.month:
        return start.day <= 28 ? NativeRepeat.monthly : null;
      case RepeatUnit.year:
        return (start.month == 2 && start.day == 29)
            ? null
            : NativeRepeat.yearly;
    }
  }

  // ── generation ────────────────────────────────────────────────────────────

  static Iterable<DateTime> _generate(DateTime start, RepeatRule rule) sync* {
    final n = rule.safeInterval;
    switch (rule.unit) {
      case RepeatUnit.none:
        yield start;
      case RepeatUnit.day:
        for (var k = 0;; k++) {
          yield DateTime(start.year, start.month, start.day + k * n,
              start.hour, start.minute);
        }
      case RepeatUnit.week:
        final weekdays = rule.weekdays.isEmpty
            ? <int>[start.weekday]
            : (rule.weekdays.toList()..sort());
        // Monday of the week containing [start].
        final weekStart = DateTime(
            start.year, start.month, start.day - (start.weekday - 1));
        for (var k = 0;; k++) {
          for (final wd in weekdays) {
            final occurrence = DateTime(
              weekStart.year,
              weekStart.month,
              weekStart.day + k * n * 7 + (wd - 1),
              start.hour,
              start.minute,
            );
            if (occurrence.isBefore(start)) continue;
            yield occurrence;
          }
        }
      case RepeatUnit.month:
        for (var k = 0;; k++) {
          final index = (start.month - 1) + k * n;
          final year = start.year + index ~/ 12;
          final month = index % 12 + 1;
          final day = _min(start.day, _daysInMonth(year, month));
          yield DateTime(year, month, day, start.hour, start.minute);
        }
      case RepeatUnit.year:
        for (var k = 0;; k++) {
          final year = start.year + k * n;
          final day = _min(start.day, _daysInMonth(year, start.month));
          yield DateTime(year, start.month, day, start.hour, start.minute);
        }
    }
  }

  static int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  static int _min(int a, int b) => a < b ? a : b;
}
