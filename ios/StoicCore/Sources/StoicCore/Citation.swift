import Foundation

public enum Citation {
    /// Renders work and section without repeating the work name.
    public static func line(work: String, section: String) -> String {
        let trimmedWork = work.trimmingCharacters(in: .whitespacesAndNewlines)
        var trimmedSection = section.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedSection.lowercased().hasPrefix(trimmedWork.lowercased()) {
            trimmedSection = String(trimmedSection.dropFirst(trimmedWork.count))
                .trimmingCharacters(in: CharacterSet(charactersIn: " ,·.-"))
        }
        if trimmedSection.isEmpty {
            return trimmedWork
        }
        return "\(trimmedWork) \(trimmedSection)"
    }

    public static func isValid(passage: Passage) -> Bool {
        let fields = [
            passage.id, passage.author, passage.quote, passage.shortQuote, passage.work,
            passage.section, passage.translator, passage.meaning,
            passage.scenario, passage.practice
        ]
        guard fields.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            return false
        }
        guard (2...3).contains(passage.themes.count) else { return false }
        guard passage.themes.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            return false
        }
        let allowedAuthors = ["Marcus Aurelius", "Epictetus", "Seneca"]
        guard allowedAuthors.contains(passage.author) else { return false }
        let allowedWorks = ["Meditations", "Enchiridion", "Discourses", "Letters"]
        guard allowedWorks.contains(passage.work) else { return false }
        let allowedTranslators = ["George Long", "W. A. Oldfather", "Richard M. Gummere"]
        guard allowedTranslators.contains(passage.translator) else { return false }
        if passage.section.localizedCaseInsensitiveContains(passage.work) {
            return false
        }
        return true
    }
}
