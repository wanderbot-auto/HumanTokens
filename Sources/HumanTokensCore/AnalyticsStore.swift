import Foundation

public actor AnalyticsStore {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(filename: String = "analytics.json") {
        let supportRoot = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let directory = supportRoot.appendingPathComponent("HumanTokens", isDirectory: true)
        self.fileURL = directory.appendingPathComponent(filename)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    public func load() -> AnalyticsJournal {
        do {
            let data = try Data(contentsOf: fileURL)
            return try decoder.decode(AnalyticsJournal.self, from: data)
        } catch {
            return AnalyticsJournal()
        }
    }

    public func save(_ journal: AnalyticsJournal) {
        let pruned = prune(journal)
        do {
            let directory = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
            let data = try encoder.encode(pruned)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            // Non-fatal persistence failure; the in-memory session still drives the dashboard.
        }
    }

    private func prune(_ journal: AnalyticsJournal) -> AnalyticsJournal {
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date()) else {
            return journal
        }
        return AnalyticsJournal(sessions: journal.sessions.filter { $0.endDate >= cutoff })
    }
}
