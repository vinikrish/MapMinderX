import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/quantity_pickers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/recurrence_engine.dart';
import '../permission_flow.dart';
import '../platform_text.dart';
import '../providers/reminder_providers.dart';
import '../reminder_format.dart';
import 'reminder_draft.dart';
import 'repeat_picker_sheet.dart';

/// The "Reminders" part of the place form. Edits [draft]; the form saves it.
class ReminderSection extends ConsumerStatefulWidget {
  const ReminderSection({super.key, required this.draft, this.entryId});

  final ReminderDraft draft;

  /// Id of the place being edited, or null for a new place.
  final String? entryId;

  @override
  ConsumerState<ReminderSection> createState() => _ReminderSectionState();
}

class _ReminderSectionState extends ConsumerState<ReminderSection> {
  @override
  void initState() {
    super.initState();
    final id = widget.entryId;
    if (id == null) {
      widget.draft.seedNew();
    } else {
      ref.listenManual(remindersProvider, (_, next) {
        final list = next.valueOrNull;
        if (list != null) widget.draft.seedFrom(list, id);
      }, fireImmediately: true);
    }
  }

  Future<String?> _locationProblem() async {
    try {
      final snap = await ref.read(permissionServiceProvider).snapshot();
      if (!snap.notificationsGranted) {
        return "This reminder won't work until notifications are allowed.";
      }
      if (!snap.locationServiceEnabled) {
        return "This reminder won't work until location is turned on.";
      }
    } catch (_) {}
    return "This reminder won't work until location is set to "
        "'$alwaysLocationLabel'.";
  }

  Future<void> _runLocationFlow() async {
    final ok =
        await ReminderPermissionFlow.ensureForLocationReminder(context, ref);
    if (!mounted) return;
    if (ok) {
      widget.draft.setLocationWarning(null);
    } else {
      final message = await _locationProblem();
      if (mounted) widget.draft.setLocationWarning(message);
    }
  }

  Future<void> _runTimeFlow() async {
    final ok = await ReminderPermissionFlow.ensureForTimeReminder(context, ref);
    if (!mounted) return;
    widget.draft.setTimeWarning(ok
        ? null
        : "This reminder won't alert you until notifications are allowed.");
  }

  Future<void> _onLocationSwitch(bool on) async {
    widget.draft.setLocationOn(on);
    if (on) await _runLocationFlow();
  }

  Future<void> _onTimeSwitch(bool on) async {
    widget.draft.setTimeOn(on);
    if (on) await _runTimeFlow();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final firstDate = DateTime(today.year, today.month, today.day);
    final current = widget.draft.scheduled;
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(firstDate) ? firstDate : current,
      firstDate: firstDate,
      lastDate: DateTime(today.year + 10),
    );
    if (picked != null && mounted) widget.draft.setDate(picked);
  }

  Future<void> _pickTime() async {
    final current = widget.draft.scheduled;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked != null && mounted) {
      widget.draft.setTime(picked.hour, picked.minute);
    }
  }

  Future<void> _pickRepeat() async {
    final rule = await showRepeatPicker(
      context,
      current: widget.draft.repeat,
      start: widget.draft.scheduled,
    );
    if (rule != null && mounted) widget.draft.setRepeat(rule);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unit = ref.watch(settingsProvider.select((s) => s.distanceUnit));

    return ListenableBuilder(
      listenable: widget.draft,
      builder: (context, _) {
        final draft = widget.draft;
        final next = draft.timeOn && draft.timeError() == null
            ? RecurrenceEngine.occurrences(
                start: draft.scheduled,
                rule: draft.repeat,
                after: DateTime.now(),
                limit: 1,
              )
            : const <DateTime>[];

        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.my_location_outlined),
                title: const Text("Remind me when I'm nearby"),
                value: draft.locationOn,
                onChanged: _onLocationSwitch,
              ),
              if (draft.locationOn)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DistancePicker(
                        label: 'Distance',
                        meters: draft.radiusMeters,
                        primaryUnit: unit,
                        onChanged: draft.setRadius,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "You'll get a notification when you get within "
                        '${unit.format(draft.radiusMeters)} of this place.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (draft.locationWarning != null)
                        _InlineWarning(
                          message: draft.locationWarning!,
                          onFix: _runLocationFlow,
                        ),
                    ],
                  ),
                ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.alarm),
                title: const Text('Remind me at a date & time'),
                value: draft.timeOn,
                onChanged: _onTimeSwitch,
              ),
              if (draft.timeOn)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.event),
                            label:
                                Text(formatLocalDate(context, draft.scheduled)),
                          ),
                          OutlinedButton.icon(
                            onPressed: _pickTime,
                            icon: const Icon(Icons.schedule),
                            label:
                                Text(formatLocalTime(context, draft.scheduled)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.repeat),
                        title: Text(draft.repeat.describe()),
                        trailing: const Icon(Icons.arrow_drop_down),
                        onTap: _pickRepeat,
                      ),
                      if (draft.timeError() != null)
                        Text(
                          draft.timeError()!,
                          style: TextStyle(color: theme.colorScheme.error),
                        )
                      else if (next.isNotEmpty)
                        Text(
                          'Next: ${formatLocalDateTime(context, next.first)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (draft.timeWarning != null)
                        _InlineWarning(
                          message: draft.timeWarning!,
                          onFix: _runTimeFlow,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _InlineWarning extends StatelessWidget {
  const _InlineWarning({required this.message, required this.onFix});

  final String message;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: scheme.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(color: scheme.error)),
          ),
          TextButton(onPressed: onFix, child: const Text('Fix')),
        ],
      ),
    );
  }
}
