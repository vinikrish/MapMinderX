import 'package:flutter/foundation.dart';

import '../../../settings/domain/app_settings.dart';
import '../../domain/reminder.dart';
import '../../domain/repeat_rule.dart';

/// The radius preset closest to [meters].
double closestRadiusPreset(double meters) {
  var best = kRadiusPresetsMeters.first;
  for (final preset in kRadiusPresetsMeters) {
    if ((preset - meters).abs() < (best - meters).abs()) best = preset;
  }
  return best;
}

/// Tomorrow at 9:00 AM (wall-clock local time).
DateTime defaultReminderTime([DateTime? now]) {
  final base = now ?? DateTime.now();
  final tomorrow = base.add(const Duration(days: 1));
  return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9);
}

/// What the user has chosen in the form's Reminders section. Nothing is
/// stored until the place itself is saved.
class ReminderDraft extends ChangeNotifier {
  ReminderDraft({required double defaultRadiusMeters, DateTime? now})
      : radiusMeters = closestRadiusPreset(defaultRadiusMeters),
        scheduled = defaultReminderTime(now);

  /// True once the starting values are known (immediately for new places,
  /// after the reminders load when editing).
  bool seeded = false;
  bool locationTouched = false;
  bool timeTouched = false;

  bool locationOn = false;
  double radiusMeters;
  String? locationWarning;

  bool timeOn = false;
  DateTime scheduled;
  RepeatRule repeat = RepeatRule.none;
  String? timeWarning;

  /// Marks a brand-new place: both switches stay off.
  void seedNew() => seeded = true;

  /// Fills the draft from a place's saved reminders. Does nothing once the
  /// user has started editing.
  void seedFrom(Iterable<Reminder> reminders, String entryId) {
    if (seeded) return;
    seeded = true;
    for (final r in reminders) {
      if (r.entryId != entryId) continue;
      if (r.isLocation) {
        locationOn = r.enabled;
        if (r.radiusMeters != null) radiusMeters = r.radiusMeters!;
      } else if (r.isTime) {
        timeOn = r.enabled;
        if (r.scheduledLocal != null) scheduled = r.scheduledLocal!;
        repeat = r.repeat;
      }
    }
    notifyListeners();
  }

  void setLocationOn(bool value) {
    locationTouched = true;
    locationOn = value;
    if (!value) locationWarning = null;
    notifyListeners();
  }

  void setRadius(double meters) {
    locationTouched = true;
    radiusMeters = meters;
    notifyListeners();
  }

  void setLocationWarning(String? message) {
    locationWarning = message;
    notifyListeners();
  }

  void setTimeOn(bool value) {
    timeTouched = true;
    timeOn = value;
    if (!value) timeWarning = null;
    notifyListeners();
  }

  void setDate(DateTime date) {
    timeTouched = true;
    scheduled = DateTime(
        date.year, date.month, date.day, scheduled.hour, scheduled.minute);
    notifyListeners();
  }

  void setTime(int hour, int minute) {
    timeTouched = true;
    scheduled = DateTime(
        scheduled.year, scheduled.month, scheduled.day, hour, minute);
    notifyListeners();
  }

  void setRepeat(RepeatRule rule) {
    timeTouched = true;
    repeat = rule;
    notifyListeners();
  }

  void setTimeWarning(String? message) {
    timeWarning = message;
    notifyListeners();
  }

  /// Why the time reminder cannot be saved, or null when it is fine.
  String? timeError([DateTime? now]) {
    if (!timeOn) return null;
    if (!timeTouched && seeded) return null; // unchanged saved reminder
    if (!repeat.repeats && !scheduled.isAfter(now ?? DateTime.now())) {
      return 'Pick a time in the future';
    }
    return null;
  }
}
