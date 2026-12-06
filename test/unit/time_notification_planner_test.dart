import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/features/reminders/domain/recurrence_engine.dart';
import 'package:mapminder/features/reminders/domain/reminder.dart';
import 'package:mapminder/features/reminders/domain/repeat_rule.dart';
import 'package:mapminder/features/reminders/domain/time_notification_planner.dart';

final _created = DateTime(2026, 1, 1);

TimeReminderInput input(
  String entryId,
  DateTime start, {
  RepeatRule repeat = RepeatRule.none,
  bool enabled = true,
}) {
  return TimeReminderInput(
    reminder: Reminder(
      id: Reminder.idFor(entryId, ReminderType.time),
      ownerId: 'u',
      entryId: entryId,
      type: ReminderType.time,
      enabled: enabled,
      scheduledLocal: start,
      repeat: repeat,
      createdAt: _created,
      updatedAt: _created,
    ),
    title: 'Place $entryId',
    body: 'Body',
  );
}

void main() {
  final now = DateTime(2026, 11, 28, 12, 0);

  test('one-shot in the future is scheduled once, without native repeat', () {
    final plan = planTimeNotifications(
      inputs: [input('a', DateTime(2026, 12, 1, 9))],
      now: now,
      maxTotal: 60,
    );
    expect(plan, hasLength(1));
    expect(plan.single.when, DateTime(2026, 12, 1, 9));
    expect(plan.single.nativeRepeat, isNull);
  });

  test('one-shot in the past and disabled reminders are skipped', () {
    final plan = planTimeNotifications(
      inputs: [
        input('past', DateTime(2026, 11, 1, 9)),
        input('off', DateTime(2026, 12, 1, 9), enabled: false),
      ],
      now: now,
      maxTotal: 60,
    );
    expect(plan, isEmpty);
  });

  test('every day uses ONE native repeating notification', () {
    final plan = planTimeNotifications(
      inputs: [
        input('a', DateTime(2026, 11, 20, 9),
            repeat: const RepeatRule(unit: RepeatUnit.day)),
      ],
      now: now,
      maxTotal: 60,
    );
    expect(plan, hasLength(1));
    expect(plan.single.nativeRepeat, NativeRepeat.daily);
    expect(plan.single.when, DateTime(2026, 11, 29, 9)); // next 9:00 AM
  });

  test('weekly on three weekdays uses three native repeats', () {
    final plan = planTimeNotifications(
      inputs: [
        input('a', DateTime(2026, 11, 2, 18),
            repeat: const RepeatRule(
                unit: RepeatUnit.week,
                weekdays: {
                  DateTime.monday,
                  DateTime.wednesday,
                  DateTime.friday
                })),
      ],
      now: now, // Saturday 2026-11-28
      maxTotal: 60,
    );
    expect(plan, hasLength(3));
    expect(plan.every((p) => p.nativeRepeat == NativeRepeat.weekly), isTrue);
    expect(plan.map((p) => p.when.weekday).toSet(),
        {DateTime.monday, DateTime.wednesday, DateTime.friday});
  });

  test('every 2 days expands to explicit occurrences', () {
    final plan = planTimeNotifications(
      inputs: [
        input('a', DateTime(2026, 11, 29, 9),
            repeat: const RepeatRule(unit: RepeatUnit.day, interval: 2)),
      ],
      now: now,
      maxTotal: 60,
      perReminderWindow: 5,
    );
    expect(plan, hasLength(5));
    expect(plan.every((p) => p.nativeRepeat == null), isTrue);
    expect(plan.first.when, DateTime(2026, 11, 29, 9));
    expect(plan[1].when, DateTime(2026, 12, 1, 9));
  });

  test('cap keeps native repeats first, then the earliest explicit ones', () {
    final inputs = [
      input('daily', DateTime(2026, 11, 20, 9),
          repeat: const RepeatRule(unit: RepeatUnit.day)),
      input('every2', DateTime(2026, 11, 29, 9),
          repeat: const RepeatRule(unit: RepeatUnit.day, interval: 2)),
    ];
    final plan = planTimeNotifications(
        inputs: inputs, now: now, maxTotal: 4, perReminderWindow: 30);
    expect(plan, hasLength(4));
    expect(plan.first.nativeRepeat, NativeRepeat.daily);
    final explicit = plan.where((p) => p.nativeRepeat == null).toList();
    expect(explicit, hasLength(3));
    expect(explicit.first.when, DateTime(2026, 11, 29, 9));
  });

  test('never exceeds the iOS limit with many reminders', () {
    final inputs = [
      for (var i = 0; i < 40; i++)
        input('p$i', DateTime(2026, 12, 1 + (i % 20), 9),
            repeat: const RepeatRule(unit: RepeatUnit.day, interval: 2)),
    ];
    final plan = planTimeNotifications(
        inputs: inputs, now: now, maxTotal: kIosMaxScheduledNotifications);
    expect(plan.length, kIosMaxScheduledNotifications);
    expect(kIosMaxScheduledNotifications, lessThan(64));
  });
}
