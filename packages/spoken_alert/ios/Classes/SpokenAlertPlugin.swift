import AVFoundation
import Flutter
import UIKit

/// Speaks reminder text as a voice prompt. Other audio is ducked while
/// speaking. Audio follows the current route, so with CarPlay or a Bluetooth
/// car stereo it plays through the car speakers.
public class SpokenAlertPlugin: NSObject, FlutterPlugin, AVSpeechSynthesizerDelegate {
  private let synthesizer = AVSpeechSynthesizer()
  private var pending: FlutterResult?
  private var pendingUtterance: AVSpeechUtterance?
  private var timeoutWork: DispatchWorkItem?

  /// Call from the app delegate's didFinishLaunching, on every launch. If iOS
  /// started the app in the background (location event after the app was
  /// terminated), precise tracking for small places resumes right away.
  public static func applicationDidLaunch(
    launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) {
    let forLocation = launchOptions?[.location] != nil
    PreciseTracker.shared.resumeAfterLaunch(forLocation: forLocation)
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.mapminder/spoken_alert", binaryMessenger: registrar.messenger())
    let instance = SpokenAlertPlugin()
    instance.synthesizer.delegate = instance
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isCarAudioConnected":
      result(Self.isCarAudioConnected())
    case "speak":
      let text = (call.arguments as? [String: Any])?["text"] as? String ?? ""
      if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        result(FlutterError(code: "empty_text", message: "Nothing to speak.", details: nil))
      } else {
        speak(text, result: result)
      }
    case "prepareSpeechSound":
      let text = (call.arguments as? [String: Any])?["text"] as? String ?? ""
      SpeechSoundRecorder.shared.prepare(text) { name in result(name) }
    case "voiceInfo":
      result(SpeechVoice.describe())
    case "setPrecisePlaces":
      let list = (call.arguments as? [String: Any])?["places"] as? [[String: Any]] ?? []
      do {
        let data = try JSONSerialization.data(withJSONObject: list)
        let places = try JSONDecoder().decode([PreciseTracker.Place].self, from: data)
        PreciseTracker.shared.setPlaces(places)
        result(places.count)
      } catch {
        result(FlutterError(code: "bad_places", message: "\(error)", details: nil))
      }
    case "startPreciseTracking":
      PreciseTracker.shared.start()
      result(PreciseTracker.shared.isRunning)
    case "takePreciseFires":
      result(PreciseTracker.shared.takeFires())
    case "takeBackgroundNotes":
      result(PreciseTracker.shared.takeNotes())
    case "carAudioTest", "backgroundStatus":
      // Android only.
      result(nil)
    case "openAppBatterySettings":
      result(false)
    case "shareText":
      let args = call.arguments as? [String: Any]
      let text = args?["text"] as? String ?? ""
      let subject = args?["subject"] as? String ?? ""
      result(Self.share(text: text, subject: subject))
    case "soundDurationMs":
      let name = (call.arguments as? [String: Any])?["name"] as? String ?? ""
      result(SpeechSoundRecorder.shared.durationMs(name))
    case "existingSpeechSound":
      let text = (call.arguments as? [String: Any])?["text"] as? String ?? ""
      result(SpeechSoundRecorder.shared.existing(text))
    case "deleteSpeechSounds":
      let keep = (call.arguments as? [String: Any])?["keep"] as? [String] ?? []
      SpeechSoundRecorder.shared.deleteAll(except: Set(keep))
      result(nil)
    case "scheduleSpeech", "scheduleTestSpeech":
      // Android only. iOS uses recorded notification sounds instead.
      result(0)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Opens the share sheet (Mail, Messages, ...) with [text].
  private static func share(text: String, subject: String) -> Bool {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    guard let window = scenes.flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) ?? scenes.first?.windows.first,
      var top = window.rootViewController
    else { return false }
    while let presented = top.presentedViewController { top = presented }
    let vc = UIActivityViewController(activityItems: [text], applicationActivities: nil)
    vc.setValue(subject, forKey: "subject")
    if let pop = vc.popoverPresentationController {  // iPad
      pop.sourceView = top.view
      pop.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
      pop.permittedArrowDirections = []
    }
    top.present(vc, animated: true)
    return true
  }

  /// "carplay", "bluetooth", "headphones" or "speaker" (activity log).
  static func currentRouteName() -> String {
    let outputs = AVAudioSession.sharedInstance().currentRoute.outputs.map { $0.portType }
    if outputs.contains(.carAudio) { return "carplay" }
    if outputs.contains(where: { [.bluetoothA2DP, .bluetoothHFP, .bluetoothLE].contains($0) }) {
      return "bluetooth"
    }
    if outputs.contains(where: { [.headphones, .usbAudio].contains($0) }) { return "headphones" }
    return "speaker"
  }

  static func isCarAudioConnected() -> Bool {
    let carPorts: Set<AVAudioSession.Port> = [
      .carAudio, .bluetoothA2DP, .bluetoothHFP, .bluetoothLE, .usbAudio,
    ]
    return AVAudioSession.sharedInstance().currentRoute.outputs.contains {
      carPorts.contains($0.portType)
    }
  }

  private func speak(_ text: String, result: @escaping FlutterResult) {
    if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
    finish(FlutterError(code: "interrupted", message: "A newer reminder is speaking.", details: nil))
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(
        .playback, mode: .voicePrompt,
        options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
      try session.setActive(true)
    } catch {
      result(FlutterError(code: "audio_session", message: "\(error)", details: nil))
      return
    }
    pending = result
    let work = DispatchWorkItem { [weak self] in
      self?.synthesizer.stopSpeaking(at: .immediate)
      self?.finish(FlutterError(code: "timeout", message: "Speech did not finish in time.", details: nil))
    }
    timeoutWork = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: work)
    let utterance = SpeechVoice.utterance(text)
    pendingUtterance = utterance
    synthesizer.speak(utterance)
  }

  private func finish(_ value: Any?) {
    timeoutWork?.cancel()
    timeoutWork = nil
    guard let result = pending else { return }
    pending = nil
    pendingUtterance = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    result(value)
  }

  public func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) {
    guard u === pendingUtterance else { return }
    finish(["focus": true, "route": Self.currentRouteName()])
  }

  public func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) {
    guard u === pendingUtterance else { return }
    finish(FlutterError(code: "cancelled", message: "Speech was cancelled.", details: nil))
  }
}

/// Records spoken text into Library/Sounds so it can be used as a local
/// notification sound. iOS never runs app code at a scheduled time, so for
/// date/time reminders the speech itself is the notification sound.
/// iOS plays at most 30 seconds of a notification sound.
final class SpeechSoundRecorder {
  static let shared = SpeechSoundRecorder()
  private static let prefix = "mm_speech_"
  private static let maxSeconds = 29.0

  private var active: [String: (AVSpeechSynthesizer, [(String?) -> Void])] = [:]

  private var soundsDir: URL? {
    guard let lib = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first
    else { return nil }
    let dir = lib.appendingPathComponent("Sounds", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir
  }

  /// Stable name for [text] (FNV-1a; Swift's hashValue changes per launch).
  /// Includes the voice, so recordings are redone when a better voice is
  /// installed (old files are deleted by deleteAll(except:)).
  static func fileName(for text: String) -> String {
    var hash: UInt64 = 0xcbf29ce484222325
    let key = text + "|" + (SpeechVoice.best()?.identifier ?? "default") + "|v5"
    for byte in key.utf8 {
      hash ^= UInt64(byte)
      hash = hash &* 0x100000001b3
    }
    return "\(prefix)\(String(hash, radix: 16)).caf"
  }

  /// Keeps the app running briefly when the screen is locked mid-recording.
  private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

  private func updateBackgroundTask() {
    if !active.isEmpty && backgroundTask == .invalid {
      backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "MapMinderRecording") {
        [weak self] in
        guard let self else { return }
        UIApplication.shared.endBackgroundTask(self.backgroundTask)
        self.backgroundTask = .invalid
      }
    } else if active.isEmpty && backgroundTask != .invalid {
      UIApplication.shared.endBackgroundTask(backgroundTask)
      backgroundTask = .invalid
    }
  }

  /// Records [text]. Enhanced / Premium voices deliver the audio in pieces
  /// with empty buffers between sentences, so an empty buffer is NOT the end:
  /// the recording ends when the synthesizer reports the utterance finished,
  /// or 1.5 s after an empty buffer with no more audio (25 s safety limit).
  /// The result is normalized so quiet voices are as loud as others.
  func prepare(_ text: String, completion: @escaping (String?) -> Void) {
    DispatchQueue.main.async {
      let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !trimmed.isEmpty, let dir = self.soundsDir else { completion(nil); return }
      let name = Self.fileName(for: trimmed)
      let url = dir.appendingPathComponent(name)
      if FileManager.default.fileExists(atPath: url.path) { completion(name); return }
      if var entry = self.active[name] {
        entry.1.append(completion)
        self.active[name] = entry
        return
      }
      let synth = AVSpeechSynthesizer()
      let watcher = RecordingWatcher()
      synth.delegate = watcher
      self.active[name] = (synth, [completion])
      self.watchers[name] = watcher
      self.updateBackgroundTask()

      var samples: [Float] = []
      var sampleRate: Double = 0
      var finished = false
      var quietTimer: DispatchWorkItem?
      let utterance = SpeechVoice.utterance(trimmed)

      let finish: () -> Void = {
        DispatchQueue.main.async {
          if finished { return }
          finished = true
          quietTimer?.cancel()
          var result: String? = nil
          if !samples.isEmpty && sampleRate > 0,
            Self.writeNormalized(samples, sampleRate: sampleRate, to: url)
          {
            result = name
          }
          let callbacks = self.active[name]?.1 ?? []
          self.active[name] = nil
          self.watchers[name] = nil
          self.updateBackgroundTask()
          callbacks.forEach { $0(result) }
        }
      }
      watcher.onFinish = { u in
        guard u === utterance else { return }
        // The last audio piece can arrive just after "finished": wait a bit.
        DispatchQueue.main.async {
          quietTimer?.cancel()
          let work = DispatchWorkItem { finish() }
          quietTimer = work
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
        }
      }

      synth.write(utterance) { buffer in
        guard let pcm = buffer as? AVAudioPCMBuffer else { return }
        let chunk = Self.monoFloats(pcm)
        let rate = pcm.format.sampleRate
        DispatchQueue.main.async {
          if finished { return }
          quietTimer?.cancel()
          if chunk.isEmpty {
            // Possibly the end, possibly a gap between sentences.
            let work = DispatchWorkItem { finish() }
            quietTimer = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
            return
          }
          sampleRate = rate
          if Double(samples.count) < Self.maxSeconds * rate {
            samples.append(contentsOf: chunk)
          }
        }
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 25) { finish() }
    }
  }

  private var watchers: [String: RecordingWatcher] = [:]

  /// Mono float samples of a PCM buffer (empty if it has no frames).
  private static func monoFloats(_ pcm: AVAudioPCMBuffer) -> [Float] {
    let n = Int(pcm.frameLength)
    guard n > 0 else { return [] }
    if let f = pcm.floatChannelData {
      return Array(UnsafeBufferPointer(start: f[0], count: n))
    }
    if let i = pcm.int16ChannelData {
      return UnsafeBufferPointer(start: i[0], count: n).map { Float($0) / 32768 }
    }
    if let i = pcm.int32ChannelData {
      return UnsafeBufferPointer(start: i[0], count: n).map { Float($0) / 2147483648 }
    }
    return []
  }

  /// Writes 16-bit PCM CAF, scaled so the loudest sample is about -1 dBFS
  /// (at most 4x louder). Writes to a temp file first, then moves it.
  private static func writeNormalized(_ samples: [Float], sampleRate: Double, to url: URL) -> Bool {
    let peak = samples.reduce(Float(0)) { max($0, abs($1)) }
    guard peak > 0.0005 else { return false }  // silence: do not save
    let gain = min(Float(4), Float(0.89) / peak)
    guard
      let format = AVAudioFormat(
        commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: 1, interleaved: false),
      let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
      let out = buffer.floatChannelData
    else { return false }
    buffer.frameLength = AVAudioFrameCount(samples.count)
    for (i, v) in samples.enumerated() { out[0][i] = max(-1, min(1, v * gain)) }
    let tmp = url.appendingPathExtension("tmp")
    try? FileManager.default.removeItem(at: tmp)
    let settings: [String: Any] = [
      AVFormatIDKey: kAudioFormatLinearPCM,
      AVSampleRateKey: sampleRate,
      AVNumberOfChannelsKey: 1,
      AVLinearPCMBitDepthKey: 16,
      AVLinearPCMIsFloatKey: false,
      AVLinearPCMIsBigEndianKey: false,
    ]
    do {
      var file: AVAudioFile? = try AVAudioFile(
        forWriting: tmp, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
      try file?.write(from: buffer)
      file = nil  // close
      try? FileManager.default.removeItem(at: url)
      try FileManager.default.moveItem(at: tmp, to: url)
      return true
    } catch {
      try? FileManager.default.removeItem(at: tmp)
      return false
    }
  }

  /// Name of an already recorded sound for [text], or nil.
  func existing(_ text: String) -> String? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, let dir = soundsDir else { return nil }
    let name = Self.fileName(for: trimmed)
    return FileManager.default.fileExists(atPath: dir.appendingPathComponent(name).path)
      ? name : nil
  }

  /// Length of a recorded sound in milliseconds, or nil.
  func durationMs(_ name: String) -> Int? {
    guard let dir = soundsDir,
      let file = try? AVAudioFile(forReading: dir.appendingPathComponent(name)),
      file.fileFormat.sampleRate > 0
    else { return nil }
    return Int(Double(file.length) / file.fileFormat.sampleRate * 1000)
  }

  func deleteAll(except keep: Set<String>) {
    guard let dir = soundsDir,
      let files = try? FileManager.default.contentsOfDirectory(atPath: dir.path)
    else { return }
    for f in files where f.hasPrefix(Self.prefix) && !keep.contains(f) {
      try? FileManager.default.removeItem(at: dir.appendingPathComponent(f))
    }
  }
}

/// Picks the most natural voice installed for the device language.
///
/// AVSpeechUtterance without a voice uses the basic "compact" voice, which
/// sounds robotic. iOS also ships or downloads "Enhanced" and "Premium"
/// voices (Settings > Accessibility > Spoken Content > Voices); prefer those.
/// A better voice of the same language but another region (e.g. an American
/// voice on an English (India) device) beats a basic voice of the exact region.
enum SpeechVoice {
  private static var cached: AVSpeechSynthesisVoice??

  static func best() -> AVSpeechSynthesisVoice? {
    if let c = cached { return c }
    let pick = choose()
    cached = .some(pick)
    return pick
  }

  private static func usable(_ voices: [AVSpeechSynthesisVoice]) -> [AVSpeechSynthesisVoice] {
    if #available(iOS 17.0, *) {
      return voices.filter {
        !$0.voiceTraits.contains(.isNoveltyVoice) && !$0.voiceTraits.contains(.isPersonalVoice)
      }
    }
    return voices
  }

  private static func choose() -> AVSpeechSynthesisVoice? {
    let lang = AVSpeechSynthesisVoice.currentLanguageCode()
    let prefix = String(lang.prefix(2))
    let all = usable(AVSpeechSynthesisVoice.speechVoices())
    let exact = all.filter { $0.language == lang }
    let sameLanguage = all.filter { $0.language.hasPrefix(prefix) }
    let systemDefault = AVSpeechSynthesisVoice(language: lang)

    // quality raw values: default = 1, enhanced = 2, premium = 3.
    func bestOf(_ list: [AVSpeechSynthesisVoice]) -> AVSpeechSynthesisVoice? {
      list.max { a, b in
        let ra = a.quality.rawValue, rb = b.quality.rawValue
        if ra != rb { return ra < rb }
        if (a.language == lang) != (b.language == lang) { return b.language == lang }
        return (a.identifier == systemDefault?.identifier ? 1 : 0)
          < (b.identifier == systemDefault?.identifier ? 1 : 0)
      }
    }
    let exactBest = bestOf(exact)
    let languageBest = bestOf(sameLanguage)
    if let lb = languageBest, lb.quality.rawValue > (exactBest?.quality.rawValue ?? 0) {
      return lb
    }
    return exactBest ?? systemDefault ?? languageBest
  }

  /// Diagnostics shown by the in-app speech test.
  static func describe() -> String {
    let lang = AVSpeechSynthesisVoice.currentLanguageCode()
    let v = best()
    func q(_ voice: AVSpeechSynthesisVoice) -> String {
      switch voice.quality.rawValue { case 3: return "Premium"; case 2: return "Enhanced"; default: return "basic" }
    }
    let prefix = String(lang.prefix(2))
    let better = usable(AVSpeechSynthesisVoice.speechVoices())
      .filter { $0.language.hasPrefix(prefix) && $0.quality.rawValue > 1 }
      .map { "\($0.name) (\(q($0)), \($0.language))" }
    let using = v.map { "\($0.name) (\(q($0)), \($0.language))" } ?? "system default"
    return "Device language \(lang). Voice: \(using). Better voices installed: "
      + (better.isEmpty ? "none" : better.joined(separator: ", ")) + "."
  }

  /// iOS voices read "Minder" as "min-der"; "Mynder" makes them say
  /// "MYNE-der" (chosen by ear on the iPad). Only the spoken words change.
  static func pronounced(_ text: String) -> String {
    text.replacingOccurrences(of: "Minder", with: "Mynder")
  }

  static func utterance(_ text: String) -> AVSpeechUtterance {
    let u = AVSpeechUtterance(string: pronounced(text))
    // Use the voice, rate and pitch chosen in Settings > Accessibility >
    // Spoken Content (what the user hears in the Settings preview). The voice
    // below is the fallback when no such preference applies.
    if #available(iOS 14.0, *) {
      u.prefersAssistiveTechnologySettings = true
    }
    u.voice = best()
    u.rate = AVSpeechUtteranceDefaultSpeechRate
    u.preUtteranceDelay = 0.15
    return u
  }
}

/// Reports when a recorded utterance is finished.
final class RecordingWatcher: NSObject, AVSpeechSynthesizerDelegate {
  var onFinish: ((AVSpeechUtterance) -> Void)?

  func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) {
    onFinish?(u)
  }

  func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) {
    onFinish?(u)
  }
}
