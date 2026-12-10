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

  private static func isCarAudioConnected() -> Bool {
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
    finish(true)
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
    let key = text + "|" + (SpeechVoice.best()?.identifier ?? "default") + "|v2"
    for byte in key.utf8 {
      hash ^= UInt64(byte)
      hash = hash &* 0x100000001b3
    }
    return "\(prefix)\(String(hash, radix: 16)).caf"
  }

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
      self.active[name] = (synth, [completion])
      let tmp = dir.appendingPathComponent(name + ".tmp")
      try? FileManager.default.removeItem(at: tmp)
      var file: AVAudioFile?
      var frames: AVAudioFramePosition = 0
      var finished = false

      let finish: (Bool) -> Void = { ok in
        DispatchQueue.main.async {
          if finished { return }
          finished = true
          let wrote = file != nil && frames > 0
          file = nil // closes the file
          var result: String? = nil
          if ok && wrote {
            try? FileManager.default.removeItem(at: url)
            if (try? FileManager.default.moveItem(at: tmp, to: url)) != nil { result = name }
          } else {
            try? FileManager.default.removeItem(at: tmp)
          }
          let callbacks = self.active[name]?.1 ?? []
          self.active[name] = nil
          callbacks.forEach { $0(result) }
        }
      }

      synth.write(SpeechVoice.utterance(trimmed)) { buffer in
        guard let pcm = buffer as? AVAudioPCMBuffer else { return }
        if pcm.frameLength == 0 { finish(true); return }
        do {
          if file == nil {
            let settings: [String: Any] = [
              AVFormatIDKey: kAudioFormatLinearPCM,
              AVSampleRateKey: pcm.format.sampleRate,
              AVNumberOfChannelsKey: pcm.format.channelCount,
              AVLinearPCMBitDepthKey: 16,
              AVLinearPCMIsFloatKey: false,
              AVLinearPCMIsBigEndianKey: false,
            ]
            file = try AVAudioFile(
              forWriting: tmp, settings: settings,
              commonFormat: pcm.format.commonFormat, interleaved: pcm.format.isInterleaved)
          }
          let limit = AVAudioFramePosition(Self.maxSeconds * pcm.format.sampleRate)
          if frames < limit {
            try file?.write(from: pcm)
            frames += AVAudioFramePosition(pcm.frameLength)
          }
        } catch {
          finish(false)
        }
      }
      // Safety net in case the final empty buffer never arrives.
      DispatchQueue.main.asyncAfter(deadline: .now() + 20) { finish(true) }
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

  /// Text with pronunciation hints. iOS reads "Minder" as "min-der"; the app
  /// name rhymes with "finder".
  static func spokenText(_ text: String) -> NSAttributedString {
    let result = NSMutableAttributedString(string: text)
    if #available(iOS 16.0, *) {
      let ns = text as NSString
      var range = ns.range(of: "Minder")
      while range.location != NSNotFound {
        result.addAttribute(
          NSAttributedString.Key(AVSpeechSynthesisIPANotationAttribute),
          value: "ˈmaɪndɚ", range: range)
        let next = range.location + range.length
        range = ns.range(of: "Minder", options: [], range: NSRange(location: next, length: ns.length - next))
      }
    }
    return result
  }

  static func utterance(_ text: String) -> AVSpeechUtterance {
    let u: AVSpeechUtterance
    if #available(iOS 16.0, *) {
      u = AVSpeechUtterance(attributedString: spokenText(text))
    } else {
      u = AVSpeechUtterance(string: text.replacingOccurrences(of: "Minder", with: "Mynder"))
    }
    u.voice = best()
    u.rate = AVSpeechUtteranceDefaultSpeechRate
    u.preUtteranceDelay = 0.15
    return u
  }
}
