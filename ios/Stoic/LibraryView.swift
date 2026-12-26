import SwiftUI
import StoicCore

struct LibraryView: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.colorScheme) private var scheme
    @State private var filter: AuthorFilter = .all
    @State private var query = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(AuthorFilter.allCases) { item in
                        Button {
                            filter = item
                        } label: {
                            Text(item.rawValue)
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(
                                    filter == item ? StoicTheme.accent(scheme) : StoicTheme.accentSoft(scheme),
                                    in: Capsule()
                                )
                                .foregroundStyle(filter == item ? StoicTheme.buttonLabel(scheme) : StoicTheme.text(scheme))
                        }
                        .accessibilityIdentifier("library.filter.\(item.rawValue.lowercased())")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

                TextField("Search passages or themes", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("library.search")

                ScrollViewReader { proxy in
                    List(filtered) { passage in
                        NavigationLink {
                            PassageCardView(
                                passage: passage,
                                showPractice: false,
                                pastReflection: store.reflection(for: passage.id)
                            )
                            .stoicBackground()
                            .navigationTitle(passage.author)
                            .navigationBarTitleDisplayMode(.inline)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(passage.author)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(StoicTheme.secondary(scheme))
                                Text(passage.quote)
                                    .font(.system(.body, design: .serif))
                                    .foregroundStyle(StoicTheme.text(scheme))
                                    .lineLimit(3)
                                Text(passage.citationLine)
                                    .font(.footnote)
                                    .foregroundStyle(StoicTheme.secondary(scheme))
                            }
                            .padding(.vertical, 6)
                        }
                        .accessibilityIdentifier("library.row.\(passage.id)")
                        .listRowBackground(StoicTheme.surface(scheme))
                        .id(passage.id)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .contentMargins(.bottom, 96, for: .scrollContent)
                    .onAppear {
                        if ProcessInfo.processInfo.arguments.contains("-scrollLibraryEnd"),
                           let last = filtered.last {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                proxy.scrollTo(last.id, anchor: .bottom)
                            }
                        }
                    }
                }
            }
            .stoicBackground()
            .navigationTitle("Library")
        }
    }

    private var filtered: [Passage] {
        store.passages.filter { passage in
            if filter == .saved && !store.isSaved(passage.id) { return false }
            if filter != .saved && !filter.matches(passage) { return false }
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return true }
            let haystack = (
                [passage.quote, passage.author, passage.work, passage.section, passage.meaning]
                    + passage.themes
            ).joined(separator: " ").lowercased()
            return haystack.contains(trimmed.lowercased())
        }
    }
}
