import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_logo_title.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/tag_settings.dart';
import '../providers/tag_providers.dart';
import '../widgets/tag_widgets.dart';

/// Settings > Tags: change tag colors, add or delete custom tags.
class TagsScreen extends ConsumerWidget {
  const TagsScreen({super.key});

  Future<void> _changeColor(
      BuildContext context, WidgetRef ref, String tag, Color current) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final picked =
        await showTagColorPicker(context, current: current, title: tag);
    if (picked == null) return;
    await ref
        .read(tagSettingsRepositoryProvider)
        .setColor(user.uid, tag, picked.toARGB32())
        .catchError((Object _) {});
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String tag) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "$tag"?'),
        content: const Text(
            'It is removed from the tag list. Places that already use it '
            'keep it (shown in grey) until you unselect it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref
        .read(tagSettingsRepositoryProvider)
        .removeCustomTag(user.uid, tag)
        .catchError((Object _) {});
  }

  Future<String?> _add(WidgetRef ref, String raw, Color color) async {
    final settings = ref.read(tagSettingsProvider);
    final error = validateCustomTag(raw, settings);
    if (error != null) return error;
    final user = ref.read(currentUserProvider);
    if (user == null) return 'Sign in to add tags';
    // Not awaited: works offline, Firestore syncs it later.
    ref
        .read(tagSettingsRepositoryProvider)
        .addCustomTag(user.uid, normalizeTagName(raw), color.toARGB32())
        .catchError((Object _) {});
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(tagSettingsProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const AppLogoTitle(title: 'Tags')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Tap a tag to change its color. Colors and custom tags are '
              'saved to your account, so all your devices match.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          for (final tag in settings.allTags)
            ListTile(
              leading: CircleAvatar(
                  backgroundColor: settings.colorFor(tag), radius: 14),
              title: Text(tag),
              subtitle: settings.isCustom(tag) ? const Text('Custom') : null,
              onTap: () =>
                  _changeColor(context, ref, tag, settings.colorFor(tag)),
              trailing: settings.isCustom(tag)
                  ? IconButton(
                      tooltip: 'Delete tag',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(context, ref, tag),
                    )
                  : const Icon(Icons.palette_outlined),
            ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: AddCustomTagField(
                onAdd: (name, color) => _add(ref, name, color)),
          ),
        ],
      ),
    );
  }
}
