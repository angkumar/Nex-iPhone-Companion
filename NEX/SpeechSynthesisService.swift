import AVFoundation
import Combine
import Foundation

/// Shared preferences for Nova's voice, stored alongside the rest of ONYX's
/// settings so the Voice screen and the Settings screen always agree.
enum VoiceSettings {
    static let autoSpeakKey = "onyx.voice.autoSpeak"
    static let rateKey = "onyx.voice.rate"
    static let defaultRate: Double = 0.5
    static let rateRange: ClosedRange<Double> = 0.38...0.62

    // Kokoro's settings live beside the Apple ones, so each engine remembers its
    // own last choice.
    static let engineKey = "onyx.voice.engine"
    static let kokoroVoiceKey = "onyx.voice.kokoro.voice"
    static let kokoroSpeedKey = "onyx.voice.kokoro.speed"
    /// 1.0 is the model's natural pace.
    static let defaultKokoroSpeed: Double = 1.0
    static let kokoroSpeedRange: ClosedRange<Double> = 0.7...1.6
}

/// The interface the voice screen talks to. Keeping it this small means a remote
/// provider (OpenAI TTS or similar) can be added later without touching any view.
protocol SpeechSynthesizing: AnyObject {
    var isSpeaking: Bool { get }
    var voiceName: String { get }
    var onFinish: (() -> Void)? { get set }
    func speak(_ text: String, rate: Float)
    func stop()
}

/// Nova's on-device voice.
///
/// A single `AVSpeechSynthesizer` owns every utterance, so two replies can never
/// talk over each other: a new request stops the old one first. The original
/// en-US voice is preferred (Aaron, then Alex, then the highest-quality installed
/// English voice), and all speech is read from a Markdown-free version of the
/// reply so symbols and asterisks are never read aloud.
final class SystemSpeechSynthesizer: NSObject, ObservableObject, SpeechSynthesizing, AVSpeechSynthesizerDelegate {
    @Published private(set) var isSpeaking = false
    var onFinish: (() -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private var currentUtterance: AVSpeechUtterance?
    private var interruptionObserver: NSObjectProtocol?

    /// Recomputed on every use so the installed voice list is always current.
    var voice: AVSpeechSynthesisVoice? {
        Self.preferredVoice()
    }

    var voiceName: String { voice?.name ?? "System voice" }

    /// Name plus installed quality, shown in Settings so it is obvious when the
    /// device is still using a compact (more robotic) voice.
    var voiceDescription: String {
        guard let voice else { return "System voice" }
        let quality: String
        switch voice.quality {
        case .premium: quality = "Premium"
        case .enhanced: quality = "Enhanced"
        default: quality = "Compact"
        }
        return "\(voice.name) · \(quality)"
    }

    override init() {
        super.init()
        synthesizer.delegate = self
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .began else { return }
            self?.handleInterruption()
        }
    }

    deinit {
        if let interruptionObserver {
            NotificationCenter.default.removeObserver(interruptionObserver)
        }
    }

    private func handleInterruption() {
        let wasSpeaking = synthesizer.isSpeaking || synthesizer.isPaused
        stop()
        if wasSpeaking { onFinish?() }
    }

    func speak(_ text: String, rate: Float) {
        let spoken = Self.spokenText(from: text)
        guard !spoken.isEmpty else {
            onFinish?()
            return
        }
        stop()
        activateSession()
        let utterance = AVSpeechUtterance(string: spoken)
        utterance.voice = voice ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = min(max(rate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        utterance.pitchMultiplier = 1
        utterance.volume = 1
        currentUtterance = utterance
        synthesizer.speak(utterance)
        isSpeaking = true
    }

    func stop() {
        let wasSpeaking = synthesizer.isSpeaking || synthesizer.isPaused
        currentUtterance = nil
        if wasSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
        if wasSpeaking {
            deactivateSession()
        }
    }

    // MARK: - Delegate

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        guard utterance === currentUtterance else { return }
        complete()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        guard utterance === currentUtterance else { return }
        complete()
    }

    private func complete() {
        guard isSpeaking else { return }
        currentUtterance = nil
        isSpeaking = false
        deactivateSession()
        onFinish?()
    }

    // MARK: - Audio session

    private func activateSession() {
        // Speech still works without an explicitly configured session, so a
        // failure here is not worth interrupting the reply for.
        try? VoiceAudioSession.activate(.speaking)
    }

    private func deactivateSession() {
        VoiceAudioSession.deactivate(.speaking)
    }

    // MARK: - Voice choice

    /// Restores the original voice selection: Aaron when it is installed (the
    /// voice the app used originally), then Alex, then the highest-quality en-US
    /// voice, then alphabetical order. Novelty and Personal voices are excluded.
    private static func preferredVoice() -> AVSpeechSynthesisVoice? {
        let english = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
        let clean = english.filter { !isUnwanted($0) }
        let usable = clean.isEmpty ? english : clean
        let us = usable.filter { $0.language == "en-US" }
        let pool = us.isEmpty ? usable : us

        for name in ["aaron", "alex"] {
            if let voice = pool
                .filter({ $0.name.lowercased().contains(name) })
                .max(by: { $0.quality.rawValue < $1.quality.rawValue }) {
                return voice
            }
        }

        return pool.sorted { lhs, rhs in
            if lhs.quality.rawValue != rhs.quality.rawValue {
                return lhs.quality.rawValue > rhs.quality.rawValue
            }
            return lhs.name < rhs.name
        }.first ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    private static func isUnwanted(_ voice: AVSpeechSynthesisVoice) -> Bool {
        if #available(iOS 17.0, *) {
            if voice.voiceTraits.contains(.isNoveltyVoice) { return true }
            // Never opt the person into their own Personal Voice by accident;
            // it can be offered later as an explicit choice.
            if voice.voiceTraits.contains(.isPersonalVoice) { return true }
        }
        let novelty = ["bad news", "bells", "boing", "bubbles", "cellos", "jester", "organ", "superstar", "trinoids", "whisper", "wobble", "zarvox"]
        let name = voice.name.lowercased()
        return novelty.contains { name.contains($0) }
    }

    /// Removes the Markdown syntax Nova's chat bubbles understand, so "**Done**"
    /// is spoken as "Done" and bullet dashes are not read out.
    static func spokenText(from markdown: String) -> String {
        var text = markdown
        text = text.replacingOccurrences(of: "✓", with: "")
        text = text.replacingOccurrences(of: "**", with: "")
        text = text.replacingOccurrences(of: "__", with: "")
        text = text.replacingOccurrences(of: "`", with: "")
        text = text.replacingOccurrences(of: "(?m)^\\s*[-*•]\\s+", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "(?m)^\\s*#{1,6}\\s*", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "\\[(.*?)\\]\\((.*?)\\)", with: "$1", options: .regularExpression)
        // A dash is usually a pause in Nova's replies; a comma is read more
        // naturally than a hard stop.
        text = text.replacingOccurrences(of: " — ", with: ", ")
        text = text.replacingOccurrences(of: " – ", with: ", ")
        text = text.replacingOccurrences(of: "—", with: ", ")
        text = text.replacingOccurrences(of: "–", with: ", ")
        text = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
