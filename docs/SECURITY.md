# Stoic — Security and privacy

Stoic is offline-only.

- No accounts, sign-in, or cloud sync.
- No analytics, tracking, advertising, or third-party SDKs.
- No network calls for reading, saving, or reminders.
- Favorites, practice completions, reflections, streak metadata, and resurfacing dates stay in on-device SwiftData.
- Widgets read the shared canon and an App Group snapshot of resurfacing metadata only.
- Morning reminders and optional random quote notifications are local `UNUserNotificationCenter` notifications scheduled on device.
- The app does not request contacts, location, camera, microphone, or photo access.

If a reminder is enabled, iOS asks for notification permission. That permission is used only to show the local morning passage.
