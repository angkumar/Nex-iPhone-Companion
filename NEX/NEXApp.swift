import SwiftUI
import SwiftData

@main struct NEXApp: App {
    var body: some Scene {
        WindowGroup { RootView().preferredColorScheme(.light) }
            .modelContainer(for: [NexEvent.self, NexTask.self, NexReminder.self, BuddyProfile.self, ChatMessage.self, UserProfile.self])
    }
}

struct RootView: View {
    @AppStorage("nex.demo.signedIn") private var signedIn = false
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
        .tint(NEXDesign.lavender).foregroundStyle(NEXDesign.ink).background(NEXDesign.background).toolbarBackground(NEXDesign.background, for: .tabBar)
    }
}

struct DemoLoginView: View {
    var onLogin: () -> Void
    @State private var username = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var message = ""
    @State private var appeared = false
    @State private var floating = false
    private let demoUsername = "demo"
    private let demoPassword = "buddy123"

    var body: some View {
        ZStack {
            NEXDesign.background.ignoresSafeArea()
            Circle().fill(NEXDesign.peach.opacity(0.72)).frame(width: 270).blur(radius: 3).offset(x: 155, y: floating ? -340 : -310)
            Circle().fill(NEXDesign.sage.opacity(0.68)).frame(width: 210).blur(radius: 5).offset(x: -170, y: floating ? 365 : 330)
            VStack(spacing: 0) {
                Spacer()
                VStack(spacing: 18) {
                    ZStack {
                        Circle().fill(LinearGradient(colors: [NEXDesign.peach, Color(hex: 0xF6E8DD)], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 88, height: 88)
                        Image(systemName: "sparkles").font(.system(size: 33, weight: .medium)).foregroundStyle(NEXDesign.lavender)
                    }
                    .shadow(color: NEXDesign.purple.opacity(0.12), radius: 22, y: 10)
                    Text("A little more in sync.").font(.system(size: 32, weight: .bold, design: .rounded)).tracking(-0.8).multilineTextAlignment(.center)
                    Text("Your plans, your pace, and a buddy in your corner.").font(.system(size: 16, design: .rounded)).foregroundStyle(NEXDesign.secondary).multilineTextAlignment(.center).padding(.horizontal, 20)
                }
                .offset(y: appeared ? 0 : 18).opacity(appeared ? 1 : 0)
                Spacer().frame(height: 38)
                VStack(spacing: 14) {
                    HStack(spacing: 12) { Image(systemName: "person.crop.circle").foregroundStyle(NEXDesign.secondary).frame(width: 20); TextField("Your name", text: $displayName).textContentType(.name) }
                        .padding(16).background(NEXDesign.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    HStack(spacing: 12) { Image(systemName: "person").foregroundStyle(NEXDesign.secondary).frame(width: 20); TextField("Username", text: $username).textContentType(.username).textInputAutocapitalization(.never).autocorrectionDisabled() }
                        .padding(16).background(NEXDesign.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    HStack(spacing: 12) { Image(systemName: "lock").foregroundStyle(NEXDesign.secondary).frame(width: 20); SecureField("Password", text: $password).textContentType(.password).onSubmit(attemptLogin) }
                        .padding(16).background(NEXDesign.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    if !message.isEmpty { Text(message).font(.caption).foregroundStyle(Color(hex: 0xA76568)).frame(maxWidth: .infinity, alignment: .leading) }
                    Button(action: attemptLogin) {
                        HStack(spacing: 8) { Text("Come on in"); Image(systemName: "arrow.right") }.font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(.white).frame(maxWidth: .infinity).padding(17).background(LinearGradient(colors: [NEXDesign.purple, Color(hex: 0xC58B83)], startPoint: .leading, endPoint: .trailing), in: Capsule()).shadow(color: NEXDesign.purple.opacity(0.22), radius: 14, y: 7)
                    }.buttonStyle(.plain).padding(.top, 3)
                }
                .padding(22).background(.white.opacity(0.62), in: RoundedRectangle(cornerRadius: 30, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 30).stroke(.white.opacity(0.9), lineWidth: 1)).shadow(color: NEXDesign.ink.opacity(0.06), radius: 28, y: 12)
                .offset(y: appeared ? 0 : 26).opacity(appeared ? 1 : 0)
                Spacer().frame(height: 22)
                VStack(spacing: 5) { Text("DEMO ACCESS").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.4).foregroundStyle(NEXDesign.secondary); Text("Username  demo     ·     Password  buddy123").font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(NEXDesign.ink.opacity(0.8)) }
                Spacer()
            }
            .padding(.horizontal, 26)
        }
        .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.82).delay(0.12)) { appeared = true }; withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) { floating = true } }
    }
    private func attemptLogin() {
        guard username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == demoUsername, password == demoPassword else { message = "That doesn’t look right. Try the demo details below."; return }
        message = ""
        UserDefaults.standard.set(displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Demo User" : displayName.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "nex.signedInName")
        onLogin()
    }
}
