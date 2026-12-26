import SwiftUI
import WidgetKit
import StoicCore

struct StoicEntry: TimelineEntry {
    let date: Date
    let passage: Passage?
    let isResurfaced: Bool
}

struct StoicProvider: TimelineProvider {
    func placeholder(in context: Context) -> StoicEntry {
        StoicEntry(date: Date(), passage: loadSlots(from: Date()).first?.passage, isResurfaced: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (StoicEntry) -> Void) {
        completion(entry(from: loadSlots(from: Date()).first, fallbackDate: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StoicEntry>) -> Void) {
        let now = Date()
        let slots = loadSlots(from: now)
        let entries = slots.map { slot in
            StoicEntry(date: slot.date, passage: slot.passage, isResurfaced: slot.isResurfaced)
        }
        let fallback = [StoicEntry(date: now, passage: nil, isResurfaced: false)]
        let timelineEntries = entries.isEmpty ? fallback : entries
        let reloadAfter: Date
        if WidgetTimelinePlanner.mode() == .rotating, let last = timelineEntries.last {
            reloadAfter = last.date.addingTimeInterval(WidgetTimelinePlanner.rotatingInterval)
        } else {
            reloadAfter = Calendar.current.nextDate(
                after: now,
                matching: DateComponents(hour: 0, minute: 1),
                matchingPolicy: .nextTime
            ) ?? now.addingTimeInterval(60 * 60 * 6)
        }
        completion(Timeline(entries: timelineEntries, policy: .after(reloadAfter)))
    }

    private func entry(from slot: WidgetTimelineSlot?, fallbackDate: Date) -> StoicEntry {
        StoicEntry(
            date: slot?.date ?? fallbackDate,
            passage: slot?.passage,
            isResurfaced: slot?.isResurfaced ?? false
        )
    }

    private func loadSlots(from date: Date) -> [WidgetTimelineSlot] {
        guard let canon = try? CanonLoader.load(from: .main) else { return [] }
        return WidgetTimelinePlanner.plan(
            mode: WidgetTimelinePlanner.mode(),
            now: date,
            passages: canon.passages,
            saved: AppGroupStore.loadResurfacing()
        )
    }
}

struct StoicWidgetView: View {
    var entry: StoicEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text(inlineText)
            case .accessoryRectangular:
                lockScreenQuote
            default:
                homeScreen
            }
        }
        .widgetURL(deepLink)
    }

    private var deepLink: URL? {
        guard let id = entry.passage?.id else { return nil }
        return StoicDeepLink.passageURL(id: id)
    }

    private var inlineText: String {
        if let passage = entry.passage {
            return passage.shortQuote
        }
        return "Stoic"
    }

    private var lockScreenQuote: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.passage?.shortQuote ?? "Open Stoic for today’s passage.")
                .font(.caption)
                .lineLimit(3)
                .minimumScaleFactor(0.85)
                .multilineTextAlignment(.leading)
            if let passage = entry.passage {
                Text("— \(passage.shortAuthorName)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .opacity(0.8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var homeScreen: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(entry.passage?.author.uppercased() ?? "STOIC")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(scheme == .dark ? Color(red: 0.77, green: 0.73, blue: 0.68) : Color(red: 0.33, green: 0.30, blue: 0.26))
            Text(entry.passage?.quote ?? "Open Stoic for today’s passage.")
                .font(.system(family == .systemSmall ? .footnote : .body, design: .serif))
                .foregroundStyle(scheme == .dark ? Color(red: 0.90, green: 0.88, blue: 0.83) : Color(red: 0.16, green: 0.15, blue: 0.12))
                .lineLimit(family == .systemSmall ? 5 : 6)
            Spacer(minLength: 0)
            if let passage = entry.passage {
                Text(passage.citationLine)
                    .font(.caption2)
                    .foregroundStyle(scheme == .dark ? Color(red: 0.77, green: 0.73, blue: 0.68) : Color(red: 0.33, green: 0.30, blue: 0.26))
            }
        }
        .padding(4)
    }
}

struct StoicHomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StoicHomeWidget", provider: StoicProvider()) { entry in
            StoicWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    StoicWidgetBackground()
                }
        }
        .configurationDisplayName("Today’s Passage")
        .description("A warm literary card with a Stoic quote.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct StoicLockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StoicLockWidget", provider: StoicProvider()) { entry in
            StoicWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
        .configurationDisplayName("Stoic Lock Screen")
        .description("A short Stoic quote on the Lock Screen.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

private struct StoicWidgetBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        scheme == .dark
            ? Color(red: 0.086, green: 0.078, blue: 0.071)
            : Color(red: 0.957, green: 0.937, blue: 0.902)
    }
}

@main
struct StoicWidgetsBundle: WidgetBundle {
    var body: some Widget {
        StoicHomeWidget()
        StoicLockWidget()
    }
}
