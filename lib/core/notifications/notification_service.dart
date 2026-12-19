import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/reminders/domain/recurrence_engine.dart';
import '../../features/reminders/domain/time_notification_planner.dart';
import 'alert_style.dart';

/// Name of the bundled notification sound (android/app/src/main/res/raw).
const String _chimeSound = 'reminder_chime';

/// Vibration patterns in milliseconds: wait, buzz, wait, buzz, ...
final Int64List _attentionVibration =
    Int64List.fromList([0, 400, 200, 400, 200, 800]);

/// The same chime bundled for iOS (ios/Runner/reminder_chime.wav).
const String _iosChimeSound = 'reminder_chime.wav';

const String _androidIcon = 'ic_stat_mapminder';

/// Payload prefixes. Tapping a notification opens the place in the payload.
const String kPayloadLocationPrefix = 'mm:loc:';
const String kPayloadTimePrefix = 'mm:time:';
const String kPayloadTestPrefix = 'mm:test';

/// Returns the entry id contained in a notification payload, or null.
String? entryIdFromPayload(String? payload) {
  if (payload == null) return null;
  for (final prefix in [kPayloadLocationPrefix, kPayloadTimePrefix]) {
    if (payload.startsWith(prefix)) {
      final id = payload.substring(prefix.length);
      return id.isEmpty ? null : id;
    }
  }
  return null;
}

/// Ids 1..(2^19-1) are used for location notifications (one per reminder, so
/// a repeat replaces the previous one). Scheduled time notifications start
/// above this range.
const int _timeIdBase = 1000000;
const int _testId = 999999;

/// Stable positive notification id for a reminder id.
int locationNotificationId(String reminderId) {
  var hash = 0;
  for (final unit in reminderId.codeUnits) {
    hash = (hash * 31 + unit) & 0x7FFFF;
  }
  return hash == 0 || hash == _testId ? 1 : hash;
}

/// Wraps flutter_local_notifications.
///
/// Used from the foreground app AND from the background geofence handler
/// (which runs in a separate isolate), so it must not depend on Riverpod.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  /// Initializes the plugin and the time zone database.
  ///
  /// [onTap] receives the payload of a tapped notification while the app is
  /// running. For a tap that launched the app, see [launchPayload].
  Future<void> initialize({
    void Function(String payload)? onTap,
    bool configureTimezone = true,
  }) async {
    if (_initialized) return;

    // Only needed for scheduling. The background geofence handler just shows
    // a notification immediately and skips this.
    if (configureTimezone) {
      tzdata.initializeTimeZones();
      await refreshLocalTimezone();
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_androidIcon),
        iOS: DarwinInitializationSettings(
          // Permissions are requested explicitly, with an explanation first.
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) onTap?.call(payload);
      },
    );

    // One channel per kind and style. Android fixes a channel's sound and
    // importance when it is created, so styles cannot share channels.
    for (final kind in AlertKind.values) {
      for (final style in AlertStyle.values) {
        await _android?.createNotificationChannel(_channelFor(kind, style));
      }
    }
    for (final id in kRemovedAlertChannelIds) {
      try {
        await _android?.deleteNotificationChannel(channelId: id);
      } catch (_) {}
    }

    _initialized = true;
  }

  /// Payload of the notification that launched the app, if any.
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      return details?.notificationResponse?.payload;
    }
    return null;
  }

  /// Aligns scheduling with the device's CURRENT time zone, so that "9:00 AM"
  /// stays 9:00 AM local after traveling. Call again on app resume.
  Future<void> refreshLocalTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('NotificationService: time zone lookup failed ($e); using UTC');
      tz.setLocalLocation(tz.UTC);
    }
  }

  /// IANA id of the device's current time zone.
  String get currentTimezoneName => tz.local.name;

  // ── permissions ────────────────────────────────────────────────────────────

  /// Asks the OS for notification permission. Returns whether it was granted.
  Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _android?.requestNotificationsPermission() ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _ios?.requestPermissions(
              alert: true, badge: true, sound: true) ??
          false;
    }
    return false;
  }

  /// Android only: whether exact alarms may be scheduled (Android 12+ setting).
  Future<bool> canScheduleExact() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  /// Android only: opens the system screen where the user allows exact alarms.
  Future<void> requestExactAlarmPermission() async {
    await _android?.requestExactAlarmsPermission();
  }

  // ── showing ────────────────────────────────────────────────────────────────

  AndroidNotificationChannel _channelFor(AlertKind kind, AlertStyle style) {
    final id = alertChannelId(kind, style);
    final name = alertChannelName(kind, style);
    final description = kind == AlertKind.location
        ? 'Reminders when you arrive near a saved place.'
        : 'Reminders at a date and time you choose.';
    switch (style) {
      case AlertStyle.standard:
        return AndroidNotificationChannel(
          id,
          name,
          description: description,
          importance: Importance.high,
        );
      case AlertStyle.attention:
        return AndroidNotificationChannel(
          id,
          name,
          description: description,
          importance: Importance.max,
          sound: const RawResourceAndroidNotificationSound(_chimeSound),
          enableVibration: true,
          vibrationPattern: _attentionVibration,
          enableLights: true,
        );
    }
  }

  NotificationDetails _details(AlertKind kind, AlertStyle style, String body) {
    final id = alertChannelId(kind, style);
    final name = alertChannelName(kind, style);
    final AndroidNotificationDetails android;
    switch (style) {
      case AlertStyle.standard:
        android = AndroidNotificationDetails(
          id,
          name,
          importance: Importance.high,
          priority: Priority.high,
          icon: _androidIcon,
          category: AndroidNotificationCategory.reminder,
          styleInformation: BigTextStyleInformation(body),
        );
      case AlertStyle.attention:
        android = AndroidNotificationDetails(
          id,
          name,
          importance: Importance.max,
          priority: Priority.max,
          icon: _androidIcon,
          category: AndroidNotificationCategory.reminder,
          styleInformation: BigTextStyleInformation(body),
          sound: const RawResourceAndroidNotificationSound(_chimeSound),
          enableVibration: true,
          vibrationPattern: _attentionVibration,
          enableLights: true,
        );
    }
    return NotificationDetails(android: android, iOS: _iosDetails(style));
  }

  /// iOS equivalent of each style. "Time sensitive" lets the alert through
  /// Focus modes and keeps it on the lock screen longer; it needs the Time
  /// Sensitive Notifications capability (see RELEASE_CHECKLIST.md). Without
  /// it iOS delivers the notification as a normal one.
  DarwinNotificationDetails _iosDetails(AlertStyle style) {
    switch (style) {
      case AlertStyle.standard:
        return const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
          presentBadge: false,
          interruptionLevel: InterruptionLevel.active,
        );
      case AlertStyle.attention:
        return const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
          presentBadge: false,
          sound: _iosChimeSound,
          interruptionLevel: InterruptionLevel.timeSensitive,
        );
    }
  }

  /// Android channel id used for [kind] and [style] (for the system settings
  /// shortcut).
  String channelIdFor(AlertKind kind, AlertStyle style) =>
      alertChannelId(kind, style);

  /// Shows a location reminder immediately.
  Future<void> showLocationReminder({
    required String reminderId,
    required String entryId,
    required String title,
    required String body,
    AlertStyle style = AlertStyle.attention,
    String? iosSound,
  }) async {
    final id = locationNotificationId(reminderId);
    final payload = '$kPayloadLocationPrefix$entryId';
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails:
          _withIosSound(_details(AlertKind.location, style, body), iosSound),
      payload: payload,
    );
  }

  /// Shows a location reminder at [at] (iOS announcement queue). Replaces a
  /// pending one with the same reminder id. Shows it now if [at] is close.
  Future<void> showLocationReminderAt({
    required String reminderId,
    required String entryId,
    required String title,
    required String body,
    required DateTime at,
    AlertStyle style = AlertStyle.attention,
    String? iosSound,
  }) async {
    final id = locationNotificationId(reminderId);
    final payload = '$kPayloadLocationPrefix$entryId';
    final details =
        _withIosSound(_details(AlertKind.location, style, body), iosSound);
    await _plugin.cancel(id: id);
    if (at.difference(DateTime.now()) < const Duration(milliseconds: 1200)) {
      await _plugin.show(
          id: id,
          title: title,
          body: body,
          notificationDetails: details,
          payload: payload);
      return;
    }
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: title,
      body: body,
      payload: payload,
    );
  }

  /// Shows a test notification immediately (Settings > Reminder readiness).
  Future<void> showTest({AlertStyle style = AlertStyle.attention}) async {
    const body = 'Notifications are working on this device.';
    await _plugin.show(
      id: _testId,
      title: 'Map Minder test',
      body: body,
      notificationDetails: _details(AlertKind.location, style, body),
      payload: kPayloadTestPrefix,
    );
  }

  /// Schedules a test notification [delay] from now. This exercises the same
  /// scheduling path as time reminders, so it also works with the app closed.
  Future<void> scheduleTest(
    Duration delay, {
    AlertStyle style = AlertStyle.attention,
    String? iosSound,
  }) async {
    const body = 'This was scheduled by Map Minder.';
    await _plugin.zonedSchedule(
      id: _testId,
      scheduledDate: tz.TZDateTime.now(tz.local).add(delay),
      notificationDetails:
          _withIosSound(_details(AlertKind.time, style, body), iosSound),
      androidScheduleMode: await _scheduleMode(),
      title: 'Map Minder scheduled test',
      body: body,
      payload: kPayloadTestPrefix,
    );
  }

  // ── scheduling time reminders ──────────────────────────────────────────────

  Future<AndroidScheduleMode> _scheduleMode() async {
    return await canScheduleExact()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// Replaces every previously scheduled time-reminder notification with
  /// [planned]. Returns how many were scheduled.
  Future<int> replaceScheduledTimeNotifications(
    List<PlannedNotification> planned, {
    AlertStyle style = AlertStyle.attention,
    Map<String, String> iosSoundByReminderId = const {},
  }) async {
    // 1. Remove what we scheduled before (identified by payload prefix).
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.payload?.startsWith(kPayloadTimePrefix) ?? false) {
        await _plugin.cancel(id: request.id);
      }
    }

    // 2. Schedule the new plan.
    final mode = await _scheduleMode();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = 0;
    for (var i = 0; i < planned.length; i++) {
      final item = planned[i];
      final when = tz.TZDateTime(
        tz.local,
        item.when.year,
        item.when.month,
        item.when.day,
        item.when.hour,
        item.when.minute,
      );
      if (!when.isAfter(now)) continue; // never schedule in the past

      await _plugin.zonedSchedule(
        id: _timeIdBase + i,
        scheduledDate: when,
        notificationDetails: _withIosSound(
            _details(AlertKind.time, style, item.body),
            iosSoundByReminderId[item.reminderId]),
        androidScheduleMode: mode,
        title: item.title,
        body: item.body,
        payload: '$kPayloadTimePrefix${item.entryId}',
        matchDateTimeComponents: _components(item.nativeRepeat),
      );
      scheduled++;
    }
    return scheduled;
  }

  /// Replaces the iOS sound (a recorded spoken reminder) when given.
  NotificationDetails _withIosSound(NotificationDetails d, String? sound) {
    if (sound == null) return d;
    final ios = d.iOS;
    return NotificationDetails(
      android: d.android,
      iOS: DarwinNotificationDetails(
        presentAlert: ios?.presentAlert,
        presentBanner: ios?.presentBanner,
        presentList: ios?.presentList,
        presentSound: true,
        presentBadge: ios?.presentBadge,
        sound: sound,
        interruptionLevel: ios?.interruptionLevel,
      ),
    );
  }

  DateTimeComponents? _components(NativeRepeat? repeat) {
    switch (repeat) {
      case null:
        return null;
      case NativeRepeat.daily:
        return DateTimeComponents.time;
      case NativeRepeat.weekly:
        return DateTimeComponents.dayOfWeekAndTime;
      case NativeRepeat.monthly:
        return DateTimeComponents.dayOfMonthAndTime;
      case NativeRepeat.yearly:
        return DateTimeComponents.dateAndTime;
    }
  }

  /// Cancels every scheduled time-reminder notification (used on sign-out).
  Future<void> cancelAllScheduledTimeNotifications() async {
    await replaceScheduledTimeNotifications(const []);
  }

  /// Number of time notifications currently pending with the OS.
  Future<int> pendingTimeNotificationCount() async {
    final pending = await _plugin.pendingNotificationRequests();
    return pending
        .where((r) => r.payload?.startsWith(kPayloadTimePrefix) ?? false)
        .length;
  }
}
