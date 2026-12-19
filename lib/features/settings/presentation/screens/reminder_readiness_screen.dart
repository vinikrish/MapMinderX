import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoken_alert/spoken_alert.dart';

import '../../../../app/providers.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/notifications/spoken_reminders.dart';
import '../../../reminders/data/time_reminder_speech.dart';
import '../../../../core/permissions/permission_service.dart';
import '../../../../core/widgets/app_logo_title.dart';
import '../../../reminders/presentation/permission_flow.dart';
import '../../../reminders/presentation/platform_text.dart';
import '../../../reminders/presentation/providers/reminder_providers.dart';
import '../../../reminders/presentation/widgets/app_resume_listener.dart';
import '../../../reminders/presentation/widgets/status_colors.dart';
import '../providers/settings_providers.dart';

/// A checklist that lets the user confirm reminders will work before they
/// leave home.
class ReminderReadinessScreen extends ConsumerStatefulWidget {
  const ReminderReadinessScreen({super.key});

  @override
  ConsumerState<ReminderReadinessScreen> createState() =>
      _ReminderReadinessScreenState();
}

enum _Status { ok, problem, info }

/// Android: background check and battery setting (null on iOS).
final _backgroundStatusProvider =
    FutureProvider.autoDispose<BackgroundStatus?>((ref) async {
  try {
    return await const SpokenAlert().backgroundStatus();
  } catch (_) {
    return null;
  }
});

class _ReminderReadinessScreenState
    extends ConsumerState<ReminderReadinessScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_refresh);
  }

  void _refresh() {
    if (!mounted) return;
    ref.invalidate(permissionSnapshotProvider);
    ref.invalidate(exactAlarmsAllowedProvider);
    ref.invalidate(_backgroundStatusProvider);
    ref.read(reminderSyncControllerProvider.notifier).requestSync();
  }

  /// Runs [action], then refreshes. Shows a friendly message on failure.
  Future<void> _run(Future<void> Function() action, String failure) async {
    try {
      await action();
    } catch (_) {
      if (mounted) _toast(failure);
    }
    _refresh();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snapAsync = ref.watch(permissionSnapshotProvider);
    final sync = ref.watch(reminderSyncControllerProvider);
    final permissions = ref.watch(permissionServiceProvider);
    final notifications = ref.watch(notificationServiceProvider);
    final exactAllowed =
        ref.watch(exactAlarmsAllowedProvider).valueOrNull ?? true;

    return AppResumeListener(
      onResume: _refresh,
      child: Scaffold(
        appBar: AppBar(title: const AppLogoTitle(title: 'Readiness')),
        body: snapAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not check your settings.'),
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    onPressed: _refresh,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
          data: (snap) => _buildList(
            context,
            snap: snap,
            sync: sync,
            permissions: permissions,
            exactAllowed: exactAllowed,
            notifications: notifications,
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context, {
    required PermissionSnapshot snap,
    required ReminderSyncState sync,
    required PermissionService permissions,
    required bool exactAllowed,
    required NotificationService notifications,
  }) {
    final geofence = sync.geofence;
    final recordings = ref.watch(iosRecordingStatusProvider).valueOrNull;
    final background = ref.watch(_backgroundStatusProvider).valueOrNull;
    final ready = snap.locationRemindersReady && sync.error == null;
    final always = alwaysLocationLabel;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _SummaryCard(ready: ready),
        _CheckRow(
          status: snap.notificationsGranted ? _Status.ok : _Status.problem,
          title: 'Notifications allowed',
          detail: 'Needed so reminders can show up on your phone.',
          actionLabel: snap.notificationsGranted
              ? null
              : (snap.notificationsPermanentlyDenied
                  ? 'Open settings'
                  : 'Allow'),
          onAction: () => _run(() async {
            if (snap.notificationsPermanentlyDenied) {
              await permissions.openAppSettings();
            } else {
              await permissions.requestNotifications();
            }
          }, 'Could not change this setting. Please try again.'),
        ),
        _CheckRow(
          status:
              snap.locationServiceEnabled ? _Status.ok : _Status.problem,
          title: 'Location is on',
          detail: 'Location must be switched on for your whole phone.',
          actionLabel: snap.locationServiceEnabled ? null : 'Turn on',
          onAction: () => _run(() => permissions.openLocationSettings(),
              'Could not open settings. Please try again.'),
        ),
        _CheckRow(
          status: snap.locationAccess == LocationAccess.always
              ? _Status.ok
              : _Status.problem,
          title: "Location set to '$always'",
          detail: 'Lets Map Minder notice you arriving, even when the app '
              'is closed.',
          actionLabel:
              snap.locationAccess == LocationAccess.always ? null : 'Fix',
          onAction: () => _run(
            () => ReminderPermissionFlow.ensureForLocationReminder(context, ref),
            'Could not change this setting. Please try again.',
          ),
        ),
        if (isAndroidPlatform) ...[
          _CheckRow(
            status: exactAllowed ? _Status.ok : _Status.problem,
            title: 'Alarms & reminders',
            detail: 'Lets time reminders arrive at the exact minute. '
                'Without it they may be a few minutes late.',
            actionLabel: exactAllowed ? null : 'Allow',
            onAction: () => _run(
              () => notifications.requestExactAlarmPermission(),
              'Could not open settings. Please try again.',
            ),
          ),
          _CheckRow(
            status: background?.batteryUnrestricted == true
                ? _Status.ok
                : _Status.problem,
            title: background?.batteryUnrestricted == true
                ? 'Battery usage: Unrestricted'
                : 'Battery usage: not Unrestricted',
            detail: background?.batteryUnrestricted == true
                ? 'Android will not hold back Map Minder\'s background work.'
                : 'Android may delay Map Minder\'s background work when the '
                    'app has not been opened for a while. Open the app '
                    'settings, tap "App battery usage" and choose '
                    '"Unrestricted".',
            actionLabel: background?.batteryUnrestricted == true
                ? null
                : 'Open app settings',
            onAction: () => _run(
                () => const SpokenAlert().openAppBatterySettings(),
                'Could not open settings. Please try again.'),
          ),
          _CheckRow(
            status: background?.lastResult == null ||
                    background!.lastResult == 'ok' ||
                    background.lastResult == 'no_places'
                ? _Status.info
                : _Status.problem,
            title: 'Background check: ${_lastCheckText(background)}',
            detail: 'About every 6 hours Map Minder registers your places '
                'with the phone again, so reminders keep working even if '
                'you do not open the app.',
          ),
        ],
        _CheckRow(
          status: _Status.info,
          title: 'Places being watched: ${geofence.monitoredPlaces} of '
              '${geofence.totalPlaces}',
          detail: _watchedDetail(geofence.isOverflowing),
        ),
        if (recordings != null)
          _CheckRow(
            status: recordings.have < recordings.total
                ? _Status.problem
                : _Status.ok,
            title: 'Spoken recordings: ${recordings.have} of '
                '${recordings.total} places',
            detail: recordings.have < recordings.total
                ? 'Keep Map Minder open with the screen on for a minute so it '
                    'can record the missing ones. Places without a recording '
                    'only play the chime.'
                : 'Every place reminder can be spoken. The sound uses the '
                    'iPad\'s "Ringer and Alerts" volume (Settings > Sounds), '
                    'not the media volume.',
          ),
        _CheckRow(
          status: _Status.info,
          title: 'Time reminders scheduled: ${sync.scheduledTimeNotifications}',
          detail: 'Reminders for a date and time that are lined up on this '
              'phone.',
        ),
        if (sync.error != null)
          const _CheckRow(
            status: _Status.problem,
            title: 'Something went wrong',
            detail: 'Map Minder could not update your reminders. Tap '
                'Refresh to try again.',
          ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            runSpacing: 8,
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Send test notification now'),
                onPressed: () => _run(
                    () => notifications.showTest(
                        style: ref.read(settingsProvider).alertStyle),
                    'Could not send a test notification.'),
              ),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.record_voice_over_outlined),
                label: const Text('Test spoken reminder'),
                onPressed: () => _run(() async {
                  final settings = ref.read(settingsProvider);
                  final speaker = ReminderSpeaker();
                  String? error;
                  // Always speak here so the user can hear it; report
                  // whether the "car audio" check would have passed.
                  final car = await speaker.isCarOrBluetoothAudioConnected();
                  final outcome = await speaker.speakReminder(
                    title: 'Test place',
                    body: 'This is how a reminder sounds.',
                    mode: SpeakMode.always,
                    content: settings.spokenContent,
                    asCall: settings.speakAsCall,
                    onError: (e) => error = e,
                  );
                  String? voice;
                  try {
                    voice = await const SpokenAlert().voiceInfo();
                  } catch (_) {}
                  if (!mounted) return;
                  if (outcome == SpeakOutcome.failed) {
                    _toast('Could not speak: $error');
                  } else if (voice != null) {
                    _toast(voice);
                  } else {
                    _toast(car
                        ? 'Car or Bluetooth audio is connected.'
                        : 'No car or Bluetooth audio detected. With '
                            '"${SpeakMode.carAudioOnly.label}" a real '
                            'reminder would not be spoken now.');
                  }
                }, 'Could not test speech.'),
              ),
              if (isAndroidPlatform)
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.directions_car_outlined),
                  label: const Text('Car audio test (Android Auto)'),
                  onPressed: () =>
                      _run(_carAudioTest, 'Could not run the car audio test.'),
                ),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.timer_outlined),
                label: const Text('Test a scheduled notification in 15 seconds'),
                onPressed: () => _run(() async {
                  final settings = ref.read(settingsProvider);
                  String? iosSound;
                  try {
                    iosSound = await scheduleTestTimeReminderSpeech(
                      delay: const Duration(seconds: 15),
                      enabled: settings.speakTimeReminders,
                      mode: settings.speakMode,
                      content: settings.spokenContent,
                      asCall: settings.speakAsCall,
                    );
                  } catch (_) {}
                  await notifications.scheduleTest(
                    const Duration(seconds: 15),
                    style: settings.alertStyle,
                    iosSound: iosSound,
                  );
                  if (mounted) {
                    _toast('Scheduled. You can close the app now. A '
                        'notification should arrive in about 15 seconds.');
                  }
                }, 'Could not schedule a test notification.'),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
                onPressed: () => _run(() async {
                  ref.invalidate(permissionSnapshotProvider);
                  ref.invalidate(exactAlarmsAllowedProvider);
                  await ref
                      .read(reminderSyncControllerProvider.notifier)
                      .syncNow();
                }, 'Could not refresh. Please try again.'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _lastCheckText(BackgroundStatus? s) {
    final last = s?.lastCheck;
    if (s == null || last == null) return 'not run yet';
    final ago = DateTime.now().difference(last);
    final when = ago.inMinutes < 2
        ? 'just now'
        : ago.inHours < 1
            ? '${ago.inMinutes} min ago'
            : ago.inHours < 48
                ? '${ago.inHours} h ago'
                : '${ago.inDays} days ago';
    switch (s.lastResult) {
      case 'ok':
        return '$when, ${s.lastCount} places registered';
      case 'no_places':
        return '$when, no places to watch';
      case 'location_off':
        return '$when, location was off';
      default:
        return '$when, failed (${s.lastResult})';
    }
  }

  /// Android: runs the car audio test and writes the result to the log.
  Future<void> _carAudioTest() async {
    _toast('Listen in the car: four numbered test sentences follow.');
    final r = await const SpokenAlert().carAudioTest();
    if (r == null) return;
    final steps = [
      for (final s in r.steps)
        '${s.number} ${s.kind}: ${describeSpeechRoute(s.route)}'
            '${s.focusGranted ? '' : ', no audio focus'}'
            '${s.error == null ? '' : ', error ${s.error}'}',
    ].join('; ');
    final text = 'Car audio test (Android Auto '
        '${r.androidAuto ? 'connected' : 'not connected'}; outputs: '
        '${r.outputs}): $steps.';
    try {
      await ref.read(appDatabaseProvider).logEvent('car_audio_test', text);
    } catch (_) {}
    if (mounted) {
      _toast('Done. Note which numbers you heard in the car. The details '
          'are in the Activity log.');
    }
  }

  String _watchedDetail(bool overflowing) {
    final text = StringBuffer('Places with a nearby reminder that your phone '
        'is watching for you.');
    if (overflowing) {
      text.write(' Your phone can watch only a limited number of places at '
          'a time, so Map Minder watches the ones closest to you.');
      if (isIOSPlatform) {
        text.write(' The nearest places refresh when you open the app.');
      }
    }
    return text.toString();
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.ready});

  final bool ready;

  @override
  Widget build(BuildContext context) {
    final colors = StatusColors.of(context);
    final color = ready ? colors.success : colors.warning;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(ready ? Icons.check_circle : Icons.warning_amber_rounded,
              color: color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              ready ? 'Ready' : 'Needs attention',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.status,
    required this.title,
    required this.detail,
    this.actionLabel,
    this.onAction,
  });

  final _Status status;
  final String title;
  final String detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = StatusColors.of(context);
    final (icon, color, label) = switch (status) {
      _Status.ok => (Icons.check_circle, colors.success, 'OK'),
      _Status.problem => (Icons.error, colors.warning, 'Needs attention'),
      _Status.info => (
          Icons.info_outline,
          Theme.of(context).colorScheme.onSurfaceVariant,
          'Information'
        ),
    };
    return ListTile(
      leading: Icon(icon, color: color, semanticLabel: label),
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(detail),
          if (actionLabel != null && onAction != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ),
        ],
      ),
    );
  }
}
