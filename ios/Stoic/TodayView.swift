import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            Group {
                if let passage = store.displayedTodayPassage {
                    PassageCardView(
                        passage: passage,
                        isResurfaced: store.focusedPassageID == nil && (store.todaySelection?.isResurfaced ?? false),
                        showPractice: store.focusedPassageID == nil || store.focusedPassageID == store.todaySelection?.passage.id
                    )
                } else {
                    ContentUnavailableView("Canon unavailable", systemImage: "book.closed")
                }
            }
            .stoicBackground()
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if store.streak > 0 {
                        Text(StreakCalculatorLabel.short(store.streak))
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(StoicTheme.secondary(scheme))
                            .accessibilityIdentifier("today.streak")
                    }
                }
            }
        }
    }
}

enum StreakCalculatorLabel {
    static func short(_ streak: Int) -> String {
        streak == 0 ? "Begin" : "\(streak)d"
    }
}
