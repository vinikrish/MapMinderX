import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/widgets/app_logo_title.dart';
import '../../../tags/domain/tag_settings.dart';
import '../../../tags/presentation/providers/tag_providers.dart';
import '../../../tags/presentation/widgets/tag_widgets.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../reminders/domain/reminder.dart';
import '../../../reminders/domain/reminder_texts.dart';
import '../../../reminders/presentation/providers/reminder_providers.dart';
import '../../../reminders/presentation/widgets/reminder_draft.dart';
import '../../../reminders/presentation/widgets/reminder_section.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/models/entry.dart';
import '../providers/entry_providers.dart';

/// Full-screen form for creating a new entry (pass [initialLocation]) or
/// editing an existing one (pass [existingEntry]).
///
/// Exactly one of the two named parameters must be provided.
class EntryFormScreen extends ConsumerStatefulWidget {
  const EntryFormScreen({
    super.key,
    this.initialLocation,
    this.existingEntry,
    this.initialTitle,
    this.initialAddress,
  }) : assert(
          (initialLocation != null) != (existingEntry != null),
          'Provide exactly one of initialLocation or existingEntry.',
        );

  final LatLng? initialLocation;
  final Entry? existingEntry;

  /// New places only: suggested title (for example a searched place's name).
  final String? initialTitle;

  /// New places only: readable address, saved as the place's location name.
  final String? initialAddress;

  @override
  ConsumerState<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends ConsumerState<EntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late Set<String> _selectedTags;
  late LatLng _location;

  /// Readable address of the place (from search), if known.
  String? _address;
  late final ReminderDraft _draft;

  bool _isSaving = false;

  bool get _isEditing => widget.existingEntry != null;

  @override
  void initState() {
    super.initState();
    _draft = ReminderDraft(
      defaultRadiusMeters: ref.read(settingsProvider).defaultRadiusMeters,
    );
    if (_isEditing) {
      final e = widget.existingEntry!;
      _titleController = TextEditingController(text: e.title);
      _notesController = TextEditingController(text: e.notes);
      _selectedTags = Set<String>.from(e.tags);
      _location = LatLng(e.latitude, e.longitude);
      _address = e.locationName;
    } else {
      _titleController = TextEditingController(text: widget.initialTitle ?? '');
      _notesController = TextEditingController();
      _selectedTags = {};
      _location = widget.initialLocation!;
      _address = widget.initialAddress;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _draft.dispose();
    super.dispose();
  }

  Future<String?> _addCustomTag(String raw, Color color) async {
    final settings = ref.read(tagSettingsProvider);
    final error = validateCustomTag(raw, settings);
    if (error != null) return error;
    final user = ref.read(currentUserProvider);
    if (user == null) return 'Sign in to add tags';
    final name = normalizeTagName(raw);
    // Saved to the account. Works offline too (Firestore syncs it later), so
    // the result is not awaited.
    unawaited(ref
        .read(tagSettingsRepositoryProvider)
        .addCustomTag(user.uid, name, color.toARGB32())
        .catchError((Object _) {}));
    setState(() => _selectedTags.add(name));
    return null;
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final timeError = _draft.timeError();
    if (timeError != null) {
      _showError(timeError);
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) {
      _showError('You must be signed in to save a place.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(entryRepositoryProvider);
      final now = DateTime.now();
      final Entry saved;

      if (_isEditing) {
        final updated = widget.existingEntry!.copyWith(
          title: _titleController.text.trim(),
          notes: _notesController.text.trim(),
          latitude: _location.latitude,
          longitude: _location.longitude,
          tags: _selectedTags.toList(),
          updatedAt: now,
        );
        saved = await repo.updateEntry(updated);
      } else {
        final newEntry = Entry(
          id: '', // assigned by Firestore
          ownerId: user.uid,
          title: _titleController.text.trim(),
          notes: _notesController.text.trim(),
          latitude: _location.latitude,
          longitude: _location.longitude,
          locationName: _address,
          tags: _selectedTags.toList(),
          createdAt: now,
          updatedAt: now,
        );
        saved = await repo.createEntry(newEntry);
      }

      // The place is saved. A reminder problem must not undo that.
      final remindersOk = await _saveReminders(saved.id);

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        context.pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(remindersOk
                ? 'Place saved'
                : 'Place saved, but its reminder could not be saved. '
                    'Open the place to try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        _showError('Could not save this place. Please check your '
            'connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Saves or removes this place's reminders. Returns false if any failed.
  Future<bool> _saveReminders(String entryId) async {
    // When editing, the saved reminders may not have loaded yet. Changing
    // nothing is safer than deleting something the user never saw.
    if (!_draft.seeded) return true;

    final actions = ref.read(reminderActionsProvider);
    final existing = ref.read(remindersProvider).valueOrNull ?? const [];
    Reminder? find(ReminderType type) {
      final id = Reminder.idFor(entryId, type);
      for (final r in existing) {
        if (r.id == id) return r;
      }
      return null;
    }

    var ok = true;
    try {
      if (_draft.locationOn) {
        await actions.saveLocationReminder(
          entryId: entryId,
          radiusMeters: _draft.radiusMeters,
        );
      } else if (_draft.locationTouched &&
          find(ReminderType.location) != null) {
        await actions.remove(entryId, ReminderType.location);
      }
    } catch (_) {
      ok = false;
    }
    try {
      if (_draft.timeOn) {
        await actions.saveTimeReminder(
          entryId: entryId,
          scheduledLocal: _draft.scheduled,
          repeat: _draft.repeat,
        );
      } else if (_draft.timeTouched && find(ReminderType.time) != null) {
        await actions.remove(entryId, ReminderType.time);
      }
    } catch (_) {
      ok = false;
    }
    return ok;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: AppLogoTitle(title: _isEditing ? 'Edit Place' : 'New Place'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _isSaving
                ? const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : FilledButton(
                    onPressed: _save,
                    child: const Text('Save'),
                  ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Title ──────────────────────────────────────────────────────
            TextFormField(
              controller: _titleController,
              autofocus: !_isEditing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'Name this place',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Notes ──────────────────────────────────────────────────────
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _notesController,
              builder: (context, value, _) {
                final used = reminderNotesLength(value.text);
                final over = used > kReminderNotesMaxChars;
                return TextFormField(
                  controller: _notesController,
                  maxLines: 5,
                  minLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Optional notes about this place',
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(),
                    helperText: over
                        ? 'Shown in reminders: first $kReminderNotesMaxChars '
                            'of $used characters (the rest is only in the app)'
                        : 'Shown in reminders: $used/$kReminderNotesMaxChars',
                    helperMaxLines: 2,
                    helperStyle: over
                        ? TextStyle(color: colorScheme.tertiary)
                        : null,
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // ── Location ───────────────────────────────────────────────────
            const _SectionHeader(label: 'Location'),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.location_pin, color: colorScheme.primary),
              title: Text(
                _address ??
                    '${_location.latitude.toStringAsFixed(5)}, '
                        '${_location.longitude.toStringAsFixed(5)}',
              ),
              subtitle: Text(
                _address != null
                    ? '${_location.latitude.toStringAsFixed(5)}, '
                        '${_location.longitude.toStringAsFixed(5)}'
                    : 'Chosen on the map',
              ),
            ),
            const SizedBox(height: 24),

            // ── Tags ───────────────────────────────────────────────────────
            const _SectionHeader(label: 'Tags'),
            const SizedBox(height: 8),
            Builder(builder: (context) {
              final tagSettings = ref.watch(tagSettingsProvider);
              // Also show tags on this place that are no longer in the list
              // (a deleted custom tag), so they can be unselected.
              final tags = [
                ...tagSettings.allTags,
                ..._selectedTags
                    .where((t) => !tagSettings.allTags.contains(t)),
              ];
              return Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final tag in tags)
                    TagFilterChip(
                      label: tag,
                      color: tagSettings.colorFor(tag),
                      selected: _selectedTags.contains(tag),
                      onSelected: (_) => _toggleTag(tag),
                    ),
                ],
              );
            }),
            const SizedBox(height: 12),
            AddCustomTagField(onAdd: _addCustomTag),
            const SizedBox(height: 24),

            // ── Reminders ──────────────────────────────────────────────────
            const _SectionHeader(label: 'Reminders'),
            const SizedBox(height: 8),
            ReminderSection(
              draft: _draft,
              entryId: widget.existingEntry?.id,
            ),
            const SizedBox(height: 24),

            // ── Photos (Phase 6 placeholder) ───────────────────────────────
            const _SectionHeader(label: 'Photos'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Photos will be added in a future update',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
    );
  }
}
