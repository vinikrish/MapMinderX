import '../../../core/notifications/alert_style.dart';
import '../../../core/notifications/spoken_reminders.dart';
import '../../../core/units/distance_unit.dart';

/// Default reminder radius: half a mile (stored in meters).
const double kDefaultRadiusMeters = 0.5 * kMetersPerMile;

/// Radius choices offered for a location reminder, in meters:
/// 100 m, 500 m, 0.5 mile, 1 mile, 5 miles.
const List<double> kRadiusPresetsMeters = [
  100,
  500,
  0.5 * kMetersPerMile,
  1 * kMetersPerMile,
  5 * kMetersPerMile,
];

/// Default time before the same location reminder may fire again.
const int kDefaultCooldownMinutes = 30;

/// Cooldown choices offered in Settings, in minutes.
const List<int> kCooldownPresetsMinutes = [30, 60, 180, 360, 720, 1440];

/// User-configurable preferences. Immutable.
class AppSettings {
  const AppSettings({
    this.distanceUnit = DistanceUnit.miles,
    this.defaultRadiusMeters = kDefaultRadiusMeters,
    this.cooldownMinutes = kDefaultCooldownMinutes,
    this.alertStyle = AlertStyle.attention,
    this.speakMode = SpeakMode.carAudioOnly,
    this.spokenContent = SpokenContent.notificationText,
    this.speakTimeReminders = true,
    this.speakAsCall = true,
  });

  final DistanceUnit distanceUnit;
  final double defaultRadiusMeters;
  final int cooldownMinutes;
  final AlertStyle alertStyle;
  final SpeakMode speakMode;
  final SpokenContent spokenContent;

  /// Also speak date/time reminders (when speaking is not off).
  final bool speakTimeReminders;

  /// Android: speak over the car's Bluetooth call channel (no Android Auto).
  final bool speakAsCall;

  Duration get cooldown => Duration(minutes: cooldownMinutes);

  AppSettings copyWith({
    DistanceUnit? distanceUnit,
    double? defaultRadiusMeters,
    int? cooldownMinutes,
    AlertStyle? alertStyle,
    SpeakMode? speakMode,
    SpokenContent? spokenContent,
    bool? speakTimeReminders,
    bool? speakAsCall,
  }) {
    return AppSettings(
      distanceUnit: distanceUnit ?? this.distanceUnit,
      defaultRadiusMeters: defaultRadiusMeters ?? this.defaultRadiusMeters,
      cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
      alertStyle: alertStyle ?? this.alertStyle,
      speakMode: speakMode ?? this.speakMode,
      spokenContent: spokenContent ?? this.spokenContent,
      speakTimeReminders: speakTimeReminders ?? this.speakTimeReminders,
      speakAsCall: speakAsCall ?? this.speakAsCall,
    );
  }

  /// "30 minutes", "1 hour", "6 hours", "1 day".
  static String describeCooldown(int minutes) {
    if (minutes % 1440 == 0) {
      final days = minutes ~/ 1440;
      return days == 1 ? '1 day' : '$days days';
    }
    if (minutes % 60 == 0) {
      final hours = minutes ~/ 60;
      return hours == 1 ? '1 hour' : '$hours hours';
    }
    return '$minutes minutes';
  }
}
