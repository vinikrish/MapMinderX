import '../../../core/database/app_database.dart';
import 'presence.dart';

/// Texts used when a place has no title / note. The iOS speech recordings
/// are looked up by the exact sentence, so the app (which records them) and
/// this handler (which plays them) must use the same defaults.
const String kDefaultLocationTitle = 'Saved place nearby';
const String kDefaultLocationBody = "You're near this saved place.";

String locationNotificationTitle(String title) =>
    title.isEmpty ? kDefaultLocationTitle : title;
String locationNotificationBody(String body) =>
    body.isEmpty ? kDefaultLocationBody : body;

/// What happened with one geofence-enter event.
enum GeofenceOutcome {
  /// A notification was shown.
  fired,

  /// Suppressed because the same reminder fired recently (cooldown).
  suppressedCooldown,

  /// Ignored: Map Minder never saw the user leave and they are not moving,
  /// so the "entered" event came from a location glitch.
  ignoredNeverLeft,

  /// The reminder no longer exists or is disabled.
  unknownReminder,

  /// Showing the notification failed (for example notifications are blocked).
  notificationFailed,
}

typedef ShowLocationNotification = Future<void> Function({
  required String reminderId,
  required String entryId,
  required String title,
  required String body,
});

/// Decides what to do when the user enters or leaves a monitored place.
///
/// Phones sometimes report a jump outside a place and back (weak GPS indoors,
/// Wi-Fi changes at night). The OS then reports "entered" although the user
/// never moved. To avoid that, the handler tracks presence per place:
/// - "left" events are checked against a fresh position; if it shows the
///   user well inside the place, the event is ignored;
/// - "entered" events only notify if the user was seen outside, or is
///   clearly travelling, or a fresh position does not show them well inside.
///
/// Pure logic over the local database, so it can be unit tested.
class GeofenceEventHandler {
  GeofenceEventHandler({
    required AppDatabase database,
    required this.showNotification,
    CurrentFix? currentFix,
    DateTime Function()? clock,
  })  : _db = database,
        _currentFix = currentFix ?? _noFix,
        _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final ShowLocationNotification showNotification;
  final CurrentFix _currentFix;
  final DateTime Function() _clock;

  static Future<LocationFix?> _noFix() async => null;

  Future<GeofenceOutcome> handleEnter(String reminderId) async {
    final row = await _db.locationReminderById(reminderId);
    if (row == null || !row.enabled) {
      await _db.logEvent(
        'location_ignored',
        'Entered an area whose reminder no longer exists or is off.',
        reminderId: reminderId,
      );
      return GeofenceOutcome.unknownReminder;
    }

    final now = _clock();

    if (row.presence != kPresenceOutside) {
      final fix = await _safeFix();
      final moving = fix != null && isMoving(fix);
      final clearlyInside = fix != null &&
          isClearlyInside(fix,
              latitude: row.latitude,
              longitude: row.longitude,
              radiusMeters: row.radiusMeters);
      final neverLeft = row.presence == kPresenceInside;
      if (!moving && (neverLeft || clearlyInside)) {
        await _db.setPresence(reminderId, kPresenceInside, now);
        await _db.logEvent(
          'location_glitch',
          'Ignored "entered ${row.title}": you were already there and not '
          'moving (the phone\'s location jumped).',
          reminderId: reminderId,
        );
        return GeofenceOutcome.ignoredNeverLeft;
      }
    }

    final last = row.lastTriggeredAt;
    final cooldown = Duration(seconds: row.cooldownSeconds);
    if (last != null && now.difference(last) < cooldown) {
      await _db.setPresence(reminderId, kPresenceInside, now);
      final minutesLeft = (cooldown - now.difference(last)).inMinutes + 1;
      await _db.logEvent(
        'location_suppressed',
        'Entered "${row.title}" but it already notified recently; '
        'next allowed in about $minutesLeft min.',
        reminderId: reminderId,
      );
      return GeofenceOutcome.suppressedCooldown;
    }

    try {
      await showNotification(
        reminderId: reminderId,
        entryId: row.entryId,
        title: locationNotificationTitle(row.title),
        body: locationNotificationBody(row.body),
      );
    } catch (e) {
      await _db.logEvent(
        'error',
        'Entered "${row.title}" but the notification failed: $e',
        reminderId: reminderId,
      );
      return GeofenceOutcome.notificationFailed;
    }

    // Start the cooldown only after the notification really went out.
    await _db.markLocationTriggered(reminderId, now);
    await _db.setPresence(reminderId, kPresenceInside, now);
    await _db.logEvent(
      'location_fired',
      'Entered "${row.title}": notification shown.',
      reminderId: reminderId,
    );
    return GeofenceOutcome.fired;
  }

  /// The OS reports the user left a place. Returns true if it was accepted.
  Future<bool> handleExit(String reminderId) async {
    final row = await _db.locationReminderById(reminderId);
    if (row == null) return false;
    final now = _clock();
    final fix = await _safeFix();
    if (fix != null &&
        !isMoving(fix) &&
        isClearlyInside(fix,
            latitude: row.latitude,
            longitude: row.longitude,
            radiusMeters: row.radiusMeters)) {
      await _db.setPresence(reminderId, kPresenceInside, now);
      await _db.logEvent(
        'location_glitch',
        'Ignored "left ${row.title}": your current location shows you are '
        'still there.',
        reminderId: reminderId,
      );
      return false;
    }
    await _db.setPresence(reminderId, kPresenceOutside, now);
    return true;
  }

  Future<LocationFix?> _safeFix() async {
    try {
      return await _currentFix();
    } catch (_) {
      return null;
    }
  }
}
