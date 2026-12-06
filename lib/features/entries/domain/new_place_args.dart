import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Starting values for the "new place" form when the place came from search.
class NewPlaceArgs {
  const NewPlaceArgs({required this.location, this.title, this.address});

  final LatLng location;

  /// Suggested title (the searched place's name).
  final String? title;

  /// Readable address, saved with the place.
  final String? address;
}
