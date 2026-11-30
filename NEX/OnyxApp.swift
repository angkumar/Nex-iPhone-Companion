import SwiftUI
import SwiftData
import UIKit

@main struct OnyxApp: App {
    init() {
        #if DEBUG
        KokoroSelfTest.runIfRequested()
        #endif
    }

    var body: some Scene {
        WindowGroup { RootView() }
            .modelContainer(for: [OnyxEvent.self, OnyxTask.self, OnyxReminder.self, BuddyProfile.self, ChatMessage.self, UserProfile.self])
    }
}

struct RootView: View {
    @AppStorage("onyx.demo.signedIn") private var signedIn = false
    @AppStorage("onyx.appearance.dark") private var darkMode = false
    var body: some View {
        Group {
            if signedIn {
                TabView {
                    TodayView().tabItem { Label("Today", systemImage: "sun.max.fill") }
                    BuddyView().tabItem { Label("Buddy", systemImage: "sparkles") }
                    PlannerView().tabItem { Label("Planner", systemImage: "checklist") }
                    CalendarView().tabItem { Label("Calendar", systemImage: "calendar") }
                    SettingsView().tabItem { Label("Settings", systemImage: "slider.horizontal.3") }
                }
                .transition(.opacity)
            } else {
                DemoLoginView { withAnimation(.spring(response: 0.55, dampingFraction: 0.88)) { signedIn = true } }
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }
        }
        .tint(OnyxDesign.accent).foregroundStyle(OnyxDesign.ink).background(OnyxDesign.background).toolbarBackground(OnyxDesign.background, for: .tabBar)
        .preferredColorScheme(darkMode ? .dark : .light)
        .onAppear {
            applyAppearance()
            observeMemoryPressure()
        }
        .onChange(of: darkMode) { _, _ in applyAppearance() }
    }

    /// Kokoro's model is the largest thing ONYX keeps in memory. When iOS asks for
    /// space and nothing is playing, the weights are released and reloaded on the
    /// next reply.
    private func observeMemoryPressure() {
        NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in TTSManager.shared.releaseIdleResources() }
        }
    }

    /// Applies the choice to the hosting window as well, so every view (and every
    /// dynamic colour in `OnyxDesign`) re-resolves immediately when the toggle flips.
    private func applyAppearance() {
        let style: UIUserInterfaceStyle = darkMode ? .dark : .light
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows { window.overrideUserInterfaceStyle = style }
        }
    }
}

struct DemoLoginView: View {
    var onLogin: () -> Void
    @State private var username = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var message = ""
    @State private var appeared = false
    private let demoUsername = "demo"
    private let demoPassword = "buddy123"

    var body: some View {
        ZStack {
            OnyxDesign.background.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                VStack(spacing: 18) {
                    VStack(spacing: 16) {
                        OnyxMark(size: 76)
                        Text("ONYX").font(.system(size: 11, weight: .bold)).tracking(5).foregroundStyle(OnyxDesign.ink)
                    }
                    Text("A little more in sync.").font(.system(size: 30, weight: .semibold)).tracking(-0.5).multilineTextAlignment(.center)
                    Text("Your plans, your pace, and a buddy in your corner.").font(.system(size: 16)).foregroundStyle(OnyxDesign.secondary).multilineTextAlignment(.center).padding(.horizontal, 20)
                }
                .offset(y: appeared ? 0 : 18).opacity(appeared ? 1 : 0)
                Spacer().frame(height: 38)
                VStack(spacing: 14) {
                    HStack(spacing: 12) { Image(systemName: "person.crop.circle").foregroundStyle(OnyxDesign.secondary).frame(width: 20); TextField("Your name", text: $displayName).textContentType(.name) }
                        .padding(16).background(OnyxDesign.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    HStack(spacing: 12) { Image(systemName: "person").foregroundStyle(OnyxDesign.secondary).frame(width: 20); TextField("Username", text: $username).textContentType(.username).textInputAutocapitalization(.never).autocorrectionDisabled() }
                        .padding(16).background(OnyxDesign.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    HStack(spacing: 12) { Image(systemName: "lock").foregroundStyle(OnyxDesign.secondary).frame(width: 20); SecureField("Password", text: $password).textContentType(.password).onSubmit(attemptLogin) }
                        .padding(16).background(OnyxDesign.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    if !message.isEmpty { Text(message).font(.caption).foregroundStyle(OnyxDesign.secondary).frame(maxWidth: .infinity, alignment: .leading) }
                    Button(action: attemptLogin) {
                        HStack(spacing: 8) { Text("Come on in"); Image(systemName: "arrow.right") }.font(.system(size: 16, weight: .semibold)).foregroundStyle(OnyxDesign.onInk).frame(maxWidth: .infinity).padding(17).background(OnyxDesign.ink, in: Capsule())
                    }.buttonStyle(.plain).padding(.top, 3)
                }
                .padding(22).background(OnyxDesign.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(OnyxDesign.hairline, lineWidth: 1))
                .offset(y: appeared ? 0 : 26).opacity(appeared ? 1 : 0)
                Spacer().frame(height: 22)
                VStack(spacing: 5) { Text("DEMO ACCESS").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(OnyxDesign.secondary); Text("Username  demo     ·     Password  buddy123").font(.system(size: 13, weight: .medium)).foregroundStyle(OnyxDesign.ink.opacity(0.8)) }
                Spacer()
            }
            .padding(.horizontal, 26)
        }
        .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.82).delay(0.12)) { appeared = true } }
    }
    private func attemptLogin() {
        guard username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == demoUsername, password == demoPassword else { message = "That doesn’t look right. Try the demo details below."; return }
        message = ""
        UserDefaults.standard.set(displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Demo User" : displayName.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "onyx.signedInName")
        onLogin()
    }
}
