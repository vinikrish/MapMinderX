import 'package:flutter/services.dart';

/// One spoken date/time reminder for [SpokenAlert.scheduleSpeech] (Android).
class ScheduledSpeech {
  const ScheduledSpeech({
    required this.id,
    required this.at,
    required this.text,
    required this.carAudioOnly,
    this.repeat,
  });

  /// Stable positive id, unique within one schedule.
  final int id;
  final DateTime at;
  final String text;

  /// Speak only if car or Bluetooth audio is connected at that moment.
  final bool carAudioOnly;

  /// 'daily', 'weekly', 'monthly', 'yearly' or null (once).
  final String? repeat;

  Map<String, Object?> toMap() => {
        'id': id,
        'at': at.millisecondsSinceEpoch,
        'anchor': at.millisecondsSinceEpoch,
        'text': text,
        'carOnly': carAudioOnly,
        if (repeat != null) 'repeat': repeat,
      };
}

/// Native speech for reminders. Works in background isolates too, because
/// the plugin is registered in every Flutter engine.
class SpokenAlert {
  const SpokenAlert();

  static const _channel = MethodChannel('com.mapminder/spoken_alert');

  /// True when audio can go to a car (Android Auto / CarPlay / car mode) or a
  /// Bluetooth or USB audio device.
  Future<bool> isCarOrBluetoothAudioConnected() async {
    final value = await _channel.invokeMethod<bool>('isCarAudioConnected');
    return value ?? false;
  }

  /// Speaks [text] like a navigation prompt: other audio is lowered (ducked)
  /// while speaking and restored afterwards. Completes when speech finished.
  /// Returns whether the system granted audio focus (Android Auto and car
  /// stereos need it to open their voice channel). Throws
  /// [PlatformException] if speech is unavailable or fails.
  Future<bool> speak(String text) async =>
      await _channel.invokeMethod<bool>('speak', {'text': text}) ?? false;

  /// Android: replaces all spoken date/time reminders. The phone wakes the
  /// app at each time and speaks the text, even if the app is closed.
  Future<void> scheduleSpeech(List<ScheduledSpeech> items) =>
      _channel.invokeMethod<int>('scheduleSpeech', {
        'items': [for (final i in items) i.toMap()],
      });

  /// Android: adds one spoken reminder without touching the others (test).
  Future<void> scheduleTestSpeech(ScheduledSpeech item) =>
      _channel.invokeMethod<void>('scheduleTestSpeech', {'item': item.toMap()});

  /// iOS: records [text] as a notification sound file and returns its name
  /// for the notification's `sound`, or null if not supported/failed.
  /// iOS cannot run app code at a scheduled time, so the speech itself is
  /// the notification sound.
  Future<String?> prepareSpeechSound(String text) =>
      _channel.invokeMethod<String>('prepareSpeechSound', {'text': text});

  /// iOS: name of an already recorded sound for [text], or null. Safe to
  /// call from a background isolate (does not record or play anything).
  Future<String?> existingSpeechSound(String text) =>
      _channel.invokeMethod<String>('existingSpeechSound', {'text': text});

  /// iOS: which voice is used and which better voices are installed (for
  /// the in-app test). Null on Android.
  Future<String?> voiceInfo() => _channel.invokeMethod<String>('voiceInfo');

  /// iOS: deletes recorded speech files except [keep].
  Future<void> deleteSpeechSounds({List<String> keep = const []}) =>
      _channel.invokeMethod<void>('deleteSpeechSounds', {'keep': keep});
}
