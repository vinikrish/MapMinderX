import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/entry_repository.dart';
import '../../domain/models/entry.dart';

/// Provides the [EntryRepository] singleton.
final entryRepositoryProvider = Provider<EntryRepository>((ref) {
  return FirestoreEntryRepository();
});

/// Streams the current user's non-deleted entries, newest first.
/// Emits an empty list when no user is signed in.
final entriesProvider = StreamProvider<List<Entry>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  return ref.watch(entryRepositoryProvider).watchEntries(user.uid);
});
