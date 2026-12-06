import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/reminders/presentation/providers/reminder_providers.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class MapMinderApp extends ConsumerWidget {
  const MapMinderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    // Keeps reminder syncing (geofences + scheduled notifications) alive for
    // the whole app lifetime without rebuilding this widget on every sync.
    ref.listen(reminderSyncControllerProvider, (_, __) {});

    // Open the place when a notification is tapped. If the user is not signed
    // in yet (cold start), wait until they are.
    void openPendingNotification() {
      final entryId = ref.read(notificationTapProvider);
      final user = ref.read(currentUserProvider);
      if (entryId == null || user == null) return;
      ref.read(notificationTapProvider.notifier).state = null;
      router.push('/entries/$entryId/edit');
    }

    ref.listen<String?>(
        notificationTapProvider, (_, __) => openPendingNotification());
    ref.listen(authStateProvider, (_, __) => openPendingNotification());

    return MaterialApp.router(
      title: 'MapMinder',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
