import SwiftUI
import StoicCore

struct PassageCardView: View {
    let passage: Passage
    var isResurfaced: Bool = false
    var showPractice: Bool = true
    var pastReflection: String? = nil

    @EnvironmentObject private var store: LibraryStore
    @Environment(\.colorScheme) private var scheme
    @State private var expanded = ProcessInfo.processInfo.arguments.contains("-expandMeaning")
    @State private var reflectionDraft = ""

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if isResurfaced {
                    Text("Saved passage resurfacing")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(StoicTheme.accent(scheme))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(StoicTheme.accentSoft(scheme), in: Capsule())
                        .accessibilityIdentifier("today.resurfaced")
                }

                Text(passage.author.uppercased())
                    .font(.caption.weight(.semibold))
                    .tracking(1.1)
                    .foregroundStyle(StoicTheme.secondary(scheme))
                    .accessibilityIdentifier("today.author")

                Text(passage.quote)
                    .font(.system(.title2, design: .serif))
                    .foregroundStyle(StoicTheme.text(scheme))
                    .lineSpacing(6)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("today.quote")

                VStack(alignment: .leading, spacing: 4) {
                    Text(passage.citationLine)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(StoicTheme.secondary(scheme))
                        .accessibilityIdentifier("today.citation")
                    Text(passage.translatorLine)
                        .font(.footnote)
                        .foregroundStyle(StoicTheme.secondary(scheme))
                        .accessibilityIdentifier("today.translator")
                }

                FlowThemes(themes: passage.themes)

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        expanded.toggle()
                    }
                } label: {
                    HStack {
                        Text("What this means")
                            .font(.body.weight(.semibold))
                        Spacer()
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    }
                    .foregroundStyle(StoicTheme.accent(scheme))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .accessibilityIdentifier("today.expand")
                .accessibilityLabel("What this means")

                if expanded {
                    VStack(alignment: .leading, spacing: 16) {
                        labeledBlock(title: "Meaning", text: passage.meaning, id: "today.meaning")
                        labeledBlock(title: "A modern moment", text: passage.scenario, id: "today.scenario")
                        if let pastReflection, !pastReflection.isEmpty {
                            labeledBlock(title: "Your earlier note", text: pastReflection, id: "library.pastReflection")
                        }
                    }
                    .transition(.opacity)
                }

                if showPractice {
                    practiceBar
                        .id("practice")
                }

                HStack(spacing: 12) {
                    Button {
                        store.toggleSaved(passage)
                    } label: {
                        Image(systemName: store.isSaved(passage.id) ? "heart.fill" : "heart")
                            .font(.title3)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityIdentifier("today.bookmark")
                    .accessibilityLabel(store.isSaved(passage.id) ? "Remove from saved" : "Save passage")

                    ShareLink(item: passage.shareText) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.title3)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityIdentifier("today.share")
                    .accessibilityLabel("Share passage")

                    Spacer()
                }
                .foregroundStyle(StoicTheme.accent(scheme))
                .id("cardBottom")
            }
            .padding(22)
            .background(StoicTheme.surface(scheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .padding(.bottom, 96)
        }
        .onAppear {
            reflectionDraft = store.todayReflection
            if ProcessInfo.processInfo.arguments.contains("-scrollToPractice") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation {
                        proxy.scrollTo("cardBottom", anchor: .bottom)
                    }
                }
            }
        }
        }
    }

    private var practiceBar: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(passage.practice)
                .font(.body)
                .foregroundStyle(StoicTheme.text(scheme))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("today.practiceText")

            Button {
                store.markPracticeComplete()
            } label: {
                Text(store.todayPracticeComplete ? "Practice noted for today" : "I'll try this today")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(StoicTheme.buttonLabel(scheme))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(StoicTheme.accent(scheme), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(store.todayPracticeComplete)
            .accessibilityIdentifier("today.practice")

            TextField("Optional one-line reflection", text: $reflectionDraft)
                .textFieldStyle(.roundedBorder)
                .frame(minHeight: 44)
                .accessibilityIdentifier("today.reflection")
                .onSubmit {
                    store.saveReflection(reflectionDraft)
                }
                .onChange(of: reflectionDraft) { _, newValue in
                    store.saveReflection(newValue)
                }
        }
        .padding(16)
        .background(StoicTheme.accentSoft(scheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func labeledBlock(title: String, text: String, id: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(StoicTheme.secondary(scheme))
            Text(text)
                .font(.body)
                .foregroundStyle(StoicTheme.text(scheme))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(id)
        }
    }
}

private struct FlowThemes: View {
    let themes: [String]
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 8) {
            ForEach(themes, id: \.self) { theme in
                Text(theme)
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(StoicTheme.accentSoft(scheme), in: Capsule())
                    .foregroundStyle(StoicTheme.secondary(scheme))
            }
        }
        .accessibilityIdentifier("today.themes")
    }
}
