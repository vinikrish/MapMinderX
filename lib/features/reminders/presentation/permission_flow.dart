import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permission_service.dart';
import 'platform_text.dart';
import 'providers/reminder_providers.dart';

/// Asks for the permissions a reminder needs, one plain-language step at a
/// time. Every system prompt is preceded by one explanation, nothing that is
/// already granted is asked again, and the user can decline any step.
class ReminderPermissionFlow {
  const ReminderPermissionFlow._();

  /// Returns true only when location reminders can fully work.
  static Future<bool> ensureForLocationReminder(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final container = ProviderScope.containerOf(context);
    final permissions = ref.read(permissionServiceProvider);
    var ready = false;
    try {
      ready = await _locationSteps(context, permissions);
    } catch (_) {
      if (context.mounted) _toast(context, _genericProblem);
    } finally {
      _refresh(container);
    }
    return ready;
  }

  /// Returns true when notifications are allowed (time reminders can work).
  static Future<bool> ensureForTimeReminder(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final container = ProviderScope.containerOf(context);
    final permissions = ref.read(permissionServiceProvider);
    final notifications = ref.read(notificationServiceProvider);
    var ready = false;
    try {
      var snap = await permissions.snapshot();
      if (!snap.notificationsGranted) {
        if (!context.mounted) return false;
        await _ensureNotifications(context, permissions, snap);
        snap = await permissions.snapshot();
      }
      ready = snap.notificationsGranted;

      if (ready && isAndroidPlatform && context.mounted) {
        final exactOk = await notifications.canScheduleExact();
        if (!exactOk && context.mounted) {
          final agreed = await _explain(
            context,
            title: 'Remind you at the exact minute',
            body: 'To remind you at the exact minute, allow "Alarms & '
                'reminders" for Map Minder on the next screen.',
            confirm: 'Continue',
          );
          if (agreed) {
            await notifications.requestExactAlarmPermission();
          } else if (context.mounted) {
            _toast(context,
                'Okay. Your reminders may arrive a few minutes late.');
          }
        }
      }
    } catch (_) {
      if (context.mounted) _toast(context, _genericProblem);
    } finally {
      _refresh(container);
    }
    return ready;
  }

  static const _genericProblem =
      'Something went wrong while checking permissions. Please try again.';

  static void _refresh(ProviderContainer container) {
    try {
      container.invalidate(permissionSnapshotProvider);
      container.invalidate(exactAlarmsAllowedProvider);
      container.read(reminderSyncControllerProvider.notifier).requestSync();
    } catch (_) {
      // The app is shutting down; nothing to refresh.
    }
  }

  static Future<bool> _locationSteps(
    BuildContext context,
    PermissionService permissions,
  ) async {
    var snap = await permissions.snapshot();

    // (a) Notifications.
    if (!snap.notificationsGranted) {
      if (!context.mounted) return false;
      if (!await _ensureNotifications(context, permissions, snap)) {
        return false;
      }
      snap = await permissions.snapshot();
    }

    // (b) Location services switched off for the whole phone.
    if (!snap.locationServiceEnabled) {
      if (!context.mounted) return false;
      final open = await _explain(
        context,
        title: 'Turn on location',
        body: 'Location is switched off on your phone. Turn it on so Map '
            'Minder can tell when you are near a saved place.',
        confirm: 'Open settings',
      );
      if (open) await permissions.openLocationSettings();
      return false;
    }

    // (c) Location while the app is open.
    if (snap.locationAccess == LocationAccess.none) {
      if (!context.mounted) return false;
      if (snap.locationPermanentlyDenied) {
        await _openSettingsDialog(
          context,
          permissions,
          title: 'Location is turned off for Map Minder',
          body: 'To use nearby reminders, allow location for Map Minder in '
              'your phone settings.',
        );
        return false;
      }
      final agreed = await _explain(
        context,
        title: 'Allow location',
        body: 'Map Minder needs your location to know when you are near a '
            'saved place.',
        confirm: 'Continue',
      );
      if (!agreed) return false;
      await permissions.requestForegroundLocation();
      snap = await permissions.snapshot();
      if (snap.locationAccess == LocationAccess.none) return false;
    }

    // (d) Location with the app closed.
    if (snap.locationAccess != LocationAccess.always) {
      if (!context.mounted) return false;
      final choice =
          isIOSPlatform ? 'Change to Always Allow' : alwaysLocationLabel;
      final agreed = await _explain(
        context,
        title: 'Remind you with the app closed',
        body: 'Map Minder can remind you when you arrive near a saved place, '
            "even when the app is closed. On the next screen choose '$choice'.",
        confirm: 'Continue',
      );
      if (!agreed) return false;
      await permissions.requestBackgroundLocation();
      snap = await permissions.snapshot();
      if (snap.locationAccess != LocationAccess.always) {
        if (snap.locationPermanentlyDenied && context.mounted) {
          await _openSettingsDialog(
            context,
            permissions,
            title: "Location is not set to '$alwaysLocationLabel'",
            body: 'Nearby reminders cannot work while the app is closed. '
                "Open your phone settings, choose Location, and select "
                "'$alwaysLocationLabel'.",
          );
        }
        return false;
      }
    }

    return snap.locationRemindersReady;
  }

  /// Returns true if notifications end up allowed.
  static Future<bool> _ensureNotifications(
    BuildContext context,
    PermissionService permissions,
    PermissionSnapshot snap,
  ) async {
    if (snap.notificationsPermanentlyDenied) {
      await _openSettingsDialog(
        context,
        permissions,
        title: 'Notifications are turned off',
        body: 'To get reminders, turn on notifications for Map Minder in '
            'your phone settings.',
      );
      return false;
    }
    final agreed = await _explain(
      context,
      title: 'Allow notifications',
      body: 'Map Minder needs to show notifications so it can remind you.',
      confirm: 'Continue',
    );
    if (!agreed) return false;
    return permissions.requestNotifications();
  }

  static Future<bool> _explain(
    BuildContext context, {
    required String title,
    required String body,
    required String confirm,
  }) async {
    if (!context.mounted) return false;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirm),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<void> _openSettingsDialog(
    BuildContext context,
    PermissionService permissions, {
    required String title,
    required String body,
  }) async {
    final open = await _explain(
      context,
      title: title,
      body: body,
      confirm: 'Open settings',
    );
    if (open) await permissions.openAppSettings();
  }

  static void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
