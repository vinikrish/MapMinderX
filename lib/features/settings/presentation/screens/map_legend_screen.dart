import 'package:flutter/material.dart';

import '../../../../core/widgets/app_logo_title.dart';
import '../../../entries/domain/models/entry.dart';
import '../../../map/presentation/widgets/map_pin.dart';

/// Explains what the pins and symbols on the map mean.
class MapLegendScreen extends StatelessWidget {
  const MapLegendScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppLogoTitle(title: 'Map legend')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final tag in kDefaultTags)
            _LegendRow(
              leading: MapPinView(style: PinStyle(tag: tag)),
              label: tag,
            ),
          const _LegendRow(
            leading: MapPinView(style: PinStyle(hasReminderBadge: true)),
            label: 'Has a reminder turned on',
          ),
          const _LegendRow(
            leading: _CurrentLocationDot(),
            label: 'Your current location',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Text(
              'Tap any pin to open that place.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.leading, required this.label});

  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: ListTile(
        leading: SizedBox(width: 44, height: 56, child: Center(child: leading)),
        title: Text(label),
      ),
    );
  }
}

class _CurrentLocationDot extends StatelessWidget {
  const _CurrentLocationDot();

  @override
  Widget build(BuildContext context) {
    // The map draws your location as a blue dot with a white ring.
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: const Color(0xFF4285F4),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
      ),
    );
  }
}
