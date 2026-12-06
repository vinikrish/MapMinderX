import 'package:flutter/material.dart';

import '../../domain/repeat_rule.dart';
import '../reminder_format.dart';

const List<RepeatRule> _kPresetRules = [
  RepeatRule.none,
  RepeatRule(unit: RepeatUnit.day),
  RepeatRule(unit: RepeatUnit.week),
  RepeatRule(unit: RepeatUnit.month),
  RepeatRule(unit: RepeatUnit.year),
];

const List<String> _kPresetLabels = [
  'Does not repeat',
  'Every day',
  'Every week',
  'Every month',
  'Every year',
];

const List<String> _kWeekdayLabels = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

/// Lets the user choose how a time reminder repeats. Returns the chosen rule,
/// or null when dismissed.
Future<RepeatRule?> showRepeatPicker(
  BuildContext context, {
  required RepeatRule current,
  required DateTime start,
}) {
  return showModalBottomSheet<RepeatRule>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final presetIndex = _kPresetRules.indexOf(current);
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _kPresetRules.length; i++)
                ListTile(
                  title: Text(_kPresetLabels[i]),
                  trailing: presetIndex == i ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.of(ctx).pop(_kPresetRules[i]),
                ),
              ListTile(
                title: const Text('Custom…'),
                subtitle: presetIndex == -1 ? Text(current.describe()) : null,
                trailing: presetIndex == -1 ? const Icon(Icons.check) : null,
                onTap: () async {
                  final rule = await showCustomRepeatSheet(
                    ctx,
                    initial: current,
                    start: start,
                  );
                  if (rule != null && ctx.mounted) {
                    Navigator.of(ctx).pop(rule);
                  }
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Opens the "Repeat every ..." sheet. Returns the rule, or null if cancelled.
Future<RepeatRule?> showCustomRepeatSheet(
  BuildContext context, {
  required RepeatRule initial,
  required DateTime start,
}) {
  return showModalBottomSheet<RepeatRule>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => CustomRepeatSheet(initial: initial, start: start),
  );
}

/// The content of the custom repeat sheet.
class CustomRepeatSheet extends StatefulWidget {
  const CustomRepeatSheet({
    super.key,
    required this.initial,
    required this.start,
  });

  final RepeatRule initial;
  final DateTime start;

  @override
  State<CustomRepeatSheet> createState() => _CustomRepeatSheetState();
}

class _CustomRepeatSheetState extends State<CustomRepeatSheet> {
  late final TextEditingController _intervalController;
  late final TextEditingController _countController;
  late RepeatUnit _unit;
  late Set<int> _weekdays;
  late RepeatEnd _endType;
  DateTime? _endDate;
  String? _error;

  @override
  void initState() {
    super.initState();
    final rule = widget.initial;
    _unit = rule.repeats ? rule.unit : RepeatUnit.day;
    _intervalController =
        TextEditingController(text: rule.repeats ? '${rule.safeInterval}' : '1');
    _weekdays = rule.weekdays.isNotEmpty
        ? Set<int>.from(rule.weekdays)
        : {widget.start.weekday};
    _endType = rule.repeats ? rule.endType : RepeatEnd.never;
    _endDate = rule.endDate;
    _countController = TextEditingController(text: '${rule.endCount ?? 5}');
  }

  @override
  void dispose() {
    _intervalController.dispose();
    _countController.dispose();
    super.dispose();
  }

  String _unitLabel(RepeatUnit unit) {
    final plural = (int.tryParse(_intervalController.text) ?? 1) != 1;
    switch (unit) {
      case RepeatUnit.none:
      case RepeatUnit.day:
        return plural ? 'days' : 'day';
      case RepeatUnit.week:
        return plural ? 'weeks' : 'week';
      case RepeatUnit.month:
        return plural ? 'months' : 'month';
      case RepeatUnit.year:
        return plural ? 'years' : 'year';
    }
  }

  Future<void> _pickEndDate() async {
    final first = DateTime(
        widget.start.year, widget.start.month, widget.start.day);
    final initial = (_endDate != null && !_endDate!.isBefore(first))
        ? _endDate!
        : first.add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(first.year + 20),
    );
    if (picked != null && mounted) setState(() => _endDate = picked);
  }

  void _done() {
    final interval = int.tryParse(_intervalController.text.trim());
    if (interval == null || interval < 1) {
      setState(() => _error = 'Enter a number that is 1 or more.');
      return;
    }
    if (_unit == RepeatUnit.week && _weekdays.isEmpty) {
      setState(() => _error = 'Pick at least one day of the week.');
      return;
    }
    int? count;
    if (_endType == RepeatEnd.afterCount) {
      count = int.tryParse(_countController.text.trim());
      if (count == null || count < 1) {
        setState(() => _error = 'Enter how many times (1 or more).');
        return;
      }
    }
    if (_endType == RepeatEnd.onDate && _endDate == null) {
      setState(() => _error = 'Choose the day the repeats should stop.');
      return;
    }
    Navigator.of(context).pop(
      RepeatRule(
        unit: _unit,
        interval: interval,
        weekdays: _unit == RepeatUnit.week ? Set<int>.from(_weekdays) : const {},
        endType: _endType,
        endDate: _endType == RepeatEnd.onDate ? _endDate : null,
        endCount: _endType == RepeatEnd.afterCount ? count : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Repeat every', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 80,
                    child: TextField(
                      key: const Key('repeat_interval'),
                      controller: _intervalController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      onChanged: (_) => setState(() => _error = null),
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  DropdownButton<RepeatUnit>(
                    key: const Key('repeat_unit'),
                    value: _unit,
                    items: [
                      for (final u in const [
                        RepeatUnit.day,
                        RepeatUnit.week,
                        RepeatUnit.month,
                        RepeatUnit.year,
                      ])
                        DropdownMenuItem(value: u, child: Text(_unitLabel(u))),
                    ],
                    onChanged: (u) {
                      if (u != null) {
                        setState(() {
                          _unit = u;
                          _error = null;
                        });
                      }
                    },
                  ),
                ],
              ),
              if (_unit == RepeatUnit.week) ...[
                const SizedBox(height: 16),
                Text('Repeat on', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (var d = DateTime.monday; d <= DateTime.sunday; d++)
                      FilterChip(
                        label: Text(_kWeekdayLabels[d - 1]),
                        selected: _weekdays.contains(d),
                        onSelected: (on) => setState(() {
                          _error = null;
                          if (on) {
                            _weekdays.add(d);
                          } else {
                            _weekdays.remove(d);
                          }
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              Text('Ends', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<RepeatEnd>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: RepeatEnd.never, label: Text('Never')),
                  ButtonSegment(
                      value: RepeatEnd.onDate, label: Text('On date')),
                  ButtonSegment(
                      value: RepeatEnd.afterCount, label: Text('After')),
                ],
                selected: {_endType},
                onSelectionChanged: (s) => setState(() {
                  _endType = s.first;
                  _error = null;
                }),
              ),
              if (_endType == RepeatEnd.onDate) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickEndDate,
                  icon: const Icon(Icons.event),
                  label: Text(_endDate == null
                      ? 'Choose a date'
                      : formatLocalDate(context, _endDate!)),
                ),
              ],
              if (_endType == RepeatEnd.afterCount) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 80,
                      child: TextField(
                        key: const Key('repeat_count'),
                        controller: _countController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        onChanged: (_) => setState(() => _error = null),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('times'),
                  ],
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _done,
                    child: const Text('Done'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
