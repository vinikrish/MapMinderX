/// How loudly a reminder announces itself. Chosen in Settings.
enum AlertStyle {
  /// The phone's normal notification sound and vibration.
  standard(
    'Standard',
    "Your phone's normal notification sound and vibration.",
  ),

  /// Map Minder chime, strong vibration pattern, highest priority.
  attention(
    'Attention (recommended)',
    'Map Minder chime and a strong vibration. Easy to notice while driving.',
  );

  const AlertStyle(this.label, this.description);

  final String label;
  final String description;

  /// A saved style that no longer exists (the removed "alarm") falls back to
  /// [attention].
  static AlertStyle fromName(String? name) {
    for (final style in AlertStyle.values) {
      if (style.name == name) return style;
    }
    return AlertStyle.attention;
  }
}

/// Which kind of reminder a notification belongs to.
enum AlertKind { location, time }

/// Android notification channel id for a kind + style.
///
/// Android freezes a channel's sound and importance when it is first created,
/// so every style needs its own channel. The "standard" ids are the ones the
/// app has always used.
String alertChannelId(AlertKind kind, AlertStyle style) {
  final base =
      kind == AlertKind.location ? 'mapminder_location' : 'mapminder_time';
  switch (style) {
    case AlertStyle.standard:
      return '${base}_reminders';
    case AlertStyle.attention:
      return '${base}_attention';
  }
}

/// Name shown for the channel in Android's system notification settings.
String alertChannelName(AlertKind kind, AlertStyle style) {
  final what = kind == AlertKind.location ? 'Location reminders' : 'Time reminders';
  switch (style) {
    case AlertStyle.standard:
      return what;
    case AlertStyle.attention:
      return '$what (attention)';
  }
}

/// Where the background geofence handler reads the chosen style from. The
/// handler runs in its own isolate, so the choice is kept in shared
/// preferences.
const String kAlertStylePrefsKey = 'settings.alertStyle';

/// Channels of the removed "alarm" style. Deleted on start so they no longer
/// show up in Android's notification settings.
const List<String> kRemovedAlertChannelIds = [
  'mapminder_location_alarm',
  'mapminder_time_alarm',
];
