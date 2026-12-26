import Foundation

public enum CanonLoader {
    public static func load(from url: URL) throws -> Canon {
        let data = try Data(contentsOf: url)
        return try decode(data)
    }

    public static func loadFromModule() throws -> Canon {
        guard let url = Bundle.module.url(forResource: "canon", withExtension: "json") else {
            throw StoicCoreError.canonMissing
        }
        return try load(from: url)
    }

    public static func load(from bundle: Bundle) throws -> Canon {
        if let url = bundle.url(forResource: "canon", withExtension: "json") {
            return try load(from: url)
        }
        return try loadFromModule()
    }

    public static func decode(_ data: Data) throws -> Canon {
        let decoder = JSONDecoder()
        let canon: Canon
        do {
            canon = try decoder.decode(Canon.self, from: data)
        } catch {
            throw StoicCoreError.canonInvalid
        }
        try validate(canon)
        return canon
    }

    public static func validate(_ canon: Canon) throws {
        guard !canon.passages.isEmpty else { throw StoicCoreError.emptyCanon }
        var ids = Set<String>()
        var quotes = Set<String>()
        var citations = Set<String>()
        for passage in canon.passages {
            guard Citation.isValid(passage: passage) else {
                throw StoicCoreError.canonInvalid
            }
            guard ShortQuote.isValid(passage.shortQuote) else {
                throw StoicCoreError.canonInvalid
            }
            if !ids.insert(passage.id).inserted { throw StoicCoreError.canonInvalid }
            if !quotes.insert(passage.quote).inserted { throw StoicCoreError.canonInvalid }
            let citationKey = "\(passage.author)|\(passage.work)|\(passage.section)"
            if !citations.insert(citationKey).inserted { throw StoicCoreError.canonInvalid }
        }
    }
}
