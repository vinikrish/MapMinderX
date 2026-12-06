import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_logo_title.dart';
import '../providers/entry_providers.dart';
import 'entry_form_screen.dart';

/// Opens the edit form for a place identified only by its id (for example
/// when the user taps a reminder notification).
class EntryEditLoader extends ConsumerWidget {
  const EntryEditLoader({super.key, required this.entryId});

  final String entryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(entriesProvider);

    return entries.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const AppLogoTitle(title: 'Loading…')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _Message(
        text: 'Could not load this place. Please try again.',
        onBack: () => _back(context),
      ),
      data: (list) {
        for (final entry in list) {
          if (entry.id == entryId) return EntryFormScreen(existingEntry: entry);
        }
        return _Message(
          text: 'This place is no longer saved.',
          onBack: () => _back(context),
        );
      },
    );
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/map');
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.onBack});

  final String text;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppLogoTitle(title: 'Saved place')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.tonal(onPressed: onBack, child: const Text('Back')),
            ],
          ),
        ),
      ),
    );
  }
}
