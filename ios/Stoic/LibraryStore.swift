import Foundation
import StoicCore
import SwiftData
import SwiftUI
import WidgetKit

@MainActor
final class LibraryStore: ObservableObject {
    @Published var canon: Canon
    @Published var savedIDs: Set<String> = []
    @Published var todaySelection: DailySelection?
    @Published var todayPracticeComplete = false
    @Published var todayReflection = ""
    @Published var streak = 0
    @Published var lastError: String?
    @Published var focusedPassageID: String?

    private let context: ModelContext
    private let calendar = Calendar.current

    init(canon: Canon, context: ModelContext) {
        self.canon = canon
        self.context = context
        refresh()
    }

    var passages: [Passage] { canon.passages }

    var displayedTodayPassage: Passage? {
        if let focusedPassageID, let passage = passage(id: focusedPassageID) {
            return passage
        }
        return todaySelection?.passage
    }

    func openPassage(id: String) {
        guard passage(id: id) != nil else { return }
        focusedPassageID = id
    }

    func refresh(now: Date = Date()) {
        do {
            let saved = try context.fetch(FetchDescriptor<SavedPassage>())
            savedIDs = Set(saved.map(\.passageID))
            let states = saved.map {
                SavedPassageState(
                    passageID: $0.passageID,
                    savedAt: $0.savedAt,
                    nextResurfaceDay: $0.nextResurfaceDay,
                    resurfaceStage: $0.resurfaceStage
                )
            }
            AppGroupStore.saveResurfacing(states)
            todaySelection = DailySelector.selection(
                on: now,
                passages: passages,
                saved: states,
                calendar: calendar
            )
            if let selection = todaySelection, selection.isResurfaced {
                markResurfaceShown(passageID: selection.passage.id, on: selection.dayKey)
            }
            let dayKey = DayKey.make(from: now, calendar: calendar)
            if let record = try practice(for: dayKey) {
                todayPracticeComplete = record.completed
                todayReflection = record.reflection
            } else {
                todayPracticeComplete = false
                todayReflection = ""
            }
            let practiced = try practicedDays()
            streak = StreakCalculator.currentStreak(
                practicedDays: practiced,
                today: dayKey,
                calendar: calendar
            )
            lastError = nil
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func passage(id: String) -> Passage? {
        passages.first { $0.id == id }
    }

    func isSaved(_ id: String) -> Bool {
        savedIDs.contains(id)
    }

    func toggleSaved(_ passage: Passage, now: Date = Date()) {
        do {
            if let existing = try saved(for: passage.id) {
                context.delete(existing)
            } else {
                let day = DayKey.make(from: now, calendar: calendar)
                let next = SpacedReturn.initialNextDay(savedOn: day, calendar: calendar)
                context.insert(
                    SavedPassage(
                        passageID: passage.id,
                        savedAt: now,
                        nextResurfaceDay: next,
                        resurfaceStage: 0
                    )
                )
            }
            try context.save()
            refresh(now: now)
        } catch {
            lastError = error.localizedDescription
        }
    }

    func markPracticeComplete(now: Date = Date()) {
        guard let selection = todaySelection else { return }
        upsertPractice(
            dayKey: selection.dayKey,
            passageID: selection.passage.id,
            completed: true,
            reflection: todayReflection,
            now: now
        )
        Haptics.practiceComplete()
        refresh(now: now)
    }

    func saveReflection(_ text: String, now: Date = Date()) {
        guard let selection = todaySelection else { return }
        todayReflection = text
        upsertPractice(
            dayKey: selection.dayKey,
            passageID: selection.passage.id,
            completed: todayPracticeComplete,
            reflection: text,
            now: now
        )
    }

    func reflection(for passageID: String) -> String? {
        do {
            let records = try context.fetch(FetchDescriptor<PracticeRecord>())
            return records
                .filter { $0.passageID == passageID && !$0.reflection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .sorted { $0.updatedAt > $1.updatedAt }
                .first?
                .reflection
        } catch {
            return nil
        }
    }

    func savedStates() -> [SavedPassageState] {
        do {
            return try context.fetch(FetchDescriptor<SavedPassage>()).map {
                SavedPassageState(
                    passageID: $0.passageID,
                    savedAt: $0.savedAt,
                    nextResurfaceDay: $0.nextResurfaceDay,
                    resurfaceStage: $0.resurfaceStage
                )
            }
        } catch {
            return []
        }
    }

    private func upsertPractice(dayKey: String, passageID: String, completed: Bool, reflection: String, now: Date) {
        do {
            if let record = try practice(for: dayKey) {
                record.passageID = passageID
                record.completed = completed
                record.reflection = reflection
                record.updatedAt = now
            } else {
                context.insert(
                    PracticeRecord(
                        dayKey: dayKey,
                        passageID: passageID,
                        completed: completed,
                        reflection: reflection,
                        updatedAt: now
                    )
                )
            }
            try context.save()
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func markResurfaceShown(passageID: String, on dayKey: String) {
        do {
            guard let saved = try saved(for: passageID) else { return }
            guard saved.nextResurfaceDay != nil, saved.nextResurfaceDay! <= dayKey else { return }
            let advanced = SpacedReturn.advance(
                from: saved.resurfaceStage,
                shownOn: dayKey,
                calendar: calendar
            )
            saved.resurfaceStage = advanced.stage
            saved.nextResurfaceDay = advanced.nextDay
            try context.save()
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func saved(for id: String) throws -> SavedPassage? {
        let descriptor = FetchDescriptor<SavedPassage>(predicate: #Predicate { $0.passageID == id })
        return try context.fetch(descriptor).first
    }

    private func practice(for dayKey: String) throws -> PracticeRecord? {
        let descriptor = FetchDescriptor<PracticeRecord>(predicate: #Predicate { $0.dayKey == dayKey })
        return try context.fetch(descriptor).first
    }

    private func practicedDays() throws -> Set<String> {
        let records = try context.fetch(FetchDescriptor<PracticeRecord>())
        return Set(records.filter(\.completed).map(\.dayKey))
    }
}
