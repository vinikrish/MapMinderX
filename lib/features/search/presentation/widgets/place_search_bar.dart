import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/place_search.dart';
import '../providers/place_search_providers.dart';

/// Search box with live suggestions, styled like Google Maps.
///
/// Shows suggestions as the user types. When one is picked, it is resolved to
/// coordinates and handed to [onPlaceSelected].
class PlaceSearchBar extends ConsumerStatefulWidget {
  const PlaceSearchBar({
    super.key,
    required this.onPlaceSelected,
    required this.mapCenter,
    this.onCleared,
  });

  final ValueChanged<PlaceSearchResult> onPlaceSelected;

  /// Current map center as (latitude, longitude), or null when unknown.
  /// Nearby results are ranked first.
  final ({double latitude, double longitude})? Function() mapCenter;

  /// Called when the user clears the box with the X button.
  final VoidCallback? onCleared;

  @override
  ConsumerState<PlaceSearchBar> createState() => _PlaceSearchBarState();
}

class _PlaceSearchBarState extends ConsumerState<PlaceSearchBar> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final center = widget.mapCenter();
    ref.read(placeSearchControllerProvider.notifier).onQueryChanged(
          value,
          nearLatitude: center?.latitude,
          nearLongitude: center?.longitude,
        );
  }

  Future<void> _pick(PlaceSuggestion suggestion) async {
    _focus.unfocus();
    final result = await ref
        .read(placeSearchControllerProvider.notifier)
        .select(suggestion);
    if (result == null || !mounted) return;
    _text.text = result.name;
    widget.onPlaceSelected(result);
  }

  void _clear() {
    _text.clear();
    ref.read(placeSearchControllerProvider.notifier).clear();
    widget.onCleared?.call();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(placeSearchControllerProvider);
    final scheme = Theme.of(context).colorScheme;

    final showPanel = _focus.hasFocus || search.suggestions.isNotEmpty;
    final panel = showPanel ? _buildPanel(context, search) : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          elevation: 4,
          color: scheme.surface,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(Icons.search, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  onChanged: (v) {
                    _onChanged(v);
                    setState(() {});
                  },
                  onTap: () => setState(() {}),
                  textInputAction: TextInputAction.search,
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    hintText: 'Search for a place or address',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              if (search.isResolving)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (_text.text.isNotEmpty)
                IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: _clear,
                )
              else
                const SizedBox(width: 12),
            ],
          ),
        ),
        if (search.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (panel != null) panel,
      ],
    );
  }

  Widget? _buildPanel(BuildContext context, PlaceSearchState search) {
    final scheme = Theme.of(context).colorScheme;

    Widget? content;
    if (search.failure != null) {
      content = _Message(
        icon: search.failure == PlaceSearchFailure.network
            ? Icons.wifi_off
            : Icons.search_off,
        text: search.failure == PlaceSearchFailure.network
            ? 'You appear to be offline. Search needs an internet '
                'connection. You can still tap the map.'
            : "Search isn't available right now. You can still tap the map "
                'to save a place.',
      );
    } else if (search.suggestions.isNotEmpty) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in search.suggestions)
            ListTile(
              dense: true,
              leading: Icon(Icons.place_outlined, color: scheme.primary),
              title: Text(s.primaryText,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: s.secondaryText.isEmpty
                  ? null
                  : Text(s.secondaryText,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => _pick(s),
            ),
        ],
      );
    } else if (search.hasNoMatches) {
      content = const _Message(
        icon: Icons.search_off,
        text: 'No matching places. Try a different name or address.',
      );
    }
    if (content == null) return null;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Material(
        elevation: 4,
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}
