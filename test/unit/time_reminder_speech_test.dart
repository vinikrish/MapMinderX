import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/notifications/spoken_reminders.dart';
import 'package:mapminder/features/reminders/data/time_reminder_speech.dart';
import 'package:mapminder/features/reminders/domain/recurrence_engine.dart';
import 'package:mapminder/features/reminders/domain/time_notification_planner.dart';

PlannedNotification _p(String id, DateTime when, {NativeRepeat? repeat}) =>
    PlannedNotification(
      reminderId: id,
      entryId: 'e$id',
      title: 'Dentist',
      body: 'Bring insurance card',
      when: when,
      nativeRepeat: repeat,
    );

void main() {
  final now = DateTime(2026, 12, 5, 12);

  test('spoken text for date/time reminders', () {
    expect(
        spokenTimeReminderText(
            title: 'Dentist', body: 'Bring card', content: SpokenContent.notificationText),
        'Map Minder reminder. Dentist. Bring card.');
    expect(
        spokenTimeReminderText(
            title: 'Dentist', body: 'Bring card', content: SpokenContent.placeNameOnly),
        'Map Minder reminder for Dentist.');
  });

  test('off schedules nothing', () {
    expect(
        buildScheduledSpeech(
            planned: [_p('1', now.add(const Duration(hours: 1)))],
            mode: SpeakMode.off,
            content: SpokenContent.notificationText,
            now: now),
        isEmpty);
  });

  test('earliest first, delayed after the chime, past skipped, capped', () {
    final planned = [
      _p('late', now.add(const Duration(days: 2))),
      _p('past', now.subtract(const Duration(minutes: 1))),
      _p('soon', now.add(const Duration(hours: 1)), repeat: NativeRepeat.daily),
      for (var i = 0; i < 60; i++) _p('x$i', now.add(Duration(days: 3 + i))),
    ];
    final items = buildScheduledSpeech(
        planned: planned,
        mode: SpeakMode.carAudioOnly,
        content: SpokenContent.notificationText,
        now: now);
    expect(items, hasLength(kMaxSpokenTimeReminders));
    expect(items.first.at, now.add(const Duration(hours: 1, seconds: 3)));
    expect(items.first.repeat, 'daily');
    expect(items.first.carAudioOnly, isTrue);
    expect(items[1].repeat, isNull);
    expect(items.map((i) => i.id).toSet(), hasLength(items.length));
    expect(items.every((i) => i.id > 0 && i.id != kTestSpeechId), isTrue);
  });

  test('phone-call option is off unless chosen, and passed through', () {
    final p = [_p('1', now.add(const Duration(hours: 1)))];
    final off = buildScheduledSpeech(
        planned: p, mode: SpeakMode.always, content: SpokenContent.notificationText, now: now);
    expect(off.single.asCall, isFalse);
    expect(off.single.toMap()['asCall'], false);
    final on = buildScheduledSpeech(
        planned: p,
        mode: SpeakMode.always,
        content: SpokenContent.notificationText,
        now: now,
        asCall: true);
    expect(on.single.toMap()['asCall'], true);
  });
}
