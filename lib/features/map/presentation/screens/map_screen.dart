import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../entries/domain/models/entry.dart';
import '../../../entries/domain/new_place_args.dart';
import '../../../entries/presentation/providers/entry_providers.dart';
import '../../../reminders/domain/reminder.dart';
import '../../../reminders/presentation/providers/reminder_providers.dart';
import '../../../search/domain/place_search.dart';
import '../../../search/presentation/widgets/place_search_bar.dart';
import '../../data/location_service.dart';
import '../providers/map_marker_providers.dart';
import '../providers/map_providers.dart';
import '../widgets/map_pin.dart';
import '../widgets/location_fab.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with WidgetsBindingObserver {
  final Completer<GoogleMapController> _mapControllerCompleter =
      Completer<GoogleMapController>();

  static const _worldView = CameraPosition(
    target: LatLng(0, 0),
    zoom: 2,
  );

  bool _hintDismissed = false;

  /// The place picked in the search box (shown with its own marker).
  PlaceSearchResult? _searchResult;

  /// Last known map center and zoom, used to rank search results by distance.
  ({double latitude, double longitude})? _cameraCenter;
  double _cameraZoom = 2;
  bool _isLocating = false;
  LocationProblem _problem = LocationProblem.none;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back from the phone's Settings: look again if there was a problem.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _problem != LocationProblem.none) {
      _locate();
    }
  }

  /// Finds the user's position, moves the map there, and records why not when
  /// it fails.
  Future<void> _locate() async {
    if (!mounted) return;
    setState(() => _isLocating = true);
    try {
      final result = await ref.read(locationServiceProvider).locate();
      if (!mounted) return;
      setState(() => _problem = result.problem);
      final position = result.position;
      if (position == null) return;
      final controller = await _mapControllerCompleter.future;
      await controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(position.latitude, position.longitude),
            zoom: 15,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  /// What tapping the banner or the location button does for each problem.
  Future<void> _fixLocationProblem() async {
    switch (_problem) {
      case LocationProblem.permissionDenied:
        _showPermissionSheet();
      case LocationProblem.servicesOff:
        await Geolocator.openLocationSettings();
      case LocationProblem.noFix:
      case LocationProblem.none:
        await _locate();
    }
  }

  String get _problemMessage {
    switch (_problem) {
      case LocationProblem.permissionDenied:
        return 'Location access is off. Tap to enable.';
      case LocationProblem.servicesOff:
        return 'Location services are turned off. Tap to open settings.';
      case LocationProblem.noFix:
        return "Can't find your location right now. Tap to try again.";
      case LocationProblem.none:
        return '';
    }
  }

  void _onMapTap(LatLng latLng) {
    FocusScope.of(context).unfocus();
    setState(() => _searchResult = null);
    context.push('/entries/new', extra: latLng);
  }

  Future<void> _onPlaceSelected(PlaceSearchResult result) async {
    setState(() => _searchResult = result);
    final controller = await _mapControllerCompleter.future;
    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(result.latitude, result.longitude), 16),
    );
  }

  void _saveSearchedPlace() {
    final result = _searchResult;
    if (result == null) return;
    context.push(
      '/entries/new',
      extra: NewPlaceArgs(
        location: LatLng(result.latitude, result.longitude),
        title: result.name,
        address: result.address,
      ),
    );
    setState(() => _searchResult = null);
  }

  /// Map center for ranking search results, or null while the map is still
  /// showing the whole world (nothing useful to bias towards).
  ({double latitude, double longitude})? _searchBias() =>
      _cameraZoom >= 5 ? _cameraCenter : null;

  Set<Marker> _buildMarkers(
    List<Entry> entries,
    Set<String> entriesWithReminder,
    Map<PinStyle, BitmapDescriptor>? icons,
  ) {
    return entries.map((entry) {
      final style = pinStyleFor(entry, entriesWithReminder.contains(entry.id));
      final snippet = entry.tags.isNotEmpty ? entry.tags.join(', ') : null;
      return Marker(
        markerId: MarkerId(entry.id),
        position: LatLng(entry.latitude, entry.longitude),
        icon: icons?[style] ?? BitmapDescriptor.defaultMarker,
        anchor: const Offset(0.5, 1.0),
        infoWindow: InfoWindow(title: entry.title, snippet: snippet),
        onTap: () => context.push('/entries/${entry.id}/edit', extra: entry),
      );
    }).toSet();
  }

  void _showPermissionSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Location access needed',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'MapMinder uses your location to show where you are on the map '
              'and to trigger reminders when you arrive at a saved place.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await Geolocator.openAppSettings();
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              child: const Text('Open Settings'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Not now'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Watch entries to display markers; fall back to empty on loading/error.
    final entries = ref.watch(entriesProvider).valueOrNull ?? const [];
    final withReminder = ref.watch(remindersProvider.select(
      (a) => {
        for (final r in a.valueOrNull ?? const <Reminder>[])
          if (r.enabled) r.entryId,
      },
    ));
    final icons = ref.watch(mapMarkerIconsProvider).valueOrNull;
    final markers = _buildMarkers(entries, withReminder, icons);
    final searched = _searchResult;
    if (searched != null) {
      markers.add(Marker(
        markerId: const MarkerId('search_result'),
        position: LatLng(searched.latitude, searched.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: InfoWindow(title: searched.name),
      ));
    }
    final topInset = MediaQuery.of(context).padding.top;

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _worldView,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            compassEnabled: true,
            zoomControlsEnabled: false,
            mapType: MapType.normal,
            markers: markers,
            onMapCreated: (controller) {
              if (!_mapControllerCompleter.isCompleted) {
                _mapControllerCompleter.complete(controller);
              }
            },
            onTap: _onMapTap,
            onCameraMove: (position) {
              _cameraCenter = (
                latitude: position.target.latitude,
                longitude: position.target.longitude,
              );
              _cameraZoom = position.zoom;
            },
          ),
          // Hint banner (sits just below the search box)
          if (!_hintDismissed)
            Positioned(
              top: topInset + 72,
              left: 16,
              right: 16,
              child: Material(
                borderRadius: BorderRadius.circular(8),
                elevation: 2,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Search above, or tap the map to save a place',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () =>
                            setState(() => _hintDismissed = true),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          // Permission denied banner
          if (_problem != LocationProblem.none)
            Positioned(
              bottom: 90,
              left: 16,
              right: 16,
              child: Material(
                borderRadius: BorderRadius.circular(8),
                elevation: 2,
                color: Theme.of(context).colorScheme.errorContainer,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _fixLocationProblem,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_off,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _problemMessage,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Search box (always on top)
          Positioned(
            top: topInset + 8,
            left: 12,
            right: 12,
            child: PlaceSearchBar(
              mapCenter: _searchBias,
              onPlaceSelected: _onPlaceSelected,
              onCleared: () => setState(() => _searchResult = null),
            ),
          ),
          // Card for the searched place
          if (searched != null)
            Positioned(
              left: 12,
              right: 88, // leaves room for the location button
              bottom: 16,
              child: _SearchedPlaceCard(
                result: searched,
                onSave: _saveSearchedPlace,
                onClose: () => setState(() => _searchResult = null),
              ),
            ),
        ],
      ),
      floatingActionButton: LocationFab(
        onPressed: _fixLocationProblem,
        isLocating: _isLocating,
      ),
    );
  }
}

/// Bottom card shown after picking a search result.
class _SearchedPlaceCard extends StatelessWidget {
  const _SearchedPlaceCard({
    required this.result,
    required this.onSave,
    required this.onClose,
  });

  final PlaceSearchResult result;
  final VoidCallback onSave;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      elevation: 6,
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    result.address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: onSave,
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: const Text('Save this place'),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
