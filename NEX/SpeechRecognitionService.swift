import AVFoundation
import Combine
import CoreGraphics
import Foundation
import Speech

/// One owner for the audio session used by voice mode.
///
/// Listening needs `.playAndRecord`; speaking needs `.playback`. Tracking the
/// current owner stops one service from deactivating a session the other is
/// still using, and keeps every category, mode and option in one place.
enum VoiceAudioSession {
    enum Owner {
        case listening
        case speaking
    }

    private static var owner: Owner?

    static func activate(_ newOwner: Owner) throws {
        let session = AVAudioSession.sharedInstance()
        switch newOwner {
        case .listening:
            try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.duckOthers, .defaultToSpeaker, .allowBluetoothHFP])
        case .speaking:
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        }
        try session.setActive(true)
        owner = newOwner
    }

    static func deactivate(_ currentOwner: Owner) {
        guard owner == currentOwner else { return }
        owner = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

/// Everything that can go wrong while turning speech into text, phrased for the
/// person holding the phone rather than for a log.
enum SpeechRecognitionError: Error, Equatable {
    case speechPermissionDenied
    case microphonePermissionDenied
    case recognizerUnavailable
    case audioInputUnavailable
    case recognitionFailed
    case interrupted

    var message: String {
        switch self {
        case .speechPermissionDenied:
            return "ONYX needs permission to recognise speech. Enable Speech Recognition for ONYX in Settings."
        case .microphonePermissionDenied:
            return "ONYX needs the microphone to hear you. Enable Microphone access for ONYX in Settings."
        case .recognizerUnavailable:
            return "Speech recognition isn't available right now. Check your connection and try again."
        case .audioInputUnavailable:
            return "ONYX can't reach the microphone. Close any other app using it and try again."
        case .recognitionFailed:
            return "I couldn't hear that clearly. Tap the microphone and try again."
        case .interrupted:
            return "Listening stopped because another app took over the microphone."
        }
    }

    var isPermissionDenied: Bool {
        self == .speechPermissionDenied || self == .microphonePermissionDenied
    }
}

/// Live transcription for the voice conversation screen.
///
/// One instance owns one recording session: `start()` asks for permission,
/// configures the audio session and streams microphone buffers into
/// `SFSpeechRecognizer`; `finish()` closes the stream and waits briefly for the
/// final transcript; `cancel()` throws the session away. All published values are
/// updated on the main queue.
final class SpeechRecognitionService: ObservableObject {
    enum State: Equatable {
        case idle
        case listening
    }

    static let levelCount = 26
    /// Silence after speech that ends a turn in the continuous conversation.
    static let pauseInterval: TimeInterval = 1.0
    /// Buffer level that counts as speech for the pause timer.
    private static let voiceThreshold: CGFloat = 0.12

    @Published private(set) var state: State = .idle
    @Published private(set) var transcript = ""
    @Published private(set) var levels: [CGFloat] = Array(repeating: 0, count: SpeechRecognitionService.levelCount)
    @Published private(set) var failure: SpeechRecognitionError?
    /// Set when the recogniser ends the utterance itself (for example after a
    /// long pause or a server-side limit). The voice screen finishes the turn
    /// instead of leaving the microphone in a stale "listening" state.
    @Published private(set) var didFinishAutomatically = false
    /// Set when the person has been silent for `pauseInterval` after speaking.
    /// The voice screen sends the turn without waiting for a button.
    @Published private(set) var didDetectPause = false

    private let audioEngine = AVAudioEngine()
    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var finishContinuation: CheckedContinuation<String, Never>?
    private var didReceiveFinal = false
    private var observers: [NSObjectProtocol] = []
    private var lastLevelUpdate = Date.distantPast
    private var lastVoiceAt: Date?
    private var pauseReported = false

    // MARK: - Permissions

    /// Requests Speech Recognition first and the microphone second, so the two
    /// prompts arrive in the order the person expects them.
    func requestPermissions() async throws {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            break
        case .notDetermined:
            let status = await withCheckedContinuation { (continuation: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
                SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
            }
            guard status == .authorized else { throw SpeechRecognitionError.speechPermissionDenied }
        default:
            throw SpeechRecognitionError.speechPermissionDenied
        }

        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            break
        case .undetermined:
            let granted = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
                AVAudioApplication.requestRecordPermission { continuation.resume(returning: $0) }
            }
            guard granted else { throw SpeechRecognitionError.microphonePermissionDenied }
        default:
            throw SpeechRecognitionError.microphonePermissionDenied
        }
    }

    // MARK: - Session

    @MainActor
    func start() async throws {
        guard state == .idle else { return }
        failure = nil
        transcript = ""
        didReceiveFinal = false
        didFinishAutomatically = false
        didDetectPause = false
        lastVoiceAt = nil
        pauseReported = false
        try await requestPermissions()

        guard let recognizer = makeRecognizer(), recognizer.isAvailable else {
            throw SpeechRecognitionError.recognizerUnavailable
        }
        self.recognizer = recognizer

        do {
            try VoiceAudioSession.activate(.listening)
        } catch {
            throw SpeechRecognitionError.audioInputUnavailable
        }

        let input = audioEngine.inputNode
        let format = input.inputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            deactivateSession()
            throw SpeechRecognitionError.audioInputUnavailable
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .dictation
        request.addsPunctuation = true
        self.request = request

        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak request] buffer, _ in
            request?.append(buffer)
            let level = audioLevel(from: buffer)
            Task { @MainActor [weak self] in
                self?.push(level: level)
            }
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            stopAudio()
            self.request = nil
            deactivateSession()
            throw SpeechRecognitionError.audioInputUnavailable
        }

        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                self?.handle(result: result, error: error)
            }
        }
        observeSessionNotifications()
        state = .listening
    }

    /// Stops the microphone and returns the best transcript. Waits briefly
    /// for the recogniser's final result, then keeps whatever it heard.
    @MainActor
    func finish() async -> String {
        guard state == .listening else { return transcript }
        state = .idle
        stopAudio()
        request?.endAudio()

        if didReceiveFinal {
            cleanupRecognition()
            return transcript
        }

        scheduleFinishTimeout()
        let text = await withCheckedContinuation { (continuation: CheckedContinuation<String, Never>) in
            if didReceiveFinal {
                continuation.resume(returning: transcript)
                return
            }
            finishContinuation = continuation
        }
        cleanupRecognition()
        return text
    }

    /// Ends the session immediately and forgets its transcript.
    @MainActor
    func cancel() {
        let continuation = finishContinuation
        finishContinuation = nil
        continuation?.resume(returning: transcript)
        state = .idle
        transcript = ""
        stopAudio()
        cleanupRecognition()
    }

    // MARK: - Recognition callbacks

    @MainActor
    private func handle(result: SFSpeechRecognitionResult?, error: Error?) {
        if let result {
            let next = result.bestTranscription.formattedString
            if !next.isEmpty, next != transcript {
                // New recognised words are evidence of speech even when the
                // microphone level stayed below the pause threshold.
                lastVoiceAt = Date()
            }
            transcript = next
            if result.isFinal {
                didReceiveFinal = true
                resolveFinish()
                if state == .listening {
                    // The recogniser decided the utterance is over. Release the
                    // microphone and let the voice screen send what it heard.
                    state = .idle
                    stopAudio()
                    cleanupRecognition()
                    didFinishAutomatically = true
                }
            }
        }
        guard let error else { return }
        let code = (error as NSError).code
        // 216 / 301 are the recogniser's own cancellation codes; they arrive
        // after we deliberately stop and are not failures worth showing.
        if code == 216 || code == 301 { return }
        if finishContinuation != nil {
            resolveFinish()
            return
        }
        guard state == .listening else { return }
        // 1110 (no speech) arrives when a silent stretch ends the recogniser's
        // turn. In a continuous conversation that is not an error: release the
        // microphone and let the screen listen again.
        if code == 1110 {
            state = .idle
            stopAudio()
            cleanupRecognition()
            didFinishAutomatically = true
            return
        }
        failure = .recognitionFailed
        state = .idle
        stopAudio()
        cleanupRecognition()
    }

    private func scheduleFinishTimeout() {
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            self?.resolveFinish()
        }
    }

    @MainActor
    private func resolveFinish() {
        guard let continuation = finishContinuation else { return }
        finishContinuation = nil
        continuation.resume(returning: transcript)
    }

    // MARK: - Audio

    @MainActor
    private func push(level: CGFloat) {
        let now = Date()
        guard now.timeIntervalSince(lastLevelUpdate) > 0.045 else { return }
        lastLevelUpdate = now
        var next = levels
        next.removeFirst()
        next.append(max(0, min(1, level)))
        levels = next
        trackPause(level: level, at: now)
    }

    /// Ends the turn once speech has been followed by `pauseInterval` of quiet.
    /// The recogniser's own endpointing can also finish a turn sooner; whichever
    /// arrives first is handled once by the voice screen.
    @MainActor
    private func trackPause(level: CGFloat, at now: Date) {
        guard state == .listening, !pauseReported else { return }
        if level >= Self.voiceThreshold { lastVoiceAt = now }
        guard !transcript.isEmpty else { return }
        guard let lastVoiceAt else {
            lastVoiceAt = now
            return
        }
        if now.timeIntervalSince(lastVoiceAt) >= Self.pauseInterval {
            pauseReported = true
            didDetectPause = true
        }
    }

    @MainActor
    private func stopAudio() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        removeObservers()
    }

    @MainActor
    private func cleanupRecognition() {
        task?.cancel()
        task = nil
        request = nil
        recognizer = nil
        deactivateSession()
        resetLevels()
    }

    @MainActor
    private func resetLevels() {
        lastLevelUpdate = .distantPast
        levels = Array(repeating: 0, count: Self.levelCount)
    }

    @MainActor
    private func deactivateSession() {
        VoiceAudioSession.deactivate(.listening)
    }

    private func makeRecognizer() -> SFSpeechRecognizer? {
        SFSpeechRecognizer(locale: .current) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    }

    // MARK: - Interruptions

    @MainActor
    private func observeSessionNotifications() {
        removeObservers()
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(), queue: .main) { [weak self] notification in
            guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .began else { return }
            Task { @MainActor [weak self] in self?.interrupt() }
        })
        observers.append(center.addObserver(forName: AVAudioSession.routeChangeNotification, object: AVAudioSession.sharedInstance(), queue: .main) { [weak self] notification in
            guard let raw = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  AVAudioSession.RouteChangeReason(rawValue: raw) == .oldDeviceUnavailable else { return }
            Task { @MainActor [weak self] in self?.interrupt() }
        })
    }

    @MainActor
    private func removeObservers() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers.removeAll()
    }

    @MainActor
    private func interrupt() {
        guard state == .listening else { return }
        state = .idle
        failure = .interrupted
        stopAudio()
        resolveFinish()
        cleanupRecognition()
    }
}

/// Root-mean-square level of one microphone buffer, mapped from decibels onto
/// 0…1 for the waveform. Kept free-standing so the audio tap never captures the
/// service itself.
private func audioLevel(from buffer: AVAudioPCMBuffer) -> CGFloat {
    guard let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return 0 }
    let count = Int(buffer.frameLength)
    var sum: Float = 0
    for index in 0..<count {
        let sample = channel[index]
        sum += sample * sample
    }
    let rms = sqrt(sum / Float(count))
    let decibels = 20 * log10(max(rms, 0.000_000_1))
    let normalised = (decibels + 55) / 55
    return CGFloat(max(0, min(1, normalised)))
}
