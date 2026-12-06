import 'package:flutter/material.dart';

/// FAB that centers the map on the user's current location.
class LocationFab extends StatelessWidget {
  const LocationFab({
    super.key,
    required this.onPressed,
    this.isLocating = false,
  });

  final VoidCallback onPressed;
  final bool isLocating;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: isLocating ? null : onPressed,
      tooltip: 'Go to my location',
      child: isLocating
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.my_location),
    );
  }
}
