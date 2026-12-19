import 'package:shared_preferences/shared_preferences.dart';
import 'package:spoken_alert/spoken_alert.dart';

/// When a location reminder is also spoken aloud. Chosen in Settings.
///
/// Android Auto mutes ordinary notification sounds and only shows messaging
/// apps on the car screen; CarPlay works the same way. Speech plays through
/// the car speakers in both, like a navigation voice prompt.
enum SpeakMode {
  off('Off', 'Only the notification. Nothing is spoken.'),
  carAudioOnly(
    'Only when connected to car or Bluetooth audio (recommended)',
    'Speaks through the car speakers with Android Auto, CarPlay, a Bluetooth '
        'car stereo, or USB. Silent otherwise. Bluetooth headphones count too.',
  ),
  always('Always', 'Speaks every location reminder, also through the phone speaker.');

  const SpeakMode(this.label, this.description);
  final String label;
  final String description;

  static SpeakMode fromName(String? name) {
    for (final m in SpeakMode.values) {
      if (m.name == name) return m;
    }
    return SpeakMode.carAudioOnly;
  }
}

/// What is spoken. Chosen in Settings.
enum SpokenContent {
  notificationText(
    'Same as the notification (recommended)',
    'Reads the title and the note shown in the notification.',
  ),
  placeNameOnly(
    'Place name only',
    'Keeps your note private from passengers.',
  );

  const SpokenContent(this.label, this.description);
  final String label;
  final String description;

  static SpokenContent fromName(String? name) {
    for (final c in SpokenContent.values) {
      if (c.name == name) return c;
    }
    return SpokenContent.notificationText;
  }
}

/// Shared-preferences keys, read by the background geofence handler too.
const String kSpeakModePrefsKey = 'settings.speakMode';
const String kSpokenContentPrefsKey = 'settings.spokenContent';
const String kSpeakTimeRemindersPrefsKey = 'settings.speakTimeReminders';

/// Android: play speech as a Bluetooth phone call in cars without Android
/// Auto (like Google Maps' "Play voice as phone call").
const String kSpeakAsCallPrefsKey = 'settings.speakAsCall';

/// Default for [kSpeakAsCallPrefsKey]: Android Auto first, otherwise the car's
/// Bluetooth as a phone call, otherwise Bluetooth audio / the speaker.
const bool kDefaultSpeakAsCall = true;

/// Suffix added to a route when Android Auto was connected (diagnostics).
const String kRouteAndroidAutoSuffix = '+aa';

/// Readable name of a speech route, for the activity log.
String describeSpeechRoute(String route) {
  if (route.endsWith(kRouteAndroidAutoSuffix)) {
    final base = route.substring(
        0, route.length - kRouteAndroidAutoSuffix.length);
    return '${describeSpeechRoute(base)}, Android Auto connected';
  }
  switch (route) {
    case 'android_auto':
      return 'Android Auto';
    case 'bluetooth_call':
      return 'car Bluetooth (as a phone call)';
    case 'bluetooth':
      return 'Bluetooth audio';
    case 'carplay':
      return 'CarPlay';
    case 'headphones':
      return 'headphones';
    case 'speaker':
      return 'the phone speaker';
    default:
      return 'unknown output';
  }
}

/// The sentence to speak for a date/time reminder.
String spokenTimeReminderText({
  required String title,
  required String body,
  required SpokenContent content,
}) {
  final name = title.trim().isEmpty ? 'a saved place' : title.trim();
  switch (content) {
    case SpokenContent.placeNameOnly:
      return 'Map Minder reminder for ${_strip(name)}.';
    case SpokenContent.notificationText:
      final note = body.trim();
      final first = 'Map Minder reminder. ${_sentence(name)}';
      return note.isEmpty ? first : '$first ${_sentence(note)}';
  }
}

/// The sentence to speak for a reminder with [title] and [body].
String spokenReminderText({
  required String title,
  required String body,
  required SpokenContent content,
}) {
  final place = _sentence(title.trim().isEmpty ? 'a saved place' : title.trim());
  switch (content) {
    case SpokenContent.placeNameOnly:
      return "Map Minder. You're near ${_strip(place)}.";
    case SpokenContent.notificationText:
      final note = body.trim();
      return note.isEmpty ? 'Map Minder. $place' : 'Map Minder. $place ${_sentence(note)}';
  }
}

String _strip(String s) => s.replaceFirst(RegExp(r'[.!?]+$'), '');
String _sentence(String s) => RegExp(r'[.!?]$').hasMatch(s) ? s : '$s.';

/// Result of trying to speak a reminder.
enum SpeakOutcome {
  spoken,

  /// Spoken, but the system refused audio focus: music was not lowered and
  /// Android Auto / car stereos may not have played it.
  spokenWithoutFocus,
  off,
  noCarAudio,
  failed,
}

/// Native operations used by [ReminderSpeaker]; replaceable in tests.
abstract class SpeechPort {
  Future<bool> isCarOrBluetoothAudioConnected();

  /// Speaks; reports whether audio focus was granted and where it played.
  Future<SpeakResult> speak(String text, {bool asCall = false});
}

class NativeSpeechPort implements SpeechPort {
  const NativeSpeechPort();
  static const _plugin = SpokenAlert();
  @override
  Future<bool> isCarOrBluetoothAudioConnected() =>
      _plugin.isCarOrBluetoothAudioConnected();
  @override
  Future<SpeakResult> speak(String text, {bool asCall = false}) =>
      _plugin.speakWithRoute(text, asCall: asCall);
}

/// Decides whether to speak and speaks.
class ReminderSpeaker {
  ReminderSpeaker({SpeechPort? port}) : _port = port ?? const NativeSpeechPort();
  final SpeechPort _port;

  /// Never throws; false if the check fails.
  Future<bool> isCarOrBluetoothAudioConnected() async {
    try {
      return await _port.isCarOrBluetoothAudioConnected();
    } catch (_) {
      return false;
    }
  }

  /// Never throws. [onError] receives a description of a failure.
  Future<SpeakOutcome> speakReminder({
    required String title,
    required String body,
    required SpeakMode mode,
    required SpokenContent content,
    bool asCall = false,
    void Function(String error)? onError,
    void Function(String route)? onRoute,
  }) async {
    if (mode == SpeakMode.off) return SpeakOutcome.off;
    try {
      if (mode == SpeakMode.carAudioOnly &&
          !await _port.isCarOrBluetoothAudioConnected()) {
        return SpeakOutcome.noCarAudio;
      }
      final r = await _port.speak(
          spokenReminderText(title: title, body: body, content: content),
          asCall: asCall);
      onRoute?.call(r.androidAuto && r.route != 'android_auto'
          ? '${r.route}$kRouteAndroidAutoSuffix'
          : r.route);
      return r.focusGranted
          ? SpeakOutcome.spoken
          : SpeakOutcome.spokenWithoutFocus;
    } catch (e) {
      onError?.call('$e');
      return SpeakOutcome.failed;
    }
  }
}

/// Reads the speech settings (for the background isolate).
({SpeakMode mode, SpokenContent content, bool asCall}) readSpeechSettings(
    SharedPreferences prefs) {
  return (
    mode: SpeakMode.fromName(prefs.getString(kSpeakModePrefsKey)),
    content: SpokenContent.fromName(prefs.getString(kSpokenContentPrefsKey)),
    asCall: prefs.getBool(kSpeakAsCallPrefsKey) ?? kDefaultSpeakAsCall,
  );
}
