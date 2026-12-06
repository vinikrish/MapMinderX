import 'package:flutter/material.dart';

import '../units/distance_unit.dart';
import '../units/quantity_options.dart';

/// Two dropdowns: a number and a unit (for example "0.5" + "mi" or
/// "500" + "ft"). The units offered depend on the user's preferred unit:
/// miles + feet, kilometers + meters, feet + miles, meters + kilometers.
///
/// Reports the chosen distance in METERS.
class DistancePicker extends StatefulWidget {
  const DistancePicker({
    super.key,
    required this.meters,
    required this.primaryUnit,
    required this.onChanged,
    this.label = 'Distance',
  });

  final double meters;
  final DistanceUnit primaryUnit;
  final ValueChanged<double> onChanged;
  final String label;

  @override
  State<DistancePicker> createState() => _DistancePickerState();
}

class _DistancePickerState extends State<DistancePicker> {
  late DistanceChoice _choice;

  @override
  void initState() {
    super.initState();
    _choice = choiceFromMeters(widget.meters, widget.primaryUnit);
  }

  @override
  void didUpdateWidget(DistancePicker old) {
    super.didUpdateWidget(old);
    final changedExternally =
        (widget.meters - _choice.meters).abs() / widget.meters > 0.005;
    if (changedExternally || old.primaryUnit != widget.primaryUnit) {
      _choice = choiceFromMeters(widget.meters, widget.primaryUnit);
    }
  }

  void _emit(DistanceChoice choice) {
    setState(() => _choice = choice);
    widget.onChanged(clampRadiusMeters(choice.meters));
  }

  @override
  Widget build(BuildContext context) {
    final units = distanceUnitsFor(widget.primaryUnit);
    final values = distanceValuesIncluding(_choice.unit, _choice.value);

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _Field(
            label: widget.label,
            child: DropdownButton<double>(
              isExpanded: true,
              value: _choice.value,
              menuMaxHeight: 320,
              items: [
                for (final v in values)
                  DropdownMenuItem(value: v, child: Text(formatQuantity(v))),
              ],
              onChanged: (v) {
                if (v != null) _emit(DistanceChoice(v, _choice.unit));
              },
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: _Field(
            label: 'Unit',
            child: DropdownButton<DistanceUnit>(
              isExpanded: true,
              value: _choice.unit,
              items: [
                for (final u in units)
                  DropdownMenuItem(value: u, child: Text(u.symbol)),
              ],
              onChanged: (u) {
                if (u != null && u != _choice.unit) {
                  _emit(convertChoice(_choice, u));
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Two dropdowns: a number and minutes / hours / days.
///
/// Reports the chosen span in MINUTES.
class SpanPicker extends StatefulWidget {
  const SpanPicker({
    super.key,
    required this.minutes,
    required this.onChanged,
    this.label = 'Wait',
  });

  final int minutes;
  final ValueChanged<int> onChanged;
  final String label;

  @override
  State<SpanPicker> createState() => _SpanPickerState();
}

class _SpanPickerState extends State<SpanPicker> {
  late SpanChoice _choice;

  @override
  void initState() {
    super.initState();
    _choice = spanFromMinutes(widget.minutes);
  }

  @override
  void didUpdateWidget(SpanPicker old) {
    super.didUpdateWidget(old);
    if (widget.minutes != _choice.totalMinutes) {
      _choice = spanFromMinutes(widget.minutes);
    }
  }

  void _emit(SpanChoice choice) {
    setState(() => _choice = choice);
    widget.onChanged(clampCooldownMinutes(choice.totalMinutes));
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _Field(
            label: widget.label,
            child: DropdownButton<int>(
              isExpanded: true,
              value: _choice.value,
              menuMaxHeight: 320,
              items: [
                for (final v in _choice.unit.options)
                  DropdownMenuItem(value: v, child: Text('$v')),
              ],
              onChanged: (v) {
                if (v != null) _emit(SpanChoice(v, _choice.unit));
              },
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: _Field(
            label: 'Unit',
            child: DropdownButton<SpanUnit>(
              isExpanded: true,
              value: _choice.unit,
              items: [
                for (final u in SpanUnit.values)
                  DropdownMenuItem(
                    value: u,
                    child: Text(u.label(_choice.value)),
                  ),
              ],
              onChanged: (u) {
                if (u != null && u != _choice.unit) {
                  _emit(convertSpanUnit(_choice, u));
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Outlined, labelled wrapper that makes a dropdown look like a form field.
class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(child: child),
    );
  }
}
