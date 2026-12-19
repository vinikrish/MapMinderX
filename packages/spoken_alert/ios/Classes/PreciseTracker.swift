import CoreLocation
import Foundation
import UIKit
import UserNotifications

/// iOS: precise arrival detection for small places.
///
/// iOS region monitoring uses low-power positioning (cell, Wi-Fi) and often
/// misses small areas while driving. Map Minder therefore registers small
/// places with iOS as a bigger "warning" area. When the user enters one, the
/// app calls [start], and this class follows the position with GPS (it keeps
/// running in the background while location updates arrive) and posts the
/// reminder when the user is inside the place's real distance.
///
/// The rules match the Dart handler: notify only on outside -> inside (or
/// unknown -> inside while moving), respect the cooldown, play the spoken
/// recording when the speech setting allows it, and space several reminders
/// apart, oldest place first. Fires are stored so the app can add them to
/// its activity log and cooldowns ([takeFires]).
final class PreciseTracker: NSObject, CLLocationManagerDelegate {
  static let shared = PreciseTracker()

  struct Place: Codable {
    var id: String
    var entryId: String
    var lat: Double
    var lng: Double
    var radius: Double
    var outer: Double
    var createdAtMs: Int64
    var title: String
    var body: String
    var payload: String
    var notificationId: Int
    var speechSound: String?
    var speechMs: Int
    /// "off", "car" or "always".
    var speakMode: String
    /// Sound file for the chime, or nil for the system default sound.
    var chime: String?
    var chimeMs: Int
    var cooldownSec: Int
    var lastFiredMs: Int64?
    /// "inside", "outside" or nil (unknown), from the app's database.
    var presence: String?
  }

  private struct State: Codable {
    var inside: [String: Bool] = [:]
    var lastFiredMs: [String: Int64] = [:]
    var fires: [[String: String]] = []
  }

  private static let placesKey = "mm.precise.places"
  private static let stateKey = "mm.precise.state"
  /// Stop when no small place has been within reach for this long.
  private static let idleStop: TimeInterval = 180
  /// Never track longer than this per start (battery).
  private static let maxRun: TimeInterval = 20 * 60
  private static let maxAccuracy: CLLocationAccuracy = 100
  private static let gap: TimeInterval = 0.8

  private let manager = CLLocationManager()
  private var places: [Place] = []
  private var state = State()
  private var running = false
  /// Low-power mode between places: keeps iOS from suspending the app, so
  /// precise GPS can take over near a place even in the background. It must
  /// be started while the app is in the foreground (Apple).
  private var precise = false
  private var startedAt = Date.distantPast
  private var lastNearAt = Date.distantPast
  private var nextFreeAt = Date.distantPast
  /// iOS 17+: keeps the app allowed to receive location updates in the
  /// background. It can only be STARTED while the app is in the foreground
  /// (Apple), so it is created when the app syncs and kept alive.
  private var backgroundSession: AnyObject?
  /// Fallback when there is no session (app relaunched in the background).
  private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

  private override init() {
    super.init()
    manager.delegate = self
    load()
    // Remove leftovers of earlier test builds' diagnostics.
    if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
      for f in ["precise_debug.txt", "recorder_debug.txt"] {
        try? FileManager.default.removeItem(at: docs.appendingPathComponent(f))
      }
    }
  }

  // MARK: API (called on the main thread from the plugin)

  /// Replaces the list of small places (from the app's sync).
  func setPlaces(_ list: [Place]) {
    for p in list {
      if state.inside[p.id] == nil, let presence = p.presence {
        state.inside[p.id] = presence == "inside"
      }
      if let dart = p.lastFiredMs, dart > (state.lastFiredMs[p.id] ?? 0) {
        state.lastFiredMs[p.id] = dart
      }
    }
    let ids = Set(list.map { $0.id })
    state.inside = state.inside.filter { ids.contains($0.key) }
    places = list
    save()
    if places.isEmpty {
      stop("no places")
      endBackgroundSession()
      stopRelaunchTrigger()
    } else {
      ensureBackgroundSession()
      if UIApplication.shared.applicationState != .background { startLowPower() }
      startRelaunchTrigger()
    }
  }

  /// Called at every app launch (AppDelegate), including when iOS starts the
  /// app in the background after it was terminated (reboot, memory pressure)
  /// for a location event. Without this, small places lost precise tracking
  /// until the user opened the app again.
  func resumeAfterLaunch(forLocation: Bool) {
    guard !places.isEmpty else { return }
    // iOS 17+: a background activity session that was active when the app
    // was terminated may be re-created right after the relaunch (Apple).
    if backgroundSession == nil, #available(iOS 17.0, *) {
      backgroundSession = CLBackgroundActivitySession()
    }
    startLowPower()
    startRelaunchTrigger()
    // During launch the app state is not settled yet (scenes connect
    // later), so decide a moment later whether this was a background start.
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
      guard let self, UIApplication.shared.applicationState == .background else { return }
      self.addNote(
        "iOS restarted Map Minder in the background"
          + (forLocation ? " for a location event" : "")
          + "; precise tracking resumed for \(self.places.count) small "
          + (self.places.count == 1 ? "place." : "places."))
    }
  }

  /// Significant location changes (about 500 m) make iOS relaunch the app
  /// if it was terminated, so precise tracking can resume. Low power: it
  /// uses cell and Wi-Fi changes, not GPS.
  private func startRelaunchTrigger() {
    guard CLLocationManager.significantLocationChangeMonitoringAvailable() else { return }
    manager.startMonitoringSignificantLocationChanges()
  }

  private func stopRelaunchTrigger() {
    manager.stopMonitoringSignificantLocationChanges()
  }

  // MARK: Notes for the app's activity log

  private static let notesKey = "mm.bg.notes"

  private func addNote(_ text: String) {
    let d = UserDefaults.standard
    var notes = d.array(forKey: Self.notesKey) as? [[String: String]] ?? []
    notes.append([
      "atMs": String(Int64(Date().timeIntervalSince1970 * 1000)), "text": text,
    ])
    if notes.count > 20 { notes.removeFirst(notes.count - 20) }
    d.set(notes, forKey: Self.notesKey)
  }

  /// Notes since the last call: [{atMs, text}].
  func takeNotes() -> [[String: String]] {
    let d = UserDefaults.standard
    let notes = d.array(forKey: Self.notesKey) as? [[String: String]] ?? []
    d.removeObject(forKey: Self.notesKey)
    return notes
  }

  private func startLowPower() {
    manager.allowsBackgroundLocationUpdates = true
    manager.pausesLocationUpdatesAutomatically = false
    if !precise {
      manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
      manager.distanceFilter = 500
    }
    if !running {
      manager.startUpdatingLocation()
      running = true
    }
  }

  private func setPrecise(_ on: Bool) {
    precise = on
    manager.desiredAccuracy = on ? kCLLocationAccuracyBest : kCLLocationAccuracyThreeKilometers
    manager.distanceFilter = on ? 10 : 500
    manager.activityType = on ? .automotiveNavigation : .other
  }

  /// Creates the background activity session if possible (foreground only).
  private func ensureBackgroundSession() {
    guard backgroundSession == nil else { return }
    guard UIApplication.shared.applicationState != .background else { return }
    if #available(iOS 17.0, *) {
      backgroundSession = CLBackgroundActivitySession()
    }
  }

  private func endBackgroundSession() {
    if #available(iOS 17.0, *) {
      (backgroundSession as? CLBackgroundActivitySession)?.invalidate()
    }
    backgroundSession = nil
  }

  private func beginFallbackTask() {
    guard backgroundTask == .invalid else { return }
    backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "MapMinderPrecise") {
      [weak self] in self?.endFallbackTask()
    }
  }

  private func endFallbackTask() {
    guard backgroundTask != .invalid else { return }
    UIApplication.shared.endBackgroundTask(backgroundTask)
    backgroundTask = .invalid
  }

  /// Starts (or extends) precise tracking.
  func start() {
    guard !places.isEmpty else { return }
    let now = Date()
    startedAt = now
    lastNearAt = now
    // Without a session (app relaunched in the background) iOS only gives a
    // short time; ask for the extended background time as a fallback.
    if !running { beginFallbackTask() }
    setPrecise(true)
    if running { return }
    manager.allowsBackgroundLocationUpdates = true
    manager.pausesLocationUpdatesAutomatically = false
    manager.startUpdatingLocation()
    running = true
  }

  /// Fires since the last call: [{id, atMs, spoken}].
  func takeFires() -> [[String: String]] {
    let fires = state.fires
    state.fires = []
    save()
    return fires
  }

  var isRunning: Bool { running }

  // MARK: Tracking

  /// Ends precise mode. Keeps low-power tracking if places exist; stops
  /// completely when there are none.
  private func stop(_ why: String = "") {
    guard running else { return }
    if !places.isEmpty && why != "no places" {
      if precise { setPrecise(false) }
      endFallbackTask()
      return
    }
    manager.stopUpdatingLocation()
    running = false
    precise = false
    endFallbackTask()
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let loc = locations.last else { return }
    let now = Date()
    guard precise else { return }  // low-power fixes are not used
    if now.timeIntervalSince(startedAt) > Self.maxRun {
      stop("maxRun")
      return
    }
    guard loc.horizontalAccuracy > 0, loc.horizontalAccuracy <= Self.maxAccuracy else {
      if now.timeIntervalSince(lastNearAt) > Self.idleStop { stop("idle-badacc") }
      return
    }
    let moving = loc.speed >= 1.5
    var arrivals: [Place] = []
    for p in places {
      let d = loc.distance(from: CLLocation(latitude: p.lat, longitude: p.lng))
      if d <= p.outer + 300 { lastNearAt = now }
      let wasInside = state.inside[p.id]
      if d <= p.radius {
        state.inside[p.id] = true
        let arrived = wasInside == false || (wasInside == nil && moving)
        if arrived && !inCooldown(p, now: now) { arrivals.append(p) }
      } else if d > p.radius + max(30, loc.horizontalAccuracy) {
        state.inside[p.id] = false
      }
    }
    arrivals.sort { $0.createdAtMs < $1.createdAtMs }
    for p in arrivals { fire(p, now: now) }
    save()
    if now.timeIntervalSince(lastNearAt) > Self.idleStop { stop("idle") }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    // Keep going; a single failed fix is normal.
  }

  private func inCooldown(_ p: Place, now: Date) -> Bool {
    guard let last = state.lastFiredMs[p.id] else { return false }
    let elapsed = now.timeIntervalSince1970 * 1000 - Double(last)
    return elapsed < Double(p.cooldownSec) * 1000
  }

  private func fire(_ p: Place, now: Date) {
    let speak = p.speakMode == "always"
      || (p.speakMode == "car" && SpokenAlertPlugin.isCarAudioConnected())
    let speech = speak ? p.speechSound : nil

    let content = UNMutableNotificationContent()
    content.title = p.title
    content.body = p.body
    if let speech {
      content.sound = UNNotificationSound(named: UNNotificationSoundName(speech))
    } else if let chime = p.chime {
      content.sound = UNNotificationSound(named: UNNotificationSoundName(chime))
    } else {
      content.sound = .default
    }
    if #available(iOS 15.0, *) { content.interruptionLevel = .timeSensitive }
    // Same keys as flutter_local_notifications, so taps open the place and
    // foreground presentation works like the app's other reminders.
    content.userInfo = [
      "NotificationId": NSNumber(value: p.notificationId),
      "title": p.title,
      "presentAlert": true, "presentSound": true, "presentBadge": false,
      "presentBanner": true, "presentList": true,
      "payload": p.payload,
    ]

    let delay = max(0, nextFreeAt.timeIntervalSince(now))
    let trigger: UNNotificationTrigger? =
      delay > 0.5 ? UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false) : nil
    let request = UNNotificationRequest(
      identifier: String(p.notificationId), content: content, trigger: trigger)
    UNUserNotificationCenter.current().add(request)

    let soundMs = speech != nil ? p.speechMs : p.chimeMs
    nextFreeAt = now.addingTimeInterval(delay + Double(soundMs) / 1000 + Self.gap)
    let atMs = Int64(now.addingTimeInterval(delay).timeIntervalSince1970 * 1000)
    state.lastFiredMs[p.id] = atMs
    state.fires.append([
      "id": p.id, "atMs": String(atMs), "spoken": speech != nil ? "1" : "0",
    ])
  }

  // MARK: Persistence (survives the app being relaunched in the background)

  private func load() {
    let d = UserDefaults.standard
    if let data = d.data(forKey: Self.placesKey),
      let list = try? JSONDecoder().decode([Place].self, from: data)
    {
      places = list
    }
    if let data = d.data(forKey: Self.stateKey),
      let s = try? JSONDecoder().decode(State.self, from: data)
    {
      state = s
    }
  }

  private func save() {
    let d = UserDefaults.standard
    if let data = try? JSONEncoder().encode(places) { d.set(data, forKey: Self.placesKey) }
    if let data = try? JSONEncoder().encode(state) { d.set(data, forKey: Self.stateKey) }
  }
}
