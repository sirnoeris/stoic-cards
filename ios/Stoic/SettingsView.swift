import SwiftUI
import StoicCore

struct SettingsView: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.colorScheme) private var scheme
    @AppStorage("appearancePreference") private var appearanceRaw = AppearancePreference.system.rawValue
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderHour") private var reminderHour = 8
    @AppStorage("reminderMinute") private var reminderMinute = 0
    @State private var reminderDate = Date()
    @State private var permissionDenied = false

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
                if ProcessInfo.processInfo.arguments.contains("-scrollSettingsCredits") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        proxy.scrollTo("credits", anchor: .bottom)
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
        }
    }

    private func dateFromStoredTime() -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = reminderHour
        comps.minute = reminderMinute
        return Calendar.current.date(from: comps) ?? Date()
    }

    private func updateReminder(enabled: Bool) async {
        if enabled {
            let granted = await NotificationScheduler.requestAuthorization()
            permissionDenied = !granted
            if !granted {
                reminderEnabled = false
                return
            }
        } else {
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
}
