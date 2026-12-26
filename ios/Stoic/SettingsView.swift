import SwiftUI
import StoicCore
import WidgetKit

struct SettingsView: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.colorScheme) private var scheme
    @AppStorage("appearancePreference") private var appearanceRaw = AppearancePreference.system.rawValue
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderHour") private var reminderHour = 8
    @AppStorage("reminderMinute") private var reminderMinute = 0
    @AppStorage(NotificationScheduler.randomEnabledKey) private var randomQuotesEnabled = false
    @AppStorage(NotificationScheduler.randomCountKey) private var randomQuotesPerDay = 2
    @AppStorage(NotificationScheduler.randomStartHourKey) private var randomStartHour = 8
    @AppStorage(NotificationScheduler.randomEndHourKey) private var randomEndHour = 21
    @State private var reminderDate = Date()
    @State private var permissionDenied = false
    @State private var widgetModeRaw = WidgetTimelinePlanner.mode().rawValue

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            Form {
                Section("Appearance") {
                    Picker("Appearance", selection: $appearanceRaw) {
                        ForEach(AppearancePreference.allCases) { preference in
                            Text(preference.title).tag(preference.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("settings.appearance")
                }

                Section("Widget Rotation") {
                    Picker("Widget Mode", selection: $widgetModeRaw) {
                        ForEach(WidgetMode.allCases) { mode in
                            Text(mode.title).tag(mode.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("settings.widget.mode")
                    Text("Rotating shows a new short quote every two hours. Daily keeps one passage until midnight.")
                        .font(.footnote)
                        .foregroundStyle(StoicTheme.secondary(scheme))
                }

                Section("Daily morning reminder") {
                    Toggle("Remind me", isOn: $reminderEnabled)
                        .accessibilityIdentifier("settings.reminder.toggle")
                        .frame(minHeight: 44)
                    DatePicker(
                        "Time",
                        selection: $reminderDate,
                        displayedComponents: .hourAndMinute
                    )
                    .accessibilityIdentifier("settings.reminder.time")
                    .disabled(!reminderEnabled)
                    if permissionDenied {
                        Text("Notifications are off for Stoic. You can enable them in iOS Settings.")
                            .font(.footnote)
                            .foregroundStyle(StoicTheme.secondary(scheme))
                    }
                    if let selection = store.todaySelection {
                        Text("Preview: \(selection.passage.author) — \(selection.passage.quote)")
                            .font(.footnote)
                            .foregroundStyle(StoicTheme.secondary(scheme))
                            .lineLimit(2)
                            .accessibilityIdentifier("settings.reminder.preview")
                    }
                }

                Section("Random Lock Screen Quotes") {
                    Toggle("Random quotes", isOn: $randomQuotesEnabled)
                        .accessibilityIdentifier("settings.random.toggle")
                        .frame(minHeight: 44)
                        .id("randomQuotes")
                    Text("Quotes per day")
                        .foregroundStyle(randomQuotesEnabled ? StoicTheme.text(scheme) : StoicTheme.secondary(scheme))
                    Picker("Quotes per day", selection: $randomQuotesPerDay) {
                        Text("1").tag(1)
                        Text("2").tag(2)
                        Text("3").tag(3)
                    }
                    .pickerStyle(.segmented)
                    .disabled(!randomQuotesEnabled)
                    .accessibilityIdentifier("settings.random.count")
                    Picker("Waking starts", selection: $randomStartHour) {
                        ForEach(6..<12, id: \.self) { hour in
                            Text(hourLabel(hour)).tag(hour)
                        }
                    }
                    .disabled(!randomQuotesEnabled)
                    .accessibilityIdentifier("settings.random.start")
                    Picker("Waking ends", selection: $randomEndHour) {
                        ForEach(18..<23, id: \.self) { hour in
                            Text(hourLabel(hour)).tag(hour)
                        }
                    }
                    .disabled(!randomQuotesEnabled)
                    .accessibilityIdentifier("settings.random.end")
                    Text("A few full passages arrive on the Lock Screen during waking hours, at least 90 minutes apart.")
                        .font(.footnote)
                        .foregroundStyle(StoicTheme.secondary(scheme))
                }

                Section("Practice") {
                    Text(StreakCalculator.summary(streak: store.streak))
                        .accessibilityIdentifier("settings.streak")
                }

                Section("About") {
                    Text("Stoic is an offline daily reading of Marcus Aurelius, Epictetus, and Seneca.")
                    Text("Translations: George Long (Meditations), W. A. Oldfather (Enchiridion and Discourses), and Richard M. Gummere (Moral Letters).")
                        .accessibilityIdentifier("settings.credits")
                        .id("credits")
                    Text("No accounts, tracking, or analytics.")
                }
            }
            .scrollContentBackground(.hidden)
            .listSectionSpacing(10)
            .contentMargins(.bottom, 96, for: .scrollContent)
            .stoicBackground()
            .navigationTitle("Settings")
            .onAppear {
                reminderDate = dateFromStoredTime()
                widgetModeRaw = WidgetTimelinePlanner.mode().rawValue
                if randomQuotesPerDay < 1 || randomQuotesPerDay > 3 {
                    randomQuotesPerDay = 2
                }
                if ProcessInfo.processInfo.arguments.contains("-scrollSettingsCredits") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        proxy.scrollTo("credits", anchor: .bottom)
                    }
                }
                if ProcessInfo.processInfo.arguments.contains("-scrollSettingsRandom") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        proxy.scrollTo("randomQuotes", anchor: .top)
                    }
                }
            }
            }
            .onChange(of: reminderEnabled) { _, enabled in
                Task { await updateReminder(enabled: enabled) }
            }
            .onChange(of: reminderDate) { _, newValue in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                reminderHour = comps.hour ?? 8
                reminderMinute = comps.minute ?? 0
                Task { await updateReminder(enabled: reminderEnabled) }
            }
            .onChange(of: widgetModeRaw) { _, newValue in
                let mode = WidgetMode(rawValue: newValue) ?? .rotating
                WidgetTimelinePlanner.save(mode: mode)
                WidgetCenter.shared.reloadAllTimelines()
            }
            .onChange(of: randomQuotesEnabled) { _, enabled in
                Task { await updateRandomQuotes(enabled: enabled) }
            }
            .onChange(of: randomQuotesPerDay) { _, _ in
                Task { await updateRandomQuotes(enabled: randomQuotesEnabled) }
            }
            .onChange(of: randomStartHour) { _, _ in
                Task { await updateRandomQuotes(enabled: randomQuotesEnabled) }
            }
            .onChange(of: randomEndHour) { _, _ in
                Task { await updateRandomQuotes(enabled: randomQuotesEnabled) }
            }
        }
    }

    private func dateFromStoredTime() -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = reminderHour
        comps.minute = reminderMinute
        return Calendar.current.date(from: comps) ?? Date()
    }

    private func hourLabel(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        var comps = DateComponents()
        comps.hour = hour
        let date = Calendar.current.date(from: comps) ?? Date()
        return formatter.string(from: date)
    }

    private func updateReminder(enabled: Bool) async {
        if enabled {
            let granted = await NotificationScheduler.requestAuthorization()
            permissionDenied = !granted
            if !granted {
                reminderEnabled = false
                return
            }
        } else if !randomQuotesEnabled {
            permissionDenied = false
        }
        await NotificationScheduler.reschedule(
            enabled: reminderEnabled,
            hour: reminderHour,
            minute: reminderMinute,
            passages: store.passages,
            saved: store.savedStates()
        )
    }

    private func updateRandomQuotes(enabled: Bool) async {
        if enabled {
            let granted = await NotificationScheduler.requestAuthorization()
            permissionDenied = !granted
            if !granted {
                randomQuotesEnabled = false
                return
            }
        } else if !reminderEnabled {
            permissionDenied = false
        }
        if randomEndHour <= randomStartHour {
            randomEndHour = min(randomStartHour + 1, 22)
        }
        await NotificationScheduler.rescheduleRandom(
            settings: NotificationScheduler.currentRandomSettings(),
            passages: store.passages
        )
    }
}
