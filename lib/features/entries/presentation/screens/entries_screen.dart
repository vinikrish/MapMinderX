import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_logo_title.dart';
import '../../../reminders/domain/reminder.dart';
import '../../../reminders/presentation/providers/reminder_providers.dart';
import '../../../tags/presentation/providers/tag_providers.dart';
import '../../../tags/presentation/widgets/tag_widgets.dart';
import '../../domain/models/entry.dart';
import '../providers/entry_providers.dart';

class EntriesScreen extends ConsumerWidget {
  const EntriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(entriesProvider);

    return Scaffold(
      appBar: AppBar(title: const AppLogoTitle(title: 'My Places')),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off,
                    size: 48,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(height: 16),
                const Text(
                  'Could not load your places.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Something went wrong. Please try again.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.tonal(
                  onPressed: () => ref.invalidate(entriesProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (entries) {
          if (entries.isEmpty) {
            return const _EmptyState();
          }
          return ListView.builder(
            itemCount: entries.length,
            itemBuilder: (context, index) {
              return _EntryListTile(entry: entries[index]);
            },
          );
        },
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.place,
              size: 72,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'No saved places yet.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the map to save your first place.',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Entry list tile ───────────────────────────────────────────────────────────

class _EntryListTile extends ConsumerWidget {
  const _EntryListTile({required this.entry});

  final Entry entry;

  String _subtitle() {
    if (entry.tags.isNotEmpty) return entry.tags.join(' · ');
    return '${entry.latitude.toStringAsFixed(4)}, '
        '${entry.longitude.toStringAsFixed(4)}';
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this place?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref
          .read(entryRepositoryProvider)
          .deleteEntry(entry.id, entry.ownerId);
      try {
        await ref.read(reminderActionsProvider).deleteAllForEntry(entry.id);
      } catch (_) {
        // The place is gone; leftover reminders are ignored by the app.
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                'Could not delete this place. Please try again.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstLetter =
        entry.title.isNotEmpty ? entry.title[0].toUpperCase() : '?';

    final flags = ref.watch(
      remindersProvider.select((a) => _reminderFlags(a.valueOrNull, entry.id)),
    );
    final scheme = Theme.of(context).colorScheme;
    final tagSettings = ref.watch(tagSettingsProvider);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
        child: Text(firstLetter),
      ),
      title: Text(entry.title),
      subtitle: entry.tags.isEmpty
          ? Text(
              _subtitle(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final tag in entry.tags)
                    TagPill(label: tag, color: tagSettings.colorFor(tag)),
                ],
              ),
            ),
      trailing: (flags.location || flags.time)
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (flags.location)
                  Icon(Icons.my_location_outlined,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                      semanticLabel: 'Nearby reminder on'),
                if (flags.location && flags.time) const SizedBox(width: 8),
                if (flags.time)
                  Icon(Icons.alarm,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                      semanticLabel: 'Time reminder on'),
              ],
            )
          : null,
      onTap: () {
        // Navigate to edit screen.
        context.push('/entries/${entry.id}/edit', extra: entry);
      },
      onLongPress: () => _confirmDelete(context, ref),
    );
  }
}

({bool location, bool time}) _reminderFlags(
  List<Reminder>? reminders,
  String entryId,
) {
  var location = false;
  var time = false;
  for (final r in reminders ?? const <Reminder>[]) {
    if (r.entryId != entryId || !r.enabled) continue;
    if (r.isLocation) location = true;
    if (r.isTime) time = true;
  }
  return (location: location, time: time);
}
