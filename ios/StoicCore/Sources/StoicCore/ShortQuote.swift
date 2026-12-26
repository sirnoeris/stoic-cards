import Foundation

public enum ShortQuote {
    public static let maximumCount = 65
    public static let endingPunctuation: Set<Character> = [".", "!", "?"]

    public static func isValid(_ shortQuote: String) -> Bool {
        let trimmed = shortQuote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= maximumCount else { return false }
        guard let last = trimmed.last, endingPunctuation.contains(last) else { return false }
        return true
    }
}
