import Foundation

public enum StoicDeepLink {
    public static let scheme = "stoic"
    public static let passageHost = "passage"
    public static let passageUserInfoKey = "passageID"

    public static func passageURL(id: String) -> URL? {
        var components = URLComponents()
        components.scheme = scheme
        components.host = passageHost
        components.path = "/\(id)"
        return components.url
    }

    public static func passageID(from url: URL) -> String? {
        guard url.scheme == scheme else { return nil }
        if url.host == passageHost {
            let trimmed = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            return trimmed.isEmpty ? nil : trimmed
        }
        let parts = url.path.split(separator: "/").map(String.init)
        if parts.count >= 2, parts[0] == passageHost {
            return parts[1]
        }
        return nil
    }
}
