import 'package:flutter/material.dart';

import '../../domain/tag_settings.dart';

/// Small read-only colored tag (Entries list).
class TagPill extends StatelessWidget {
  const TagPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: onTagColor(color), fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Selectable colored tag (entry form).
class TagFilterChip extends StatelessWidget {
  const TagFilterChip({
    super.key,
    required this.label,
    required this.color,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final Color color;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: true,
      checkmarkColor: onTagColor(color),
      selectedColor: color,
      labelStyle: TextStyle(color: selected ? onTagColor(color) : null),
      avatar: selected
          ? null
          : CircleAvatar(backgroundColor: color, radius: 6),
      side: BorderSide(color: color, width: 1.5),
    );
  }
}

/// Lets the user pick one of [kTagPalette]. Returns the chosen color.
Future<Color?> showTagColorPicker(BuildContext context,
    {Color? current, String title = 'Tag color'}) {
  return showDialog<Color>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final c in kTagPalette)
            InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(ctx).pop(c),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: c.toARGB32() == current?.toARGB32()
                        ? Theme.of(ctx).colorScheme.onSurface
                        : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: c.toARGB32() == current?.toARGB32()
                    ? Icon(Icons.check, color: onTagColor(c))
                    : null,
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}

/// "Add yours": a text field (max [kCustomTagMaxChars]), a color button and
/// an Add button. [onAdd] returns an error message, or null when added.
class AddCustomTagField extends StatefulWidget {
  const AddCustomTagField({super.key, required this.onAdd});

  final Future<String?> Function(String name, Color color) onAdd;

  @override
  State<AddCustomTagField> createState() => _AddCustomTagFieldState();
}

class _AddCustomTagFieldState extends State<AddCustomTagField> {
  final _controller = TextEditingController();
  /// No color until the user picks one.
  Color? _color;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_busy) return;
    var color = _color;
    if (color == null) {
      // No color yet: ask for one first, then add.
      color = await showTagColorPicker(context, title: 'Pick a tag color');
      if (color == null || !mounted) return;
      setState(() => _color = color);
    }
    setState(() => _busy = true);
    final error = await widget.onAdd(_controller.text, color);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      if (error == null) {
        _controller.clear();
        _color = null; // the next tag gets its own color
      }
    });
  }

  Future<void> _pickColor() async {
    final picked = await showTagColorPicker(context, current: _color);
    if (picked != null && mounted) setState(() => _color = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: IconButton(
            tooltip: 'Pick a tag color',
            onPressed: _pickColor,
            icon: _color == null
                ? const Icon(Icons.palette_outlined)
                : CircleAvatar(backgroundColor: _color, radius: 12),
          ),
        ),
        Expanded(
          child: TextField(
            controller: _controller,
            maxLength: kCustomTagMaxChars,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _add(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: 'Add yours',
              hintText: 'e.g. Coffee',
              errorText: _error,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 4),
          child: IconButton.filledTonal(
            tooltip: 'Add tag',
            onPressed: _busy ? null : _add,
            icon: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}
