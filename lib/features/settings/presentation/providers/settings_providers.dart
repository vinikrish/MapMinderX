import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/providers.dart';
import '../../../../core/notifications/alert_style.dart';
import '../../../../core/notifications/spoken_reminders.dart';
import '../../../../core/units/distance_unit.dart';
import '../../domain/app_settings.dart';

const _kUnitKey = 'settings.distanceUnit';
const _kRadiusKey = 'settings.defaultRadiusMeters';
const _kCooldownKey = 'settings.cooldownMinutes';

/// Must be overridden in `main()` with the loaded [SharedPreferences].
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider was not overridden');
});

/// Holds and persists [AppSettings].
class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      distanceUnit: DistanceUnit.fromName(prefs.getString(_kUnitKey)),
      defaultRadiusMeters:
          prefs.getDouble(_kRadiusKey) ?? kDefaultRadiusMeters,
      cooldownMinutes: prefs.getInt(_kCooldownKey) ?? kDefaultCooldownMinutes,
      alertStyle: AlertStyle.fromName(prefs.getString(kAlertStylePrefsKey)),
      speakMode: SpeakMode.fromName(prefs.getString(kSpeakModePrefsKey)),
      spokenContent:
          SpokenContent.fromName(prefs.getString(kSpokenContentPrefsKey)),
      speakTimeReminders: prefs.getBool(kSpeakTimeRemindersPrefsKey) ?? true,
      speakAsCall: prefs.getBool(kSpeakAsCallPrefsKey) ?? kDefaultSpeakAsCall,
    );
  }

  Future<void> setDistanceUnit(DistanceUnit unit) async {
    final previous = state.distanceUnit;
    state = state.copyWith(distanceUnit: unit);
    await ref.read(sharedPreferencesProvider).setString(_kUnitKey, unit.name);
    if (previous != unit) {
      // Evidence for the activity log: if the unit ever changes without this
      // entry, something other than the Settings tile changed it.
      _log('Distance units changed in Settings: '
          '${previous.label} -> ${unit.label}.');
    }
  }

  void _log(String message) {
    try {
      ref
          .read(appDatabaseProvider)
          .logEvent('settings_changed', message)
          .catchError((Object _) {});
    } catch (_) {
      // Logging must never break a settings change.
    }
  }

  Future<void> setDefaultRadiusMeters(double meters) async {
    state = state.copyWith(defaultRadiusMeters: meters);
    await ref.read(sharedPreferencesProvider).setDouble(_kRadiusKey, meters);
  }

  Future<void> setAlertStyle(AlertStyle style) async {
    state = state.copyWith(alertStyle: style);
    await ref
        .read(sharedPreferencesProvider)
        .setString(kAlertStylePrefsKey, style.name);
  }

  Future<void> setSpeakMode(SpeakMode mode) async {
    state = state.copyWith(speakMode: mode);
    await ref
        .read(sharedPreferencesProvider)
        .setString(kSpeakModePrefsKey, mode.name);
  }

  Future<void> setSpokenContent(SpokenContent content) async {
    state = state.copyWith(spokenContent: content);
    await ref
        .read(sharedPreferencesProvider)
        .setString(kSpokenContentPrefsKey, content.name);
  }

  Future<void> setSpeakTimeReminders(bool value) async {
    state = state.copyWith(speakTimeReminders: value);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(kSpeakTimeRemindersPrefsKey, value);
  }

  Future<void> setSpeakAsCall(bool value) async {
    state = state.copyWith(speakAsCall: value);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(kSpeakAsCallPrefsKey, value);
  }

  Future<void> setCooldownMinutes(int minutes) async {
    state = state.copyWith(cooldownMinutes: minutes);
    await ref.read(sharedPreferencesProvider).setInt(_kCooldownKey, minutes);
  }
}

final settingsProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);
