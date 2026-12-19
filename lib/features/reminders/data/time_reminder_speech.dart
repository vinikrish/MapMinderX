import 'package:flutter/foundation.dart';
import 'package:spoken_alert/spoken_alert.dart';

import '../../../core/notifications/spoken_reminders.dart';
import '../domain/time_notification_planner.dart';

/// Android allows ~500 alarms per app; notifications already use some, so
/// spoken date/time reminders are limited to the next ones. They are refilled
/// whenever the app syncs, like the notifications.
const int kMaxSpokenTimeReminders = 50;

/// The speech starts this long after the notification, so the chime and the
/// voice do not overlap.
const Duration kSpeechDelayAfterNotification = Duration(seconds: 3);

/// Android: the spoken reminders to schedule for [planned].
List<ScheduledSpeech> buildScheduledSpeech({
  required List<PlannedNotification> planned,
  required SpeakMode mode,
  required SpokenContent content,
  required DateTime now,
  bool asCall = false,
}) {
  if (mode == SpeakMode.off) return const [];
  final upcoming = planned.where((p) => p.when.isAfter(now)).toList()
    ..sort((a, b) => a.when.compareTo(b.when));
  final result = <ScheduledSpeech>[];
  for (final p in upcoming.take(kMaxSpokenTimeReminders)) {
    result.add(ScheduledSpeech(
      id: result.length + 1,
      at: p.when.add(kSpeechDelayAfterNotification),
      text: spokenTimeReminderText(title: p.title, body: p.body, content: content),
      carAudioOnly: mode == SpeakMode.carAudioOnly,
      repeat: p.nativeRepeat?.name,
      asCall: asCall,
    ));
  }
  return result;
}

/// Sets up spoken reminders on this platform. Returns, for iOS, the
/// recorded sound to use per date/time reminder id (empty on Android or when
/// off).
///
/// iOS also records [iosLocationTexts] (the sentences for place reminders):
/// iOS does not let an app woken in the background by a location event start
/// audio ("Cannot start playing"), so a place reminder plays its recording as
/// the notification sound instead. Recordings no longer needed are deleted.
Future<Map<String, String>> applyTimeReminderSpeech({
  required List<PlannedNotification> planned,
  required bool enabled,
  required SpeakMode mode,
  required SpokenContent content,
  required DateTime now,
  List<String> iosLocationTexts = const [],
  bool asCall = false,
  SpokenAlert plugin = const SpokenAlert(),
}) async {
  final on = enabled && mode != SpeakMode.off;
  if (defaultTargetPlatform == TargetPlatform.android) {
    await plugin.scheduleSpeech(on
        ? buildScheduledSpeech(
            planned: planned,
            mode: mode,
            content: content,
            now: now,
            asCall: asCall)
        : const []);
    return const {};
  }
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    if (mode == SpeakMode.off) {
      await plugin.deleteSpeechSounds();
      return const {};
    }
    final keep = <String>{};
    for (final text in iosLocationTexts.toSet()) {
      final name = await plugin.prepareSpeechSound(text);
      if (name != null) keep.add(name);
    }
    final sounds = <String, String>{};
    if (on) {
      for (final p in planned) {
        if (sounds.containsKey(p.reminderId)) continue;
        final name = await plugin.prepareSpeechSound(spokenTimeReminderText(
            title: p.title, body: p.body, content: content));
        if (name != null) sounds[p.reminderId] = name;
      }
    }
    keep.addAll(sounds.values);
    await plugin.deleteSpeechSounds(keep: keep.toList());
    return sounds;
  }
  return const {};
}

/// Removes every spoken date/time reminder (sign-out).
Future<void> clearTimeReminderSpeech(
    {SpokenAlert plugin = const SpokenAlert()}) async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    await plugin.scheduleSpeech(const []);
  } else if (defaultTargetPlatform == TargetPlatform.iOS) {
    await plugin.deleteSpeechSounds();
  }
}

/// Id of the in-app test (Reminder readiness); real ones start at 1.
const int kTestSpeechId = 999999;

/// Reminder readiness test: a spoken date/time reminder [delay] from now,
/// following the current settings. Returns the iOS sound name, if any.
Future<String?> scheduleTestTimeReminderSpeech({
  required Duration delay,
  required bool enabled,
  required SpeakMode mode,
  required SpokenContent content,
  bool asCall = false,
  SpokenAlert plugin = const SpokenAlert(),
}) async {
  if (!enabled || mode == SpeakMode.off) return null;
  final text = spokenTimeReminderText(
      title: 'Test reminder', body: 'This is how a date and time reminder sounds.',
      content: content);
  if (defaultTargetPlatform == TargetPlatform.android) {
    await plugin.scheduleTestSpeech(ScheduledSpeech(
      id: kTestSpeechId,
      at: DateTime.now().add(delay + kSpeechDelayAfterNotification),
      text: text,
      carAudioOnly: mode == SpeakMode.carAudioOnly,
      asCall: asCall,
    ));
    return null;
  }
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return plugin.prepareSpeechSound(text);
  }
  return null;
}
