import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:spoken_alert/spoken_alert.dart';

import '../../../../app/providers.dart';
import '../../../../core/widgets/app_logo_title.dart';
import '../../domain/activity_log_report.dart';
import '../providers/settings_providers.dart';
import '../../../reminders/presentation/providers/reminder_providers.dart';
import '../../../reminders/presentation/reminder_format.dart';
import '../../../reminders/presentation/widgets/status_colors.dart';

/// Recent reminder activity, newest first.
class ReminderLogScreen extends ConsumerWidget {
  const ReminderLogScreen({super.key});

  /// Sends the whole log plus app/settings details through the share sheet.
  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final rows = await ref.read(appDatabaseProvider).allEvents();
      final info = await PackageInfo.fromPlatform();
      final s = ref.read(settingsProvider);
      final text = buildActivityLogReport(
        entries: [
          for (final r in rows) LogLine(r.occurredAt, r.kind, r.message),
        ],
        details: {
          'App': '${info.version} (${info.buildNumber})',
          'Platform': '${defaultTargetPlatform.name} '
              '${Platform.operatingSystemVersion}',
          'Speak reminders aloud': s.speakMode.label,
          'What to say': s.spokenContent.label,
          'Speak date/time reminders': s.speakTimeReminders ? 'on' : 'off',
          if (defaultTargetPlatform == TargetPlatform.android)
            'Car Bluetooth as phone call (without Android Auto)':
                s.speakAsCall ? 'on' : 'off',
          'Alert style': s.alertStyle.label,
          'Repeat alert cooldown': '${s.cooldownMinutes} min',
        },
        now: DateTime.now(),
      );
      final ok = await const SpokenAlert()
          .shareText(text, subject: 'Map Minder activity log');
      if (!ok) {
        messenger.showSnackBar(
            const SnackBar(content: Text('Could not open the share sheet.')));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not export: $e')));
    }
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear the activity log?'),
        content: const Text('This removes all entries from this list.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(appDatabaseProvider).clearEvents();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not clear the log. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  (IconData, Color?) _look(String kind, StatusColors colors) {
    switch (kind) {
      case 'location_fired':
        return (Icons.check_circle, colors.success);
      case 'location_suppressed':
      case 'location_glitch':
        return (Icons.pause_circle, colors.warning);
      case 'error':
      case 'geofence_permission':
        return (Icons.error, colors.error);
      default:
        return (Icons.info_outline, null);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(reminderEventLogProvider);
    final colors = StatusColors.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const AppLogoTitle(title: 'Activity log'),
        actions: [
          IconButton(
            tooltip: 'Send the log (email, messages, ...)',
            icon: const Icon(Icons.ios_share),
            onPressed: () => _export(context, ref),
          ),
          TextButton(
            onPressed: () => _clear(context, ref),
            child: const Text('Clear'),
          ),
        ],
      ),
      body: events.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(
          child: Text('Could not load the activity log.'),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Nothing yet. When you arrive at a place with a reminder, '
                  'it will show up here.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final e = list[i];
              final (icon, color) = _look(e.kind, colors);
              return ListTile(
                leading: Icon(icon, color: color ?? scheme.onSurfaceVariant),
                title: Text(e.message),
                subtitle: Text(formatLocalDateTime(context, e.occurredAt)),
              );
            },
          );
        },
      ),
    );
  }
}
