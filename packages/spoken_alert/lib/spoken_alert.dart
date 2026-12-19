import 'package:flutter/services.dart';

/// One spoken date/time reminder for [SpokenAlert.scheduleSpeech] (Android).
class ScheduledSpeech {
  const ScheduledSpeech({
    required this.id,
    required this.at,
    required this.text,
    required this.carAudioOnly,
    this.repeat,
    this.asCall = false,
  });

  /// Stable positive id, unique within one schedule.
  final int id;
  final DateTime at;
  final String text;

  /// Speak only if car or Bluetooth audio is connected at that moment.
  final bool carAudioOnly;

  /// 'daily', 'weekly', 'monthly', 'yearly' or null (once).
  final String? repeat;

  /// Android: speak over the car's Bluetooth call channel (no Android Auto).
  final bool asCall;

  Map<String, Object?> toMap() => {
        'id': id,
        'at': at.millisecondsSinceEpoch,
        'anchor': at.millisecondsSinceEpoch,
        'text': text,
        'carOnly': carAudioOnly,
        'asCall': asCall,
        if (repeat != null) 'repeat': repeat,
      };
}

/// Outcome of one spoken reminder.
class SpeakResult {
  const SpeakResult({
    required this.focusGranted,
    required this.route,
    this.androidAuto = false,
  });

  final bool focusGranted;

  /// Android: Android Auto was projecting to a car when speaking (diagnostics).
  final bool androidAuto;

  /// "android_auto", "bluetooth_call", "bluetooth", "speaker", "carplay",
  /// "headphones" or "unknown".
  final String route;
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
  ///
  /// Android, [asCall]: when a Bluetooth car is connected without Android
  /// Auto, play over its call channel so it interrupts radio or music.
  Future<bool> speak(String text, {bool asCall = false}) async =>
      (await speakWithRoute(text, asCall: asCall)).focusGranted;

  /// Like [speak], and also reports where the audio went.
  Future<SpeakResult> speakWithRoute(String text, {bool asCall = false}) async {
    final r = await _channel.invokeMethod<Object?>(
        'speak', {'text': text, 'asCall': asCall});
    if (r is Map) {
      return SpeakResult(
        focusGranted: r['focus'] == true,
        route: r['route'] as String? ?? 'unknown',
        androidAuto: r['androidAuto'] == true,
      );
    }
    return SpeakResult(focusGranted: r == true, route: 'unknown');
  }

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

  /// iOS: the small places followed with precise GPS near arrival.
  Future<void> setPrecisePlaces(List<Map<String, Object?>> places) =>
      _channel.invokeMethod<Object?>('setPrecisePlaces', {'places': places});

  /// iOS: starts (or extends) precise tracking; returns whether it runs.
  Future<bool> startPreciseTracking() async =>
      await _channel.invokeMethod<bool>('startPreciseTracking') ?? false;

  /// iOS: reminders posted by precise tracking since the last call.
  Future<List<Map<String, String>>> takePreciseFires() async {
    final r = await _channel.invokeMethod<List<Object?>>('takePreciseFires');
    return [
      for (final e in r ?? const [])
        if (e is Map) {for (final kv in e.entries) '${kv.key}': '${kv.value}'},
    ];
  }

  /// Android: speaks four numbered test sentences, each with a different
  /// kind of audio (navigation, assistant, media, phone call), to find out
  /// which ones the car plays with Android Auto. Null on iOS.
  Future<CarAudioTestResult?> carAudioTest() async {
    final r = await _channel.invokeMethod<Object?>('carAudioTest');
    if (r is! Map) return null;
    return CarAudioTestResult(
      androidAuto: r['androidAuto'] == true,
      outputs: '${r['outputs'] ?? ''}',
      steps: [
        for (final e in (r['results'] as List?) ?? const [])
          if (e is Map)
            CarAudioTestStep(
              number: (e['n'] as num?)?.toInt() ?? 0,
              kind: '${e['kind'] ?? ''}',
              focusGranted: e['focus'] == true,
              route: '${e['route'] ?? 'unknown'}',
              error: e['error'] as String?,
            ),
      ],
    );
  }

  /// Notes from native background work since the last call (Android: the
  /// background check; iOS: background relaunches), for the activity log.
  Future<List<({DateTime at, String text})>> takeBackgroundNotes() async {
    final r = await _channel.invokeMethod<List<Object?>>('takeBackgroundNotes');
    return [
      for (final e in r ?? const [])
        if (e is Map)
          (
            at: DateTime.fromMillisecondsSinceEpoch(
                int.tryParse('${e['atMs']}') ?? 0),
            text: '${e['text'] ?? ''}',
          ),
    ];
  }

  /// Android: state of the background check and the battery setting.
  /// Null on iOS.
  Future<BackgroundStatus?> backgroundStatus() async {
    final r = await _channel.invokeMethod<Object?>('backgroundStatus');
    if (r is! Map) return null;
    final last = (r['lastCheckMs'] as num?)?.toInt();
    return BackgroundStatus(
      lastCheck:
          last == null ? null : DateTime.fromMillisecondsSinceEpoch(last),
      lastResult: r['lastResult'] as String?,
      lastCount: (r['lastCount'] as num?)?.toInt() ?? 0,
      batteryUnrestricted: r['batteryUnrestricted'] == true,
    );
  }

  /// Android: opens the app's system settings page (battery usage is there).
  Future<bool> openAppBatterySettings() async =>
      await _channel.invokeMethod<bool>('openAppBatterySettings') ?? false;

  /// Opens the system share sheet (email, messages, ...) with [text].
  Future<bool> shareText(String text, {String subject = ''}) async =>
      await _channel.invokeMethod<bool>(
          'shareText', {'text': text, 'subject': subject}) ??
      false;

  /// iOS: length of a recorded sound in milliseconds, or null.
  Future<int?> soundDurationMs(String name) =>
      _channel.invokeMethod<int>('soundDurationMs', {'name': name});

  /// iOS: deletes recorded speech files except [keep].
  Future<void> deleteSpeechSounds({List<String> keep = const []}) =>
      _channel.invokeMethod<void>('deleteSpeechSounds', {'keep': keep});
}

/// One sentence of [SpokenAlert.carAudioTest].
class CarAudioTestStep {
  const CarAudioTestStep({
    required this.number,
    required this.kind,
    required this.focusGranted,
    required this.route,
    this.error,
  });

  final int number;
  final String kind;
  final bool focusGranted;
  final String route;
  final String? error;
}

class CarAudioTestResult {
  const CarAudioTestResult({
    required this.androidAuto,
    required this.outputs,
    required this.steps,
  });

  final bool androidAuto;
  final String outputs;
  final List<CarAudioTestStep> steps;
}

/// Android background check (GeofenceRefreshWorker) and battery setting.
class BackgroundStatus {
  const BackgroundStatus({
    required this.lastCheck,
    required this.lastResult,
    required this.lastCount,
    required this.batteryUnrestricted,
  });

  final DateTime? lastCheck;

  /// "ok", "no_places", "location_off", "error <code>" or null (never ran).
  final String? lastResult;
  final int lastCount;

  /// "Unrestricted" battery usage (not optimized).
  final bool batteryUnrestricted;
}
