import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

/// How much location access the app currently has.
enum LocationAccess {
  /// No location permission.
  none,

  /// Only while the app is open. Not enough for reminders with the app closed.
  whileInUse,

  /// "Allow all the time" (Android) / "Always" (iOS). Required for reminders.
  always,
}

/// Snapshot of everything location and time reminders depend on.
class PermissionSnapshot {
  const PermissionSnapshot({
    required this.locationServiceEnabled,
    required this.locationAccess,
    required this.locationPermanentlyDenied,
    required this.notificationsGranted,
    required this.notificationsPermanentlyDenied,
  });

  final bool locationServiceEnabled;
  final LocationAccess locationAccess;
  final bool locationPermanentlyDenied;
  final bool notificationsGranted;
  final bool notificationsPermanentlyDenied;

  /// Everything needed for location reminders to fire with the app closed.
  bool get locationRemindersReady =>
      locationServiceEnabled &&
      locationAccess == LocationAccess.always &&
      notificationsGranted;

  /// Everything needed for time reminders.
  bool get timeRemindersReady => notificationsGranted;
}

/// Reads and requests OS permissions. Platform differences (Android 10/11+
/// background location, iOS two-step "Always") are handled by
/// permission_handler; callers only deal with [LocationAccess].
class PermissionService {
  const PermissionService();

  Future<PermissionSnapshot> snapshot() async {
    final serviceOn = await Geolocator.isLocationServiceEnabled();
    final whenInUse = await Permission.locationWhenInUse.status;
    final always = await Permission.locationAlways.status;
    final notifications = await Permission.notification.status;

    final access = always.isGranted
        ? LocationAccess.always
        : (whenInUse.isGranted
            ? LocationAccess.whileInUse
            : LocationAccess.none);

    return PermissionSnapshot(
      locationServiceEnabled: serviceOn,
      locationAccess: access,
      locationPermanentlyDenied:
          whenInUse.isPermanentlyDenied || always.isPermanentlyDenied,
      notificationsGranted: notifications.isGranted || notifications.isLimited,
      notificationsPermanentlyDenied: notifications.isPermanentlyDenied,
    );
  }

  /// Step 1 of location: access while the app is open.
  Future<bool> requestForegroundLocation() async {
    final status = await Permission.locationWhenInUse.request();
    return status.isGranted;
  }

  /// Step 2 of location: "Allow all the time" / "Always".
  ///
  /// Must be called only after foreground access is granted. On Android 11+
  /// the OS sends the user to the app's location settings to pick
  /// "Allow all the time"; the future completes when they return.
  Future<bool> requestBackgroundLocation() async {
    final status = await Permission.locationAlways.request();
    return status.isGranted;
  }

  Future<bool> requestNotifications() async {
    final status = await Permission.notification.request();
    return status.isGranted || status.isLimited;
  }

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  Future<void> openAppSettings() => openAppSettings_();
}

/// Indirection so the method above does not shadow the top-level function.
Future<bool> openAppSettings_() => openAppSettings();
