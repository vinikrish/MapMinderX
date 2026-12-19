import Flutter
import GoogleMaps
import UIKit
import UserNotifications
import native_geofence
import spoken_alert

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // The key comes from Info.plist (GMSApiKey = $(MAPS_API_KEY)), which is
    // filled from ios/Flutter/Secrets.xcconfig (not checked in).
    let mapsKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String ?? ""
    GMSServices.provideAPIKey(mapsKey)

    // native_geofence: this MUST run before the plugins are registered below,
    // and it must stay here (not in didInitializeImplicitFlutterEngine): a
    // geofence event can start the app in the background without any UI scene.
    // The callback registers plugins for that headless engine.
    NativeGeofencePlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }

    // flutter_local_notifications: show notifications while the app is in the
    // foreground and deliver tap responses to Dart.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    // Small places: resume precise tracking if iOS started the app in the
    // background (it was terminated); nothing happens without small places.
    SpokenAlertPlugin.applicationDidLaunch(launchOptions: launchOptions)

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // iOS 27 requires the UIScene lifecycle. Flutter creates its engine
  // implicitly and calls this once it is ready, so plugins are registered here.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

/// Scene delegate required by the UIScene lifecycle (see Info.plist,
/// UIApplicationSceneManifest).
class SceneDelegate: FlutterSceneDelegate {
}
