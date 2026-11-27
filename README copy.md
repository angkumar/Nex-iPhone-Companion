# NEX

NEX is a native SwiftUI personal planner companion. The initial app is local-first: events, tasks, reminders, buddy preferences, profile settings, and chat messages use SwiftData on the device.

## Demo login

The first launch shows a local animated demo login. Use username `demo` and password `buddy123`; enter a display name to personalize the Settings profile. This is a UI demo gate only, not authentication or account security. The signed-in state is stored locally, and Settings includes a logout action.

## Architecture

- `NEX/NEXApp.swift` configures SwiftData and the five-tab app shell.
- `NEX/AppViews.swift` contains the Today, Buddy, Planner, Calendar, and Settings screens, reusable components, and event/task creation forms.
- `NEX/Models.swift` defines SwiftData entities and shared dark palette values.
- `NEX/Services.swift` defines the AI networking contract, structured action types, local tool executor, and UserNotifications scheduler.
- `NEX.xcodeproj` is the iOS app project, targeting iOS 17 or later.

## Run

Open `NEX.xcodeproj` in Xcode, choose an iPhone simulator or device, and run the NEX scheme. There are no third-party dependencies. This environment has Swift command line tools but not Xcode, so I could not run an iOS simulator build here.

## Backend and Groq

For personal testing, enter your Groq API key under **Settings → Groq API**. NEX stores it in the iOS Keychain and calls Groq's OpenAI-compatible chat completions endpoint directly. The default model is `openai/gpt-oss-120b`; you can change it in Settings. This direct-key setup is for private testing. Anyone who can use the app on this device may send requests billed to your Groq account. Before publishing or sharing the app, switch to a backend proxy and remove the client key.

`AIAction` keeps structured actions separate from assistant text. Validate action names and arguments on the server and again in the app before execution. Require confirmation before destructive changes. `ToolExecutor` currently supports local event/task creation, task completion, and confirmed event deletion; connecting backend actions to these validated intents remains follow-up work.

## Notifications

`NotificationService` wraps UserNotifications permission, deterministic calendar triggers, replacement/cancellation by identifier, and a bounded refresh that fills available local notification slots. Permission is not requested on app launch. The current UI does not yet create event-linked reminder records or trigger scheduler refresh after edits; add those as the notification setup flow is implemented.

## Scope and roadmap

Implemented: five-tab navigation, dark design system, SwiftData entities, event/task creation, task completion/deletion, monthly calendar with event markers and selected-day agenda, buddy/profile settings, direct Groq chat for private testing, Keychain key storage, and local notification primitives.

Remaining: event/task edit and detail flows, recurring tasks, reminder UI and event-linked refresh, week/day calendar modes, chat conversation management, structured-action approval UI, a production backend proxy, remote sync/APNs, and opt-in EventKit integration. The app uses empty states instead of injecting hardcoded sample schedule entries into production data.
