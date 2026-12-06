import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/reminders/domain/recurrence_engine.dart';
import 'package:mapminder/features/reminders/domain/repeat_rule.dart';

DateTime d(int y, int m, int day, [int h = 9, int min = 0]) =>
    DateTime(y, m, day, h, min);

List<DateTime> occ(DateTime start, RepeatRule rule, DateTime after,
        {int limit = 10}) =>
    RecurrenceEngine.occurrences(
        start: start, rule: rule, after: after, limit: limit);

void main() {
  group('does not repeat', () {
    test('future start yields exactly the start', () {
      expect(occ(d(2026, 12, 1), RepeatRule.none, d(2026, 11, 28)),
          [d(2026, 12, 1)]);
    });
    test('past start yields nothing', () {
      expect(occ(d(2026, 11, 1), RepeatRule.none, d(2026, 11, 28)), isEmpty);
    });
  });

  group('daily', () {
    const rule = RepeatRule(unit: RepeatUnit.day);
    test('every day', () {
      expect(occ(d(2026, 11, 28), rule, d(2026, 11, 28, 9, 0), limit: 3),
          [d(2026, 11, 29), d(2026, 11, 30), d(2026, 12, 1)]);
    });
    test('every 3 days', () {
      const r = RepeatRule(unit: RepeatUnit.day, interval: 3);
      expect(occ(d(2026, 11, 1), r, d(2026, 11, 1), limit: 3),
          [d(2026, 11, 4), d(2026, 11, 7), d(2026, 11, 10)]);
    });
    test('keeps wall-clock time across month and year boundaries', () {
      expect(occ(d(2026, 12, 30, 7, 30), rule, d(2026, 12, 30, 7, 30), limit: 3),
          [d(2026, 12, 31, 7, 30), d(2027, 1, 1, 7, 30), d(2027, 1, 2, 7, 30)]);
    });
  });

  group('weekly', () {
    test('same weekday as start when no weekdays are chosen', () {
      const rule = RepeatRule(unit: RepeatUnit.week);
      // 2026-11-28 is a Saturday.
      expect(occ(d(2026, 11, 28), rule, d(2026, 11, 28), limit: 2),
          [d(2026, 12, 5), d(2026, 12, 12)]);
    });

    test('several weekdays: Mon, Wed, Fri', () {
      const rule = RepeatRule(
          unit: RepeatUnit.week, weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday});
      // Start Mon 2026-11-30.
      expect(occ(d(2026, 11, 30), rule, d(2026, 11, 29), limit: 5), [
        d(2026, 11, 30),
        d(2026, 12, 2),
        d(2026, 12, 4),
        d(2026, 12, 7),
        d(2026, 12, 9),
      ]);
    });

    test('every 2 weeks never produces occurrences before the start', () {
      const rule = RepeatRule(
          unit: RepeatUnit.week,
          interval: 2,
          weekdays: {DateTime.monday, DateTime.friday});
      // Start Wed 2026-12-02: the Monday of that week is before the start.
      expect(occ(d(2026, 12, 2), rule, d(2026, 12, 1), limit: 4), [
        d(2026, 12, 4), // Fri of start week
        d(2026, 12, 14), // Mon, 2 weeks after start week's Monday
        d(2026, 12, 18),
        d(2026, 12, 28),
      ]);
    });
  });

  group('monthly', () {
    const rule = RepeatRule(unit: RepeatUnit.month);
    test('same day each month, across year end', () {
      expect(occ(d(2026, 11, 15), rule, d(2026, 11, 15), limit: 3),
          [d(2026, 12, 15), d(2027, 1, 15), d(2027, 2, 15)]);
    });
    test('day 31 clamps to the last day of shorter months', () {
      expect(occ(d(2027, 1, 31), rule, d(2027, 1, 31), limit: 3),
          [d(2027, 2, 28), d(2027, 3, 31), d(2027, 4, 30)]);
    });
    test('every 3 months', () {
      const r = RepeatRule(unit: RepeatUnit.month, interval: 3);
      expect(occ(d(2026, 11, 10), r, d(2026, 11, 10), limit: 2),
          [d(2027, 2, 10), d(2027, 5, 10)]);
    });
  });

  group('yearly', () {
    const rule = RepeatRule(unit: RepeatUnit.year);
    test('same date each year', () {
      expect(occ(d(2026, 3, 8), rule, d(2026, 3, 8), limit: 2),
          [d(2027, 3, 8), d(2028, 3, 8)]);
    });
    test('Feb 29 falls back to Feb 28 in non-leap years', () {
      expect(occ(d(2028, 2, 29), rule, d(2028, 2, 29), limit: 2),
          [d(2029, 2, 28), d(2030, 2, 28)]);
    });
  });

  group('end conditions', () {
    test('ends on a date (inclusive of that whole day)', () {
      final rule = RepeatRule(
          unit: RepeatUnit.day,
          endType: RepeatEnd.onDate,
          endDate: DateTime(2026, 12, 3));
      expect(occ(d(2026, 12, 1), rule, d(2026, 11, 30), limit: 10),
          [d(2026, 12, 1), d(2026, 12, 2), d(2026, 12, 3)]);
    });

    test('ends after N occurrences, counting from the first', () {
      const rule = RepeatRule(
          unit: RepeatUnit.day, endType: RepeatEnd.afterCount, endCount: 4);
      expect(occ(d(2026, 12, 1), rule, d(2026, 11, 30), limit: 10), [
        d(2026, 12, 1),
        d(2026, 12, 2),
        d(2026, 12, 3),
        d(2026, 12, 4),
      ]);
      // Already past the first two: only the remaining two are returned.
      expect(occ(d(2026, 12, 1), rule, d(2026, 12, 2, 12), limit: 10),
          [d(2026, 12, 3), d(2026, 12, 4)]);
    });

    test('count already exhausted yields nothing', () {
      const rule = RepeatRule(
          unit: RepeatUnit.day, endType: RepeatEnd.afterCount, endCount: 2);
      expect(occ(d(2026, 12, 1), rule, d(2026, 12, 20)), isEmpty);
    });
  });

  group('native repeat eligibility', () {
    test('simple endless rules qualify', () {
      expect(
          RecurrenceEngine.nativeRepeatFor(
              d(2026, 11, 28), const RepeatRule(unit: RepeatUnit.day)),
          NativeRepeat.daily);
      expect(
          RecurrenceEngine.nativeRepeatFor(
              d(2026, 11, 28), const RepeatRule(unit: RepeatUnit.week)),
          NativeRepeat.weekly);
      expect(
          RecurrenceEngine.nativeRepeatFor(
              d(2026, 11, 28), const RepeatRule(unit: RepeatUnit.month)),
          NativeRepeat.monthly);
      expect(
          RecurrenceEngine.nativeRepeatFor(
              d(2026, 11, 28), const RepeatRule(unit: RepeatUnit.year)),
          NativeRepeat.yearly);
    });

    test('anything else is expanded explicitly', () {
      expect(RecurrenceEngine.nativeRepeatFor(d(2026, 11, 28), RepeatRule.none),
          isNull);
      expect(
          RecurrenceEngine.nativeRepeatFor(d(2026, 11, 28),
              const RepeatRule(unit: RepeatUnit.day, interval: 2)),
          isNull);
      expect(
          RecurrenceEngine.nativeRepeatFor(
              d(2026, 11, 28),
              const RepeatRule(
                  unit: RepeatUnit.day,
                  endType: RepeatEnd.afterCount,
                  endCount: 5)),
          isNull);
      // Day 30 monthly and Feb 29 yearly are not guaranteed natively.
      expect(
          RecurrenceEngine.nativeRepeatFor(
              d(2026, 11, 30), const RepeatRule(unit: RepeatUnit.month)),
          isNull);
      expect(
          RecurrenceEngine.nativeRepeatFor(
              d(2028, 2, 29), const RepeatRule(unit: RepeatUnit.year)),
          isNull);
    });
  });

  group('RepeatRule', () {
    test('serialization round trip', () {
      final rule = RepeatRule(
        unit: RepeatUnit.week,
        interval: 2,
        weekdays: const {DateTime.monday, DateTime.friday},
        endType: RepeatEnd.onDate,
        endDate: DateTime(2027, 1, 31),
      );
      expect(RepeatRule.fromMap(rule.toMap()), rule);
    });

    test('invalid stored data falls back safely', () {
      expect(RepeatRule.fromMap(null), RepeatRule.none);
      expect(RepeatRule.fromMap({'unit': 'bogus', 'interval': 0}).repeats,
          isFalse);
    });

    test('descriptions', () {
      expect(RepeatRule.none.describe(), 'Does not repeat');
      expect(const RepeatRule(unit: RepeatUnit.day).describe(), 'Every day');
      expect(
          const RepeatRule(
                  unit: RepeatUnit.week,
                  interval: 2,
                  weekdays: {DateTime.monday, DateTime.wednesday})
              .describe(),
          'Every 2 weeks on Mon, Wed');
    });
  });
}
