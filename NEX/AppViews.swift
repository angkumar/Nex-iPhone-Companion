import SwiftUI
import SwiftData
import PhotosUI
import UIKit

struct SurfaceCard<Content: View>: View { @ViewBuilder var content: Content
    var body: some View { content.padding(18).frame(maxWidth: .infinity, alignment: .leading).background(NEXDesign.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(NEXDesign.ink.opacity(0.045))).shadow(color: NEXDesign.ink.opacity(0.035), radius: 14, x: 0, y: 6) }
}
struct ScreenTitle: View { let title: String; var subtitle: String = ""
    var body: some View { VStack(alignment: .leading, spacing: 7) { Text(title).font(.system(size: 32, weight: .bold, design: .rounded)).tracking(-0.7); Text(subtitle).font(.subheadline).foregroundStyle(NEXDesign.secondary) }.frame(maxWidth: .infinity, alignment: .leading) }
}
struct TodayView: View {
    @Environment(\.modelContext) private var context; @Query(sort: \NexEvent.startDate) private var events: [NexEvent]; @Query(sort: \NexTask.dueDate) private var tasks: [NexTask]; @State private var add = false
    @AppStorage("nex.signedInName") private var userName = "Alex"
    private var todays: [NexEvent] { events.filter { Calendar.current.isDateInToday($0.startDate) } }
    private var greeting: String { let h = Calendar.current.component(.hour, from: .now); return h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening" }
    var body: some View { NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 22) {
        VStack(alignment: .leading, spacing: 7) { Text("\(greeting), \(userName.isEmpty ? "friend" : userName).").font(.system(size: 34, weight: .bold, design: .rounded)).tracking(-0.8); Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day())).font(.subheadline).foregroundStyle(NEXDesign.secondary) }
        NavigationLink(destination: BuddyView()) { SurfaceCard { HStack(spacing: 14) { Image(systemName: "sparkles").font(.title2).foregroundStyle(NEXDesign.ink).frame(width: 52,height: 52).background(LinearGradient(colors: [NEXDesign.purple, Color(hex: 0xD9A59B)], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle()); VStack(alignment: .leading, spacing: 5) { Text("Nova is here for you").font(.headline).foregroundStyle(NEXDesign.ink); Text(todays.isEmpty ? "A little space to focus. What would make today feel good?" : "You have \(todays.count) things on today. Let’s make room for what matters.").font(.subheadline).foregroundStyle(NEXDesign.secondary).lineLimit(2) }; Spacer(); Image(systemName: "arrow.up.right").foregroundStyle(NEXDesign.lavender) } } }.buttonStyle(.plain)
        VStack(alignment: .leading, spacing: 12) { HStack { Text("Today").font(.headline); Spacer(); Text("\(todays.count) EVENTS").font(.caption.bold()).foregroundStyle(NEXDesign.lavender) }; if todays.isEmpty { EmptyCard(icon: "sun.horizon", title: "A clear day", note: "Add something you want to remember.") } else { ForEach(todays) { EventRow(event: $0) } } }
        VStack(alignment: .leading, spacing: 12) { Text("Needs your attention").font(.headline); let open = tasks.filter { !$0.isCompleted && ($0.dueDate.map { Calendar.current.isDateInToday($0) || $0 < .now } ?? true) }; if open.isEmpty { EmptyCard(icon: "checkmark.circle", title: "You’re all caught up", note: "Your open tasks will show up here.") } else { ForEach(open.prefix(3)) { TaskRow(task: $0, interactive: true) } } }
        SurfaceCard { VStack(alignment: .leading, spacing: 9) { Label("YOUR BRIEFING", systemImage: "sparkles").font(.caption.bold()).tracking(1).foregroundStyle(NEXDesign.lavender); Text("Keep today intentional. Protect a little time between commitments to reset.").font(.subheadline).foregroundStyle(NEXDesign.secondary) } }
    }.padding(20) }.background(NEXDesign.background.ignoresSafeArea()).toolbar { ToolbarItem(placement: .topBarTrailing) { Button { add = true } label: { Image(systemName: "plus").padding(10).background(NEXDesign.surface, in: Circle()) }.accessibilityLabel("Quick add") } }.sheet(isPresented: $add) { AddSheet(kind: .choice) } } }
}

struct BuddyView: View {
    @Environment(\.modelContext) private var context; @Query(sort: \ChatMessage.timestamp) private var messages: [ChatMessage]; @Query private var buddies: [BuddyProfile]; @Query(sort: \NexEvent.startDate) private var events: [NexEvent]; @Query(sort: \NexTask.dueDate) private var tasks: [NexTask]
    @State private var draft = ""; @State private var waiting = false; @State private var error: String?; @State private var conversationID = UUID()
    private var history: [ChatMessage] { messages.filter { $0.conversationID == conversationID } }; private var buddy: BuddyProfile? { buddies.first }
    var body: some View { NavigationStack { VStack(spacing: 0) { ScrollViewReader { proxy in ScrollView { LazyVStack(spacing: 14) {
        if history.isEmpty { VStack(spacing: 14) { Image(systemName: "sparkles").font(.system(size: 34)).foregroundStyle(NEXDesign.lavender).frame(width: 80,height: 80).background(NEXDesign.peach.opacity(0.75), in: Circle()); Text("A calmer kind of getting things done.").font(.title3.bold()); Text("Ask me about your plans, or tell me what’s on your mind.").font(.subheadline).foregroundStyle(NEXDesign.secondary).multilineTextAlignment(.center); ForEach(["What do I have tomorrow?", "Help me plan my week", "What deadlines are approaching?"], id: \.self) { p in Button(p) { draft = p }.font(.subheadline.weight(.medium)).foregroundStyle(NEXDesign.lavender).padding(11).background(NEXDesign.card, in: Capsule()) } }.padding(.top, 42).padding(.horizontal, 26) }
        ForEach(history) { ChatBubble(message: $0) }; if waiting { HStack { ProgressView().tint(NEXDesign.lavender); Text("Thinking…").font(.caption).foregroundStyle(NEXDesign.secondary); Spacer() }.padding() }; if let error { Text(error).font(.caption).foregroundStyle(.orange).padding() }; Color.clear.frame(height: 1).id("bottom")
    }.padding(16) }.onChange(of: history.count) { _, _ in withAnimation { proxy.scrollTo("bottom", anchor: .bottom) } } }
        HStack(spacing: 10) { TextField("Message \(buddy?.name ?? "Nova")…", text: $draft, axis: .vertical).lineLimit(1...4).padding(13).background(NEXDesign.card, in: RoundedRectangle(cornerRadius: 20)); Button(action: send) { Image(systemName: "arrow.up").font(.headline).foregroundStyle(NEXDesign.ink).frame(width: 44,height: 44).background(draft.isEmpty ? NEXDesign.secondary.opacity(0.3) : NEXDesign.purple, in: Circle()) }.disabled(draft.isEmpty || waiting).accessibilityLabel("Send message") }.padding().background(NEXDesign.background)
    }.background(NEXDesign.background.ignoresSafeArea()).navigationTitle(buddy?.name ?? "Nova").toolbar { ToolbarItem(placement: .principal) { VStack(spacing: 2) { Text(buddy?.name ?? "Nova").font(.headline); Label("Ready when you are", systemImage: "circle.fill").font(.caption2).foregroundStyle(NEXDesign.secondary) } }; ToolbarItem(placement: .topBarTrailing) { NavigationLink(destination: SettingsView()) { Image(systemName: "slider.horizontal.3").foregroundStyle(NEXDesign.lavender) } } } } }
    private func scheduleContext() -> String {
        let eventLines = events.map { event in
            "- \(event.startDate.formatted(date: .complete, time: .shortened))–\(event.endDate.formatted(date: .omitted, time: .shortened)): \(event.title) [\(event.categoryRaw)]\(event.location.isEmpty ? "" : " at \(event.location)")\(event.detail.isEmpty ? "" : " — \(event.detail)")" }
        let taskLines = tasks.map { task in
            "- [\(task.isCompleted ? "Completed" : "Open"), \(task.priorityRaw)] \(task.title)\(task.dueDate.map { " — due \($0.formatted(date: .complete, time: .shortened))" } ?? "") [\(task.category)]\(task.detail.isEmpty ? "" : " — \(task.detail)")" }
        return "Current date and time: \(Date.now.formatted(date: .complete, time: .shortened)). The following is the user's complete NEX calendar and task list. Use it to answer planning questions. Do not claim to change entries; ask the user to do so in the app.\nEVENTS:\n\(eventLines.isEmpty ? "No events." : eventLines.joined(separator: "\n"))\nTASKS:\n\(taskLines.isEmpty ? "No tasks." : taskLines.joined(separator: "\n"))"
    }
    private func send() { let content = draft.trimmingCharacters(in: .whitespacesAndNewlines); guard !content.isEmpty else { return }; let userMessage = ChatMessage(content, role: "user", conversationID: conversationID); let priorMessages = history.filter { $0.id != userMessage.id }.map { AIMessage(role: $0.role, content: $0.content) }; context.insert(userMessage); draft = ""; waiting = true; error = nil; Task { defer { waiting = false }; let config = buddy.map { BuddyConfiguration(name: $0.name, personality: $0.personality, communicationStyle: $0.communicationStyle, customInstructions: $0.customInstructions) } ?? BuddyConfiguration(name: "Nova", personality: "Warm", communicationStyle: "Clear", customInstructions: ""); let request = AIChatRequest(conversationID: conversationID, messages: priorMessages + [AIMessage(role: "user", content: content)], buddy: config, context: scheduleContext()); do { guard let key = GroqKeychain.load(), !key.isEmpty else { throw AIServiceError.unavailable }; let response = try await GroqAIService(apiKey: key, model: UserDefaults.standard.string(forKey: "nex.groqModel") ?? "openai/gpt-oss-120b").send(request); context.insert(ChatMessage(response.message, role: "assistant", conversationID: conversationID)) } catch let serviceError as AIServiceError { switch serviceError { case .server(let status): self.error = "Groq returned an error (HTTP \(status)). Check your API key and model in Settings."; case .unavailable: self.error = "Add a valid Groq API key in Settings to chat."; default: self.error = "NEX couldn’t read Groq’s response. Please try again." } } catch { self.error = "Couldn’t reach Groq. Check your connection and try again." } } }
}
struct ChatBubble: View { let message: ChatMessage; var body: some View { HStack { if message.role == "user" { Spacer(minLength: 42) }; VStack(alignment: .leading, spacing: 7) { Text(.init(message.content)).foregroundStyle(NEXDesign.ink); Text(message.timestamp.formatted(date: .omitted, time: .shortened)).font(.caption2).foregroundStyle(NEXDesign.secondary) }.font(.body).padding(15).background(message.role == "user" ? NEXDesign.peach : NEXDesign.sage.opacity(0.48), in: RoundedRectangle(cornerRadius: 22, style: .continuous)); if message.role != "user" { Spacer(minLength: 42) } } } }

struct PlannerView: View {
    @Environment(\.modelContext) private var context; @Query(sort: \NexTask.dueDate) private var tasks: [NexTask]; @State private var filter = "Open"; @State private var add = false
    private var filters = ["Open", "Today", "Completed"]; private var shown: [NexTask] { tasks.filter { filter == "Completed" ? $0.isCompleted : filter == "Today" ? !$0.isCompleted && ($0.dueDate.map { Calendar.current.isDateInToday($0) } ?? false) : !$0.isCompleted } }
    var body: some View { NavigationStack { VStack(spacing: 16) { ScreenTitle(title: "Planner", subtitle: "Small steps, steady momentum.").padding(.horizontal,20).padding(.top,12); HStack { ForEach(filters,id:\.self) { x in Button(x) { filter = x }.font(.subheadline.weight(.semibold)).foregroundStyle(filter == x ? NEXDesign.ink : NEXDesign.secondary).padding(.horizontal,16).padding(.vertical,9).background(filter == x ? NEXDesign.purple : NEXDesign.card,in:Capsule()) } }.frame(maxWidth:.infinity,alignment:.leading).padding(.horizontal,20)
        if shown.isEmpty { Spacer(); EmptyCard(icon:"checklist",title:filter == "Completed" ? "Nothing completed yet":"A fresh start",note:"Add a task to give your attention a direction.").padding(.horizontal,20); Spacer() } else { List { ForEach(shown) { TaskRow(task:$0,interactive:true) }.onDelete { offsets in offsets.map { shown[$0] }.forEach { task in NotificationService().cancelTask(task); context.delete(task) } } }.scrollContentBackground(.hidden).listStyle(.plain) }
    }.background(NEXDesign.background.ignoresSafeArea()).toolbar { ToolbarItem(placement:.topBarTrailing) { Button { add = true } label:{Image(systemName:"plus").foregroundStyle(NEXDesign.lavender)} } }.sheet(isPresented:$add) { AddSheet(kind:.task) } } }
}

struct CalendarView: View {
    @Query(sort:\NexEvent.startDate) private var events:[NexEvent]; @Query(sort:\NexTask.dueDate) private var tasks:[NexTask]; @Query private var buddies:[BuddyProfile]; @State private var month = Calendar.current.startOfMonth(for:.now); @State private var selected = Calendar.current.startOfDay(for:.now); @State private var add = false
    private var days:[Date] { guard let first = Calendar.current.date(from:Calendar.current.dateComponents([.year,.month],from:month)) else { return [] }; let offset = (Calendar.current.component(.weekday,from:first)-Calendar.current.firstWeekday+7)%7; let start = Calendar.current.date(byAdding:.day,value:-offset,to:first) ?? first; return (0..<42).compactMap { Calendar.current.date(byAdding:.day,value:$0,to:start) } }
    private var selectedEvents:[NexEvent] { events.filter { Calendar.current.isDate($0.startDate,inSameDayAs:selected) } }
    private var weekdayLabels:[String] { let symbols = Calendar.current.veryShortWeekdaySymbols; let start = max(0, Calendar.current.firstWeekday - 1); return Array(symbols[start...] + symbols[..<start]) }
    var body:some View { NavigationStack { ScrollView { VStack(spacing:20) { ScreenTitle(title:"Calendar",subtitle:"Your time, at a glance."); SurfaceCard { VStack(spacing:16) { HStack { Button { month = Calendar.current.date(byAdding:.month,value:-1,to:month) ?? month } label:{Image(systemName:"chevron.left")}; Spacer(); Text(month.formatted(.dateTime.month(.wide).year())).font(.headline); Spacer(); Button { month = Calendar.current.date(byAdding:.month,value:1,to:month) ?? month } label:{Image(systemName:"chevron.right")} }.foregroundStyle(NEXDesign.lavender); HStack { ForEach(weekdayLabels,id:\.self) { Text($0).font(.caption.bold()).foregroundStyle(NEXDesign.secondary).frame(maxWidth:.infinity) } }; LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:7),spacing:8) { ForEach(days,id:\.self) { day in Button { selected = Calendar.current.startOfDay(for:day) } label:{ VStack(spacing:4) { Text(day.formatted(.dateTime.day())).font(.subheadline.weight(Calendar.current.isDate(day,inSameDayAs:selected) ? .bold:.regular)); Circle().fill(events.contains { Calendar.current.isDate($0.startDate,inSameDayAs:day) } ? NEXDesign.lavender:.clear).frame(width:4,height:4) }.foregroundStyle(Calendar.current.isDate(day,equalTo:month,toGranularity:.month) ? NEXDesign.ink:NEXDesign.secondary.opacity(0.55)).frame(maxWidth:.infinity).padding(.vertical,5).background(Calendar.current.isDate(day,inSameDayAs:selected) ? NEXDesign.purple.opacity(0.65):.clear,in:RoundedRectangle(cornerRadius:10)) } } } } }; HStack { Text(selected.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())).font(.headline); Spacer(); Button { add = true } label:{Image(systemName:"plus").foregroundStyle(NEXDesign.lavender)} }; if selectedEvents.isEmpty { EmptyCard(icon:"calendar.badge.clock",title:"Nothing planned",note:"Add an event when you’re ready.") } else { ForEach(selectedEvents) { EventRow(event:$0) } } }.padding(20) }.background(NEXDesign.background.ignoresSafeArea()).toolbar { ToolbarItem(placement:.topBarTrailing) { Button("Today") { selected=Calendar.current.startOfDay(for:.now); month=Calendar.current.startOfMonth(for:.now) }.foregroundStyle(NEXDesign.lavender) } }.sheet(isPresented:$add) { AddSheet(kind:.event,initialDate:selected) }.task { await NotificationService().sync(events: events, tasks: tasks, buddyName: buddies.first?.name ?? "NEX") } } }
}

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @Query private var buddies: [BuddyProfile]
    @AppStorage("nex.demo.signedIn") private var signedIn = true
    @AppStorage("nex.signedInName") private var signedInName = "Alex"
    @AppStorage("nex.profilePhoto") private var profilePhoto = ""
    @State private var apiKey = GroqKeychain.load() ?? ""
    @State private var model = UserDefaults.standard.string(forKey: "nex.groqModel") ?? "openai/gpt-oss-120b"
    @State private var saved = false
    @State private var notificationStatus = ""
    @State private var photoSelection: PhotosPickerItem?
    @State private var accountOpen = false
    @State private var buddyOpen = false
    @State private var notificationsOpen = false
    @State private var aiOpen = false
    @State private var preferencesOpen = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenTitle(title: "Your space", subtitle: "A few thoughtful settings, all in one place.")
                    SurfaceCard {
                        HStack(spacing: 15) {
                            PhotosPicker(selection: $photoSelection, matching: .images) {
                                profileAvatar
                            }.buttonStyle(.plain).accessibilityLabel("Choose profile photo")
                            VStack(alignment: .leading, spacing: 4) {
                                Text(signedInName.isEmpty ? "Your profile" : signedInName).font(.title3.bold())
                                Text("NEX demo account").font(.subheadline).foregroundStyle(NEXDesign.secondary)
                                Text("Edit profile photo").font(.caption.weight(.semibold)).foregroundStyle(NEXDesign.lavender)
                            }
                            Spacer()
                        }
                    }
                    sectionCard("ACCOUNT", subtitle: "Your personal details", icon: "person.crop.circle", expanded: $accountOpen) {
                        VStack(spacing: 12) {
                            TextField("Your name", text: $signedInName).textContentType(.name).padding(13).background(NEXDesign.surface, in: RoundedRectangle(cornerRadius: 14))
                            TextField("Email address", text: Binding(get: { profiles.first?.email ?? "" }, set: { profile().email = $0 })).textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never).padding(13).background(NEXDesign.surface, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    sectionCard("YOUR BUDDY", subtitle: "Make Nova feel more like your kind of support", icon: "sparkles", expanded: $buddyOpen) {
                        VStack(spacing: 12) {
                            settingField("Buddy name", value: Binding(get: { buddies.first?.name ?? "Nova" }, set: { buddy().name = $0 }))
                            settingField("Personality", value: Binding(get: { buddies.first?.personality ?? "Warm and thoughtful" }, set: { buddy().personality = $0 }))
                            settingField("Communication style", value: Binding(get: { buddies.first?.communicationStyle ?? "Clear and encouraging" }, set: { buddy().communicationStyle = $0 }))
                            TextField("Personal instructions", text: Binding(get: { buddies.first?.customInstructions ?? "" }, set: { buddy().customInstructions = $0 }), axis: .vertical).lineLimit(2...5).padding(13).background(NEXDesign.surface, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    sectionCard("NOTIFICATIONS", subtitle: "Choose when NEX can nudge you", icon: "bell", expanded: $notificationsOpen) {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle("Allow notifications", isOn: Binding(get: { profiles.first?.notificationsEnabled ?? true }, set: { profile().notificationsEnabled = $0 })).tint(NEXDesign.purple)
                            NavigationLink { QuietHoursView() } label: { Label("Quiet hours", systemImage: "moon.zzz").foregroundStyle(NEXDesign.ink) }
                            Button("Send a test notification") { Task { do { try await NotificationService().scheduleTest(); notificationStatus = "A test alert is on its way." } catch { notificationStatus = "Enable NEX notifications in iOS Settings and try again." } } }.foregroundStyle(NEXDesign.lavender)
                            if !notificationStatus.isEmpty { Text(notificationStatus).font(.caption).foregroundStyle(NEXDesign.secondary) }
                        }
                    }
                    sectionCard("AI CONNECTION", subtitle: "Groq powers your private demo chat", icon: "waveform", expanded: $aiOpen) {
                        VStack(alignment: .leading, spacing: 12) {
                            SecureField("Groq API key", text: $apiKey).textInputAutocapitalization(.never).autocorrectionDisabled().padding(13).background(NEXDesign.surface, in: RoundedRectangle(cornerRadius: 14))
                            TextField("Model", text: $model).textInputAutocapitalization(.never).autocorrectionDisabled().padding(13).background(NEXDesign.surface, in: RoundedRectangle(cornerRadius: 14))
                            Button("Save AI settings") { do { try GroqKeychain.save(apiKey.trimmingCharacters(in: .whitespacesAndNewlines)); UserDefaults.standard.set(model, forKey: "nex.groqModel"); saved = true } catch { saved = false } }.fontWeight(.semibold).foregroundStyle(NEXDesign.lavender)
                            Button("Remove saved key", role: .destructive) { GroqKeychain.delete(); apiKey = ""; saved = false }
                            if saved { Text("Saved securely on this device.").font(.caption).foregroundStyle(.green) }
                            Text("Personal testing only. Anyone using this app on your device can use the saved key.").font(.caption).foregroundStyle(NEXDesign.secondary)
                        }
                    }
                    sectionCard("PREFERENCES", subtitle: "Keep the app feeling comfortable", icon: "slider.horizontal.3", expanded: $preferencesOpen) {
                        VStack(spacing: 12) {
                            LabeledContent("Appearance", value: "Soft light")
                            LabeledContent("Week starts", value: Calendar.current.firstWeekday == 2 ? "Monday" : "Sunday")
                            LabeledContent("Time zone", value: TimeZone.current.abbreviation() ?? "Local")
                        }
                    }
                    Button { withAnimation(.easeInOut(duration: 0.35)) { signedIn = false } } label: {
                        Label("Log out", systemImage: "rectangle.portrait.and.arrow.right").font(.subheadline.weight(.semibold)).foregroundStyle(NEXDesign.secondary).frame(maxWidth: .infinity).padding(15).background(NEXDesign.surface, in: Capsule())
                    }
                }.padding(20)
            }
            .background(NEXDesign.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: photoSelection) { _, item in Task { if let data = try? await item?.loadTransferable(type: Data.self) { profilePhoto = data.base64EncodedString() } } }
        }
    }

    @ViewBuilder private var profileAvatar: some View {
        if let data = Data(base64Encoded: profilePhoto), let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFill().frame(width: 68, height: 68).clipShape(Circle())
        } else {
            Text(String(signedInName.prefix(1)).uppercased()).font(.title.bold()).foregroundStyle(NEXDesign.lavender).frame(width: 68, height: 68).background(NEXDesign.peach, in: Circle())
        }
    }
    private func sectionCard<Content: View>(_ title: String, subtitle: String, icon: String, expanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) -> some View {
        SurfaceCard {
            DisclosureGroup(isExpanded: expanded) {
                content().padding(.top, 14)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon).font(.headline).foregroundStyle(NEXDesign.lavender).frame(width: 40, height: 40).background(NEXDesign.peach.opacity(0.65), in: RoundedRectangle(cornerRadius: 13))
                    VStack(alignment: .leading, spacing: 3) { Text(title).font(.caption.bold()).tracking(0.7); Text(subtitle).font(.caption).foregroundStyle(NEXDesign.secondary) }
                }
            }.tint(NEXDesign.lavender)
        }
    }
    private func settingField(_ title: String, value: Binding<String>) -> some View {
        TextField(title, text: value).padding(13).background(NEXDesign.surface, in: RoundedRectangle(cornerRadius: 14))
    }
    private func profile() -> UserProfile { if let p = profiles.first { return p }; let p = UserProfile(name: signedInName); context.insert(p); return p }
    private func buddy() -> BuddyProfile { if let b = buddies.first { return b }; let b = BuddyProfile(); context.insert(b); return b }
}
struct QuietHoursView:View { @Query private var profiles:[UserProfile]; @Environment(\.modelContext) private var context; var body:some View { Form { DatePicker("Quiet hours begin",selection:Binding(get:{Calendar.current.date(from:DateComponents(hour:profiles.first?.quietStartHour ?? 22)) ?? .now},set:{update(start:Calendar.current.component(.hour,from:$0))}),displayedComponents:.hourAndMinute); DatePicker("Quiet hours end",selection:Binding(get:{Calendar.current.date(from:DateComponents(hour:profiles.first?.quietEndHour ?? 8)) ?? .now},set:{update(end:Calendar.current.component(.hour,from:$0))}),displayedComponents:.hourAndMinute) }.navigationTitle("Quiet hours") }; private func update(start:Int?=nil,end:Int?=nil){let p=profiles.first ?? UserProfile();if profiles.isEmpty{context.insert(p)};if let start{p.quietStartHour=start};if let end{p.quietEndHour=end}} }
struct PrivacyView:View { var body:some View { List { Label("Your schedule stays on this device",systemImage:"lock.shield"); Text("NEX stores data locally with SwiftData. Remote sync and memory controls are future work.").foregroundStyle(NEXDesign.secondary) }.scrollContentBackground(.hidden).background(NEXDesign.background).navigationTitle("Memory & data") } }

struct AddSheet:View {
    enum Kind:String,Identifiable { case choice,task,event;var id:String{rawValue} }
    @Environment(\.modelContext) private var context;@Environment(\.dismiss) private var dismiss;let kind:Kind;var initialDate:Date = .now;@State private var child:Kind?;@State private var title="";@State private var detail="";@State private var date=Date.now;@State private var category:EventCategory = .personal;@State private var priority:TaskPriority = .medium
    private var active:Kind{child ?? kind}
    var body:some View { NavigationStack { Form { if active == .choice { Section { Button { child = .task } label:{Label("Create a task",systemImage:"checklist")}; Button { child = .event } label:{Label("Create an event",systemImage:"calendar.badge.plus")} } } else { Section("DETAILS") { TextField("Title",text:$title);TextField("Description",text:$detail,axis:.vertical) };Section("WHEN") { DatePicker(active == .event ? "Starts":"Due date",selection:$date,displayedComponents:[.date,.hourAndMinute]) };if active == .event { Section("CATEGORY") { Picker("Category",selection:$category) { ForEach(EventCategory.allCases){Text($0.rawValue).tag($0)} } } } else { Section("PRIORITY") { Picker("Priority",selection:$priority){ForEach(TaskPriority.allCases){Text($0.rawValue).tag($0)}}.pickerStyle(.segmented) } } } }.scrollContentBackground(.hidden).background(NEXDesign.background).navigationTitle(active == .task ? "New task":active == .event ? "New event":"Quick add").toolbar { ToolbarItem(placement:.cancellationAction){Button(active == .choice ? "Close":"Cancel"){if kind == .choice && child != nil{child=nil}else{dismiss()}}};if active != .choice { ToolbarItem(placement:.confirmationAction){Button("Save"){save()}.disabled(title.trimmingCharacters(in:.whitespaces).isEmpty)} } } }.presentationDetents([.medium,.large]).onAppear{date=initialDate} }
    private func save(){if active == .task{let task=NexTask(title:title,detail:detail,dueDate:date,priority:priority);context.insert(task);dismiss();Task{try? await NotificationService().scheduleTask(task)}}else{let event=NexEvent(title:title,detail:detail,startDate:date,category:category);context.insert(event);dismiss();Task{try? await NotificationService().scheduleEvent(event)}}}
}
struct EventRow:View { let event:NexEvent;var body:some View { SurfaceCard { HStack(spacing:12){RoundedRectangle(cornerRadius:2).fill(NEXDesign.purple).frame(width:3,height:44);VStack(alignment:.leading,spacing:5){Text(event.title).font(.subheadline.weight(.semibold));Label(event.category.rawValue,systemImage:event.category.icon).font(.caption).foregroundStyle(NEXDesign.secondary)};Spacer();Text(event.isAllDay ? "All day":event.startDate.formatted(date:.omitted,time:.shortened)).font(.caption.weight(.medium)).foregroundStyle(NEXDesign.lavender)} } } }
struct TaskRow:View { @Environment(\.modelContext) private var context; @Query private var buddies:[BuddyProfile];let task:NexTask;var interactive=false;var body:some View { SurfaceCard { HStack(spacing:12){Button{guard interactive else{return};task.isCompleted.toggle();task.completedAt=task.isCompleted ? .now:nil;Task{try? await NotificationService().scheduleTask(task,buddyName:buddies.first?.name ?? "NEX")}}label:{Image(systemName:task.isCompleted ? "checkmark.circle.fill":"circle").font(.title3).foregroundStyle(task.isCompleted ? NEXDesign.lavender:NEXDesign.secondary)}.buttonStyle(.plain).accessibilityLabel(task.isCompleted ? "Mark incomplete":"Mark complete");VStack(alignment:.leading,spacing:4){Text(task.title).font(.subheadline.weight(.semibold)).strikethrough(task.isCompleted);HStack(spacing:6){Text(task.category);if let due=task.dueDate{Text("·");Text(due.formatted(.dateTime.month(.abbreviated).day()))}}.font(.caption).foregroundStyle(NEXDesign.secondary)};Spacer();Text(task.priority.rawValue.uppercased()).font(.system(size:9,weight:.bold)).foregroundStyle(task.priority == .high ? .orange:NEXDesign.lavender).padding(7).background(NEXDesign.surface,in:Capsule())} } } }
struct EmptyCard:View {let icon:String;let title:String;let note:String;var body:some View{SurfaceCard{HStack(spacing:12){Image(systemName:icon).font(.title3).foregroundStyle(NEXDesign.lavender).frame(width:38,height:38).background(NEXDesign.purple.opacity(0.16),in:Circle());VStack(alignment:.leading,spacing:4){Text(title).font(.subheadline.weight(.semibold));Text(note).font(.caption).foregroundStyle(NEXDesign.secondary)}}}}}
extension Calendar { func startOfMonth(for date:Date)->Date{self.date(from:dateComponents([.year,.month],from:date)) ?? date} }
