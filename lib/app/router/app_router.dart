import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/entries/domain/models/entry.dart';
import '../../features/entries/domain/new_place_args.dart';
import '../../features/entries/presentation/screens/entries_screen.dart';
import '../../features/entries/presentation/screens/entry_edit_loader.dart';
import '../../features/entries/presentation/screens/entry_form_screen.dart';
import '../../features/map/presentation/screens/map_screen.dart';
import '../../features/reminders/presentation/screens/reminders_screen.dart';
import '../../features/settings/presentation/screens/map_legend_screen.dart';
import '../../features/settings/presentation/screens/reminder_log_screen.dart';
import '../../features/settings/presentation/screens/reminder_readiness_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/tags/presentation/screens/tags_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  // Listen to auth state so the router refreshes when sign-in changes.
  final authNotifier = _AuthNotifier(ref);

  return GoRouter(
    initialLocation: '/map',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);

      // While the auth stream hasn't emitted yet, stay put.
      if (authState.isLoading) return null;

      final isSignedIn = authState.valueOrNull != null;
      final location = state.uri.path;

      final isOnAuthRoute = location == '/onboarding' ||
          location == '/login' ||
          location == '/register';

      if (!isSignedIn && !isOnAuthRoute) return '/onboarding';
      if (isSignedIn && isOnAuthRoute) return '/map';
      return null;
    },
    routes: [
      // ── Auth routes (no shell / no bottom nav) ──────────────────────────
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // ── Authenticated routes (shell with bottom nav) ─────────────────────
      ShellRoute(
        builder: (context, state, child) => _MainShellScaffold(child: child),
        routes: [
          GoRoute(
            path: '/map',
            builder: (context, state) => const MapScreen(),
          ),
          GoRoute(
            path: '/entries',
            builder: (context, state) => const EntriesScreen(),
          ),
          GoRoute(
            path: '/reminders',
            builder: (context, state) => const RemindersScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),

      // ── Entry form routes (full-screen, outside shell) ────────────────────
      GoRoute(
        path: '/entries/new',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is NewPlaceArgs) {
            return EntryFormScreen(
              initialLocation: extra.location,
              initialTitle: extra.title,
              initialAddress: extra.address,
            );
          }
          return EntryFormScreen(initialLocation: extra as LatLng);
        },
      ),
      GoRoute(
        path: '/entries/:id/edit',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Entry) return EntryFormScreen(existingEntry: extra);
          // Opened without an Entry (for example from a notification tap):
          // look the place up by id.
          return EntryEditLoader(entryId: state.pathParameters['id']!);
        },
      ),

      // ── Settings sub-screens (full-screen, outside shell) ─────────────────
      GoRoute(
        path: '/settings/readiness',
        builder: (context, state) => const ReminderReadinessScreen(),
      ),
      GoRoute(
        path: '/settings/log',
        builder: (context, state) => const ReminderLogScreen(),
      ),
      GoRoute(
        path: '/settings/legend',
        builder: (context, state) => const MapLegendScreen(),
      ),
      GoRoute(
        path: '/settings/tags',
        builder: (context, state) => const TagsScreen(),
      ),
    ],
  );
});

/// Makes [GoRouter] re-evaluate its redirect when auth state changes.
class _AuthNotifier extends ChangeNotifier {
  _AuthNotifier(Ref ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
  }
}

class _MainShellScaffold extends StatelessWidget {
  const _MainShellScaffold({required this.child});

  final Widget child;

  int _selectedIndex(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    if (path.startsWith('/entries')) return 1;
    if (path.startsWith('/reminders')) return 2;
    if (path.startsWith('/settings')) return 3;
    return 0; // /map
  }

  void _onTap(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/map');
      case 1:
        context.go('/entries');
      case 2:
        context.go('/reminders');
      case 3:
        context.go('/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex(context),
        onDestinationSelected: (i) => _onTap(i, context),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.note_alt_outlined),
            selectedIcon: Icon(Icons.note_alt),
            label: 'Entries',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Reminders',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
