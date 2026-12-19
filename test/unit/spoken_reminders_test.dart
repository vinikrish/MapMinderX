import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/notifications/spoken_reminders.dart';
import 'package:spoken_alert/spoken_alert.dart';

class _FakePort implements SpeechPort {
  _FakePort({this.car = false, this.fail = false, this.focus = true});
  final bool car;
  final bool focus;
  final bool fail;
  final spoken = <String>[];
  final asCalls = <bool>[];
  @override
  Future<bool> isCarOrBluetoothAudioConnected() async => car;
  @override
  Future<SpeakResult> speak(String text, {bool asCall = false}) async {
    if (fail) throw Exception('tts down');
    spoken.add(text);
    asCalls.add(asCall);
    return SpeakResult(focusGranted: focus, route: 'android_auto');
  }
}

void main() {
  group('spokenReminderText', () {
    test('notification text reads title and note', () {
      expect(
        spokenReminderText(
            title: 'Walmart', body: 'Buy milk', content: SpokenContent.notificationText),
        'Map Minder. Walmart. Buy milk.',
      );
    });
    test('keeps existing punctuation', () {
      expect(
        spokenReminderText(
            title: 'Walmart!', body: 'Buy milk?', content: SpokenContent.notificationText),
        'Map Minder. Walmart! Buy milk?',
      );
    });
    test('empty note reads only the title', () {
      expect(
        spokenReminderText(
            title: 'Walmart', body: '  ', content: SpokenContent.notificationText),
        'Map Minder. Walmart.',
      );
    });
    test('place name only hides the note', () {
      expect(
        spokenReminderText(
            title: 'Walmart.', body: 'Secret', content: SpokenContent.placeNameOnly),
        "Map Minder. You're near Walmart.",
      );
    });
    test('empty title falls back', () {
      expect(
        spokenReminderText(title: '', body: '', content: SpokenContent.placeNameOnly),
        "Map Minder. You're near a saved place.",
      );
    });
  });

  group('settings parsing', () {
    test('defaults', () {
      expect(SpeakMode.fromName(null), SpeakMode.carAudioOnly);
      expect(SpokenContent.fromName('bogus'), SpokenContent.notificationText);
    });
  });

  group('ReminderSpeaker', () {
    Future<(SpeakOutcome, _FakePort)> run(SpeakMode mode,
        {bool car = false, bool fail = false}) async {
      final port = _FakePort(car: car, fail: fail);
      final outcome = await ReminderSpeaker(port: port).speakReminder(
        title: 'Walmart',
        body: 'Buy milk',
        mode: mode,
        content: SpokenContent.notificationText,
      );
      return (outcome, port);
    }

    test('off never speaks', () async {
      final (o, p) = await run(SpeakMode.off, car: true);
      expect(o, SpeakOutcome.off);
      expect(p.spoken, isEmpty);
    });
    test('car-only is silent without car audio', () async {
      final (o, p) = await run(SpeakMode.carAudioOnly);
      expect(o, SpeakOutcome.noCarAudio);
      expect(p.spoken, isEmpty);
    });
    test('car-only speaks with car audio', () async {
      final (o, p) = await run(SpeakMode.carAudioOnly, car: true);
      expect(o, SpeakOutcome.spoken);
      expect(p.spoken, ['Map Minder. Walmart. Buy milk.']);
    });
    test('always speaks without car audio', () async {
      final (o, _) = await run(SpeakMode.always);
      expect(o, SpeakOutcome.spoken);
    });
    test('refused audio focus is reported', () async {
      final o = await ReminderSpeaker(port: _FakePort(car: true, focus: false))
          .speakReminder(
        title: 'x',
        body: '',
        mode: SpeakMode.always,
        content: SpokenContent.notificationText,
      );
      expect(o, SpeakOutcome.spokenWithoutFocus);
    });
    test('failure is reported, not thrown', () async {
      String? err;
      final o = await ReminderSpeaker(port: _FakePort(car: true, fail: true))
          .speakReminder(
        title: 'x',
        body: '',
        mode: SpeakMode.always,
        content: SpokenContent.notificationText,
        onError: (e) => err = e,
      );
      expect(o, SpeakOutcome.failed);
      expect(err, contains('tts down'));
    });
  });

  test('phone-call option reaches the speech engine; default off', () async {
    final port = _FakePort(car: true);
    final speaker = ReminderSpeaker(port: port);
    await speaker.speakReminder(
        title: 'x', body: '', mode: SpeakMode.always, content: SpokenContent.notificationText);
    await speaker.speakReminder(
        title: 'x',
        body: '',
        mode: SpeakMode.always,
        content: SpokenContent.notificationText,
        asCall: true);
    expect(port.asCalls, [false, true]);
  });

  test('the route is reported for the activity log', () async {
    String? route;
    await ReminderSpeaker(port: _FakePort(car: true)).speakReminder(
      title: 'x',
      body: '',
      mode: SpeakMode.always,
      content: SpokenContent.notificationText,
      onRoute: (r) => route = r,
    );
    expect(route, 'android_auto');
    expect(describeSpeechRoute('android_auto'), 'Android Auto');
    expect(describeSpeechRoute('bluetooth_call'), contains('phone call'));
    expect(describeSpeechRoute('bluetooth_call+aa'),
        'car Bluetooth (as a phone call), Android Auto connected');
    expect(describeSpeechRoute('speaker+aa'),
        'the phone speaker, Android Auto connected');
    expect(kDefaultSpeakAsCall, isTrue);
  });
}
