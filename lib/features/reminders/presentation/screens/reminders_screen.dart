import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/permissions/permission_service.dart';
import '../../../../core/units/distance_unit.dart';
import '../../../../core/widgets/app_logo_title.dart';
import '../../../entries/domain/models/entry.dart';
import '../../../entries/presentation/providers/entry_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/reminder.dart';
import '../platform_text.dart';
import '../providers/reminder_providers.dart';
import '../reminder_format.dart';
import '../widgets/app_resume_listener.dart';
import '../widgets/status_colors.dart';

/// The Reminders tab: status banner plus every reminder, grouped by kind.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(remindersProvider);
    final entries = ref.watch(entriesProvider);

    return AppResumeListener(
      onResume: () => ref.invalidate(permissionSnapshotProvider),
      child: Scaffold(
        appBar: AppBar(title: const AppLogoTitle(title: 'Reminders')),
        body: reminders.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load your reminders.'),
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    onPressed: () => ref.invalidate(remindersProvider),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
          data: (list) => _RemindersBody(
            reminders: list,
            entries: entries.valueOrNull ?? const [],
          ),
        ),
      ),
    );
  }
}

class _RemindersBody extends ConsumerWidget {
  const _RemindersBody({required this.reminders, required this.entries});

  final List<Reminder> reminders;
  final List<Entry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entryById = {for (final e in entries) e.id: e};
    final visible =
        reminders.where((r) => entryById.containsKey(r.entryId)).toList();
    final location = visible.where((r) => r.isLocation).toList()
      ..sort((a, b) => entryById[a.entryId]!
          .title
          .toLowerCase()
          .compareTo(entryById[b.entryId]!.title.toLowerCase()));
    final now = DateTime.now();
    final time = visible.where((r) => r.isTime).toList()
      ..sort((a, b) {
        final na = nextOccurrenceOf(a, now);
        final nb = nextOccurrenceOf(b, now);
        if (na == null && nb == null) return 0;
        if (na == null) return 1;
        if (nb == null) return -1;
        return na.compareTo(nb);
      });
    final hasEnabledLocation = location.any((r) => r.enabled);

    final children = <Widget>[
      if (hasEnabledLocation) const _StatusBanner(),
      const _OverflowNotice(),
    ];

    if (visible.isEmpty) {
      children.add(const _EmptyState());
    } else {
      if (location.isNotEmpty) {
        children.add(const _GroupHeader('Nearby reminders'));
        for (final r in location) {
          children.add(_ReminderTile(
              reminder: r, entry: entryById[r.entryId]!, now: now));
        }
      }
      if (time.isNotEmpty) {
        children.add(const _GroupHeader('Time reminders'));
        for (final r in time) {
          children.add(_ReminderTile(
              reminder: r, entry: entryById[r.entryId]!, now: now));
        }
      }
    }
    return ListView(children: children);
  }
}

class _StatusBanner extends ConsumerWidget {
  const _StatusBanner();

  /// The main thing stopping nearby reminders from working, or null.
  static String? problemFor(PermissionSnapshot snap, bool syncSaysMissing) {
    if (!snap.notificationsGranted) {
      return 'Notifications are turned off, so reminders cannot alert you.';
    }
    if (!snap.locationServiceEnabled) {
      return 'Location is switched off on your phone.';
    }
    if (snap.locationAccess == LocationAccess.none) {
      return 'Map Minder is not allowed to use your location.';
    }
    if (snap.locationAccess != LocationAccess.always || syncSaysMissing) {
      return "Location must be set to '$alwaysLocationLabel' for reminders "
          'to work when the app is closed.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(permissionSnapshotProvider).valueOrNull;
    final geofence = ref.watch(reminderSyncControllerProvider).geofence;
    if (snap == null) return const SizedBox.shrink();

    final colors = StatusColors.of(context);
    final problem = problemFor(
      snap,
      geofence.missingLocationPermission || geofence.missingBackgroundPermission,
    );
    final ready = problem == null && snap.locationRemindersReady;
    final color = ready ? colors.success : colors.warning;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(ready ? Icons.check_circle : Icons.warning_amber_rounded,
              color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              ready
                  ? 'Location reminders are ready'
                  : (problem ?? 'Location reminders need attention'),
            ),
          ),
          if (!ready)
            TextButton(
              onPressed: () => context.push('/settings/readiness'),
              child: const Text('Fix'),
            ),
        ],
      ),
    );
  }
}

class _OverflowNotice extends ConsumerWidget {
  const _OverflowNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final geofence = ref.watch(reminderSyncControllerProvider).geofence;
    if (!geofence.isOverflowing) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final text = StringBuffer(
      'Your phone can watch only ${geofence.monitoredPlaces} places at a '
      'time. Map Minder watches the ones closest to you.',
    );
    if (isIOSPlatform) {
      text.write(' The nearest places refresh when you open the app.');
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(child: Text(text.toString())),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _ReminderTile extends ConsumerWidget {
  const _ReminderTile({
    required this.reminder,
    required this.entry,
    required this.now,
  });

  final Reminder reminder;
  final Entry entry;
  final DateTime now;

  String _subtitle(BuildContext context, DistanceUnit unit, double fallback) {
    if (reminder.isLocation) {
      return 'Within ${unit.format(reminder.radiusMeters ?? fallback)}';
    }
    final next = nextOccurrenceOf(reminder, now);
    if (next == null) return 'Done';
    final repeat = reminder.repeat.repeats ? ' · ${reminder.repeat.describe()}' : '';
    return 'Next: ${formatLocalDateTime(context, next)}$repeat';
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool value) async {
    try {
      await ref.read(reminderActionsProvider).setEnabled(reminder, value);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not change this reminder. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return ListTile(
      leading: Icon(reminder.isLocation
          ? Icons.my_location_outlined
          : Icons.alarm),
      title: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        _subtitle(context, settings.distanceUnit, settings.defaultRadiusMeters),
      ),
      trailing: Switch(
        value: reminder.enabled,
        onChanged: (v) => _toggle(context, ref, v),
      ),
      onTap: () => context.push('/entries/${entry.id}/edit', extra: entry),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(48),
      child: Column(
        children: [
          Icon(Icons.notifications_none,
              size: 72, color: scheme.onSurfaceVariant.withValues(alpha: 0.4)),
          const SizedBox(height: 16),
          Text('No reminders yet',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Open a saved place and turn on a reminder.',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
