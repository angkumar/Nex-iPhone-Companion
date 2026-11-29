import Combine
import SwiftData
import SwiftUI
import UIKit

/// ONYX's dedicated voice conversation.
///
/// The screen follows one continuous loop: listen with `SpeechRecognitionService`,
/// send automatically after a short pause, think, speak the reply with
/// `SpeechSynthesizing`, then listen again. The conversation ends only when the
/// person closes it, so it behaves like a phone call with a secretary. Messages
/// are persisted into the Buddy conversation, so a spoken exchange also appears
/// in the chat transcript.
struct VoiceConversationView: View {
    let conversationID: UUID

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model: VoiceConversationModel

    init(conversationID: UUID) {
        self.conversationID = conversationID
        _model = StateObject(wrappedValue: VoiceConversationModel(conversationID: conversationID))
    }

    var body: some View {
        ZStack {
            OnyxDesign.background.ignoresSafeArea()
            VStack(spacing: 14) {
                header
                waveform
                status
                content
                controls
            }
            .padding(.horizontal, 22)
            .padding(.top, 10)
            .padding(.bottom, 16)
        }
        .task { model.begin(context: context) }
        .onDisappear { model.end() }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background { model.pause() }
            if newPhase == .active { model.resume() }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: model.phase)
        .sensoryFeedback(.success, trigger: model.novaReplyCount)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 11) {
            BuddyAvatar(size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(model.buddyName).font(.headline)
                Text("VOICE")
                    .font(.caption2.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(OnyxDesign.secondary)
            }
            Spacer()
            Button { end() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(OnyxDesign.ink)
                    .frame(width: 36, height: 36)
                    .background(OnyxDesign.surface, in: Circle())
                    .overlay(Circle().stroke(OnyxDesign.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close voice conversation")
        }
    }

    private var waveform: some View {
        VoiceWaveform(levels: model.levels, phase: model.phase, reduceMotion: reduceMotion)
            .frame(height: 82)
            .accessibilityHidden(true)
    }

    private var status: some View {
        VStack(spacing: 6) {
            HStack(spacing: 7) {
                Circle()
                    .fill(model.phase.isActive ? OnyxDesign.ink : OnyxDesign.secondary.opacity(0.35))
                    .frame(width: 6, height: 6)
                Text(model.statusTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(OnyxDesign.ink)
            }
            Text(model.controlHint)
                .font(.caption)
                .foregroundStyle(OnyxDesign.secondary)
        }
        .multilineTextAlignment(.center)
        .animation(.snappy(duration: 0.2), value: model.phase)
    }

    // MARK: - Conversation

    private var content: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    if model.phase.isDenied {
                        deniedPanel
                    } else {
                        if model.phase.isFailed, let message = model.lastError {
                            errorCard(message)
                        }
                        if model.turns.isEmpty && model.liveTranscript.isEmpty && model.phase != .thinking {
                            Text("Ask \(model.buddyName) to plan something, add a task, or remind you about it.")
                                .font(.subheadline)
                                .foregroundStyle(OnyxDesign.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.top, 6)
                        }
                        ForEach(model.turns) { turn in
                            VoiceTurnRow(turn: turn).id(turn.id)
                        }
                        if !model.liveTranscript.isEmpty {
                            liveTranscript
                        }
                        if model.phase == .thinking {
                            thinkingRow
                        }
                        Color.clear.frame(height: 1).id(VoiceScrollTarget.bottom)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: model.turns.count) { _, _ in scroll(proxy) }
            .onChange(of: model.liveTranscript) { _, _ in scroll(proxy) }
            .onChange(of: model.phase) { _, _ in scroll(proxy) }
        }
        .frame(maxHeight: .infinity)
    }

    private var liveTranscript: some View {
        HStack {
            Spacer(minLength: 34)
            Text(model.liveTranscript)
                .font(.system(size: 16))
                .foregroundStyle(OnyxDesign.ink)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(OnyxDesign.fill, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(OnyxDesign.hairline, lineWidth: 1))
        }
        .accessibilityLabel("You are saying: \(model.liveTranscript)")
    }

    private var thinkingRow: some View {
        ThinkingIndicator(label: "\(model.buddyName) is thinking…")
    }

    private func errorCard(_ message: String) -> some View {
        NoticeCard(message: message)
    }

    private var deniedPanel: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Microphone access needed", systemImage: "mic.slash.fill")
                    .font(.subheadline.weight(.semibold))
                Text(model.lastError ?? "Allow Microphone and Speech Recognition for ONYX, then try again.")
                    .font(.footnote)
                    .foregroundStyle(OnyxDesign.secondary)
                HStack(spacing: 10) {
                    Button("Open Settings") { openSettings() }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(OnyxDesign.onInk)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(OnyxDesign.ink, in: Capsule())
                        .buttonStyle(.plain)
                    Button("Try again") { model.primaryAction() }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(OnyxDesign.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(OnyxDesign.surface, in: Capsule())
                        .overlay(Capsule().stroke(OnyxDesign.hairline, lineWidth: 1))
                        .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(spacing: 8) {
            Button { model.primaryAction() } label: {
                ZStack {
                    Circle()
                        .fill(model.primaryEnabled ? OnyxDesign.ink : OnyxDesign.fill)
                        .frame(width: 76, height: 76)
                    if model.phase.isThinking {
                        ProgressView().tint(OnyxDesign.onInk)
                    } else {
                        Image(systemName: model.primarySymbol)
                            .font(.system(size: 25, weight: .semibold))
                            .foregroundStyle(model.primaryEnabled ? OnyxDesign.onInk : OnyxDesign.secondary)
                    }
                }
                .overlay(Circle().stroke(OnyxDesign.hairline, lineWidth: model.primaryEnabled ? 0 : 1))
            }
            .buttonStyle(.plain)
            .disabled(!model.primaryEnabled)
            .accessibilityLabel(model.primaryLabel)

            HStack(spacing: 6) {
                if model.phase == .listening {
                    Button { model.cancelListening() } label: {
                        secondaryControl("Cancel take")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Cancel recording")
                }
                if model.phase == .speaking {
                    Button { model.stopSpeaking() } label: {
                        secondaryControl("Stop speaking")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Stop \(model.buddyName) speaking")
                }
                Button { end() } label: {
                    secondaryControl("End conversation")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("End conversation")
            }
        }
    }

    private func secondaryControl(_ title: String) -> some View {
        Text(title)
            .font(.footnote.weight(.medium))
            .foregroundStyle(OnyxDesign.secondary)
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
    }

    private func scroll(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            proxy.scrollTo(VoiceScrollTarget.bottom, anchor: .bottom)
        }
    }

    private func end() {
        model.end()
        dismiss()
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

private enum VoiceScrollTarget {
    static let bottom = "voice-bottom"
}

// MARK: - Model

/// Owns the voice loop's state: permission, listening, the Nova turn and speech.
/// The view only renders `phase`, `turns`, `liveTranscript` and `levels`.
final class VoiceConversationModel: ObservableObject {
    enum Phase: Equatable {
        case connecting
        case idle
        case listening
        case thinking
        case speaking
        case denied
        case failed(String)

        var isActive: Bool { self == .listening || self == .thinking || self == .speaking }
        var isThinking: Bool { self == .thinking }
        var isDenied: Bool { self == .denied }
        var wantsAnimation: Bool {
            self == .listening || self == .thinking || self == .speaking || self == .connecting
        }
        var isFailed: Bool {
            if case .failed = self { return true }
            return false
        }
    }

    struct Turn: Identifiable, Equatable {
        enum Role: Equatable {
            case user
            case nova
        }

        let id = UUID()
        let role: Role
        let text: String
    }

    @Published private(set) var phase: Phase = .connecting
    @Published private(set) var liveTranscript = ""
    @Published private(set) var turns: [Turn] = []
    @Published private(set) var levels: [CGFloat] = Array(repeating: 0, count: SpeechRecognitionService.levelCount)
    @Published private(set) var lastError: String?
    @Published private(set) var hint: String?
    @Published private(set) var buddyName = "Nova"

    let conversationID: UUID

    private let recognition = SpeechRecognitionService()
    private let synthesizer = SystemSpeechSynthesizer()
    private var context: ModelContext?
    private var subscriptions: Set<AnyCancellable> = []
    private var started = false
    private var isEnded = false
    private var isStarting = false
    private var isPaused = false
    private var turnTask: Task<Void, Never>?
    private var resumeTask: Task<Void, Never>?
    private var audioRetries = 0

    init(conversationID: UUID) {
        self.conversationID = conversationID
        bindServices()
    }

    // MARK: - Lifecycle

    @MainActor
    func begin(context: ModelContext) {
        self.context = context
        if let name = (try? context.fetch(FetchDescriptor<BuddyProfile>()))?.first?.name,
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            buddyName = name
        }
        isPaused = false
        guard !started else { return }
        started = true
        isEnded = false
        Task { await startListening() }
    }

    @MainActor
    func end() {
        isEnded = true
        turnTask?.cancel()
        turnTask = nil
        resumeTask?.cancel()
        resumeTask = nil
        recognition.cancel()
        synthesizer.stop()
        synthesizer.onFinish = nil
        subscriptions.removeAll()
    }

    /// Stops live audio when the app leaves the foreground, while keeping the
    /// screen ready to resume on return.
    @MainActor
    func pause() {
        isPaused = true
        resumeTask?.cancel()
        resumeTask = nil
        if phase == .listening {
            recognition.cancel()
            liveTranscript = ""
            phase = .idle
            hint = "Listening stopped. Tap to speak."
        } else if phase == .speaking {
            synthesizer.stop()
            phase = .idle
            hint = nil
        }
    }

    @MainActor
    func resume() {
        isPaused = false
        guard started, phase == .idle else { return }
        continueListening(after: 0.25)
    }

    // MARK: - Actions

    @MainActor
    func primaryAction() {
        guard !isEnded else { return }
        switch phase {
        case .listening:
            turnTask = Task { await finishListening() }
        case .speaking:
            interruptAndListen()
        case .thinking, .connecting:
            break
        case .idle, .denied, .failed:
            Task { await startListening() }
        }
    }

    @MainActor
    func startListening() async {
        guard !isEnded, !isStarting, phase != .listening, phase != .thinking else { return }
        isStarting = true
        phase = .connecting
        defer { isStarting = false }
        lastError = nil
        hint = nil
        liveTranscript = ""
        do {
            try await recognition.start()
            guard !isEnded else {
                recognition.cancel()
                return
            }
            if isPaused {
                recognition.cancel()
                phase = .idle
                hint = "Tap to speak."
                return
            }
            audioRetries = 0
            phase = .listening
        } catch let error as SpeechRecognitionError {
            guard !isEnded else { return }
            lastError = error.message
            if error.isPermissionDenied {
                phase = .denied
            } else if error == .audioInputUnavailable, audioRetries < 2 {
                // The microphone can need a beat after speech playback releases
                // the session; retry quietly instead of dropping the loop.
                audioRetries += 1
                phase = .connecting
                hint = "Reconnecting to the microphone…"
                continueListening(after: 0.15)
            } else {
                phase = .failed(error.message)
                hint = "Tap the microphone to try again."
            }
        } catch {
            guard !isEnded else { return }
            let message = "ONYX couldn't start listening. Please try again."
            lastError = message
            phase = .failed(message)
            hint = "Tap the microphone to try again."
        }
    }

    /// Discards the current take without sending it anywhere.
    @MainActor
    func cancelListening() {
        guard phase == .listening else { return }
        recognition.cancel()
        liveTranscript = ""
        phase = .idle
        hint = "Recording cancelled. Tap to speak."
    }

    @MainActor
    func finishListening() async {
        guard phase == .listening else { return }
        phase = .thinking
        let raw = await recognition.finish()
        guard !isEnded, !Task.isCancelled else { return }
        let cleaned = TranscriptCleaner.clean(raw)
        liveTranscript = ""

        guard !cleaned.isEmpty else {
            phase = .idle
            hint = "I didn't catch that. Go ahead whenever you're ready."
            continueListening()
            return
        }

        turns.append(Turn(role: .user, text: cleaned))
        guard let context else {
            phase = .idle
            return
        }

        do {
            let reply = try await NovaChatFlow.respond(
                to: cleaned,
                conversationID: conversationID,
                spoken: true,
                in: context
            )
            guard !isEnded, !Task.isCancelled else { return }
            turns.append(Turn(role: .nova, text: reply.text))
            speak(reply.text)
        } catch {
            guard !isEnded, !Task.isCancelled else { return }
            let message = NovaChatFlow.message(for: error)
            lastError = message
            phase = .failed(message)
            hint = "Tap the microphone to try again."
        }
    }

    /// Stops Nova without starting the microphone again.
    @MainActor
    func stopSpeaking() {
        guard phase == .speaking else { return }
        synthesizer.stop()
        phase = .idle
        hint = nil
        continueListening()
    }

    @MainActor
    private func interruptAndListen() {
        synthesizer.stop()
        phase = .idle
        hint = nil
        continueListening(after: 0.05)
    }

    /// Keeps the conversation hands-free: after Nova finishes speaking (or a
    /// turn produces nothing to say), reopen the microphone unless the person
    /// ended or backgrounded the screen.
    @MainActor
    private func continueListening(after delay: TimeInterval = 0.05) {
        guard !isEnded, !isPaused else { return }
        resumeTask?.cancel()
        resumeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await self?.startListening()
        }
    }

    @MainActor
    private func speak(_ text: String) {
        guard !isEnded else { return }
        guard !isPaused else {
            phase = .idle
            return
        }
        guard autoSpeak else {
            phase = .idle
            continueListening()
            return
        }
        phase = .speaking
        synthesizer.speak(text, rate: Float(clampedRate))
        if !synthesizer.isSpeaking {
            phase = .idle
            continueListening()
        }
    }

    // MARK: - Presentation

    var statusTitle: String {
        switch phase {
        case .connecting: return "Getting ready"
        case .idle: return "Ready"
        case .listening: return "Listening"
        case .thinking: return "\(buddyName) is thinking"
        case .speaking: return "\(buddyName) is speaking"
        case .denied: return "Microphone access needed"
        case .failed: return "Something went wrong"
        }
    }

    var controlHint: String {
        if let hint { return hint }
        switch phase {
        case .connecting: return "Getting ready…"
        case .idle: return "Tap to speak"
        case .listening: return "Pause for \(SpeechRecognitionService.pauseInterval.formatted()) seconds and I'll respond"
        case .thinking: return "Give me a moment"
        case .speaking: return "Tap to interrupt — I'll listen again after"
        case .denied: return "Enable access in Settings"
        case .failed: return "Tap to try again"
        }
    }

    var novaReplyCount: Int {
        turns.filter { $0.role == .nova }.count
    }

    var primaryEnabled: Bool {
        !phase.isDenied && !phase.isThinking && phase != .connecting
    }

    var primarySymbol: String {
        phase == .listening ? "arrow.up.circle.fill" : "mic.fill"
    }

    var primaryLabel: String {
        switch phase {
        case .listening: return "Send now"
        case .speaking: return "Interrupt \(buddyName) and speak"
        case .thinking: return "\(buddyName) is thinking"
        case .connecting: return "Getting ready"
        case .denied: return "Microphone access needed"
        case .idle, .failed: return "Start talking to \(buddyName)"
        }
    }

    // MARK: - Services

    private func bindServices() {
        recognition.$levels
            .sink { [weak self] levels in self?.levels = levels }
            .store(in: &subscriptions)
        recognition.$transcript
            .sink { [weak self] transcript in self?.liveTranscript = transcript }
            .store(in: &subscriptions)
        recognition.$failure
            .compactMap { $0 }
            .sink { [weak self] failure in self?.handle(failure) }
            .store(in: &subscriptions)
        recognition.$didFinishAutomatically
            .filter { $0 }
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.phase == .listening else { return }
                    self.turnTask = Task { await self.finishListening() }
                }
            }
            .store(in: &subscriptions)
        recognition.$didDetectPause
            .filter { $0 }
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.phase == .listening else { return }
                    self.turnTask = Task { await self.finishListening() }
                }
            }
            .store(in: &subscriptions)
        synthesizer.onFinish = { [weak self] in
            guard let self, self.phase == .speaking else { return }
            self.phase = .idle
            self.hint = nil
            Task { @MainActor [weak self] in self?.continueListening() }
        }
    }

    private func handle(_ failure: SpeechRecognitionError) {
        guard phase == .listening else { return }
        lastError = failure.message
        if failure.isPermissionDenied {
            phase = .denied
        } else {
            phase = .failed(failure.message)
            hint = "Tap the microphone to try again."
        }
    }

    private var autoSpeak: Bool {
        UserDefaults.standard.object(forKey: VoiceSettings.autoSpeakKey) as? Bool ?? true
    }

    private var clampedRate: Double {
        let stored = UserDefaults.standard.double(forKey: VoiceSettings.rateKey)
        let rate = stored > 0 ? stored : VoiceSettings.defaultRate
        return min(max(rate, VoiceSettings.rateRange.lowerBound), VoiceSettings.rateRange.upperBound)
    }
}

// MARK: - Components

private struct VoiceTurnRow: View {
    let turn: VoiceConversationModel.Turn

    private var isUser: Bool { turn.role == .user }

    var body: some View {
        MessageBubble(text: turn.text, isUser: isUser)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(isUser ? "You" : "Nova"): \(turn.text)")
    }
}

/// A quiet, monochrome waveform. While listening it draws real microphone
/// levels; while thinking or speaking it breathes on its own. Reduce Motion
/// leaves it still.
private struct VoiceWaveform: View {
    let levels: [CGFloat]
    let phase: VoiceConversationModel.Phase
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion || !phase.wantsAnimation)) { timeline in
            Canvas { context, size in
                let count = max(1, levels.count)
                let spacing: CGFloat = 5
                let barWidth = max(2, (size.width - spacing * CGFloat(count - 1)) / CGFloat(count))
                let midY = size.height / 2
                let time = timeline.date.timeIntervalSinceReferenceDate
                for index in 0..<count {
                    let value = amplitude(at: index, time: time)
                    let height = max(3, value * size.height)
                    let rect = CGRect(
                        x: CGFloat(index) * (barWidth + spacing),
                        y: midY - height / 2,
                        width: barWidth,
                        height: height
                    )
                    let path = Path(roundedRect: rect, cornerRadius: barWidth / 2)
                    context.fill(path, with: .color(OnyxDesign.ink.opacity(0.3 + 0.6 * Double(value))))
                }
            }
        }
    }

    private func amplitude(at index: Int, time: TimeInterval) -> CGFloat {
        switch phase {
        case .listening:
            let sample = levels.indices.contains(index) ? levels[index] : 0
            return max(0.04, sample)
        case .speaking:
            let wave = sin(time * 7.5 + Double(index) * 0.7) * 0.5 + 0.5
            let envelope = 0.28 + 0.5 * abs(sin(time * 1.6))
            return CGFloat(0.1 + wave * envelope * 0.85)
        case .thinking, .connecting:
            let wave = sin(time * 2.4 + Double(index) * 0.5) * 0.5 + 0.5
            return CGFloat(0.07 + wave * 0.16)
        case .idle, .denied, .failed:
            let sample = levels.indices.contains(index) ? levels[index] : 0
            return max(0.03, sample * 0.6)
        }
    }
}
