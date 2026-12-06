import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/core/permissions/permission_service.dart';
import 'package:mapminder/features/entries/presentation/providers/entry_providers.dart';
import 'package:mapminder/features/reminders/domain/reminder.dart';
import 'package:mapminder/features/reminders/presentation/providers/reminder_providers.dart';
import 'package:mapminder/features/reminders/presentation/screens/reminders_screen.dart';
import 'package:mapminder/features/settings/presentation/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSync extends ReminderSyncController {
  @override
  ReminderSyncState build() => const ReminderSyncState.initial();
}

void main() {
  testWidgets('shows the empty state when there are no reminders',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        remindersProvider.overrideWith((ref) => Stream.value(<Reminder>[])),
        entriesProvider.overrideWith((ref) => Stream.value([])),
        permissionSnapshotProvider.overrideWith(
          (ref) async => const PermissionSnapshot(
            locationServiceEnabled: true,
            locationAccess: LocationAccess.always,
            locationPermanentlyDenied: false,
            notificationsGranted: true,
            notificationsPermanentlyDenied: false,
          ),
        ),
        reminderSyncControllerProvider.overrideWith(_FakeSync.new),
      ],
      child: const MaterialApp(home: RemindersScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No reminders yet'), findsOneWidget);
    expect(find.text('Open a saved place and turn on a reminder.'),
        findsOneWidget);
    // No enabled location reminders, so no status banner.
    expect(find.text('Location reminders are ready'), findsNothing);
  });
}
