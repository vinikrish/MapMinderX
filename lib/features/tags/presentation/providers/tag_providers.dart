import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/tag_settings_repository.dart';
import '../../domain/tag_settings.dart';

final tagSettingsRepositoryProvider =
    Provider<TagSettingsRepository>((ref) => TagSettingsRepository());

/// The signed-in user's tag colors and custom tags (defaults when signed out
/// or while loading).
final tagSettingsStreamProvider = StreamProvider<TagSettings>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const TagSettings());
  return ref.watch(tagSettingsRepositoryProvider).watch(user.uid);
});

final tagSettingsProvider = Provider<TagSettings>((ref) =>
    ref.watch(tagSettingsStreamProvider).valueOrNull ?? const TagSettings());
