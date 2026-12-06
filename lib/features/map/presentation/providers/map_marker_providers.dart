import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../widgets/map_pin.dart';

/// Logical width of a pin on the map. Height follows the pin's proportions.
const double kMapPinLogicalWidth = 44;

/// All pin images, drawn once. Until it finishes the map uses the default
/// marker.
final mapMarkerIconsProvider =
    FutureProvider<Map<PinStyle, BitmapDescriptor>>((ref) async {
  final icons = <PinStyle, BitmapDescriptor>{};
  for (final style in PinStyle.all) {
    final png = await renderPinPng(style, pixelRatio: 3);
    icons[style] = BitmapDescriptor.bytes(
      png,
      width: kMapPinLogicalWidth,
      height: kMapPinLogicalWidth * kMapPinSize.height / kMapPinSize.width,
    );
  }
  return icons;
});
