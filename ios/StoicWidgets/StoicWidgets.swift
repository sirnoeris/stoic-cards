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
        StoicEntry(date: Date(), passage: loadPassage(for: Date())?.passage, isResurfaced: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (StoicEntry) -> Void) {
        completion(entry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StoicEntry>) -> Void) {
        let now = Date()
        let entry = entry(for: now)
        let nextMidnight = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 1),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(60 * 60 * 6)
        completion(Timeline(entries: [entry], policy: .after(nextMidnight)))
    }

    private func entry(for date: Date) -> StoicEntry {
        let selection = loadPassage(for: date)
        return StoicEntry(date: date, passage: selection?.passage, isResurfaced: selection?.isResurfaced ?? false)
    }

    private func loadPassage(for date: Date) -> DailySelection? {
        guard let canon = try? CanonLoader.load(from: .main) else { return nil }
        return DailySelector.selection(
            on: date,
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
        switch family {
        case .accessoryInline:
            Text(inlineText)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.passage?.author ?? "Stoic")
                    .font(.caption.weight(.semibold))
                Text(entry.passage?.quote ?? "Today’s passage")
                    .font(.caption)
                    .lineLimit(2)
            }
        default:
            homeScreen
        }
    }

    private var inlineText: String {
        if let passage = entry.passage {
            return "\(passage.author): \(passage.themes.first ?? "Stoic")"
        }
        return "Stoic"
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
        .description("A warm literary card with today’s Stoic quote.")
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
        .description("Today’s quote or theme on the Lock Screen.")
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
