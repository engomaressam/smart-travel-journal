import Foundation
import SwiftData

/// A trip and its journal entries. Deleting a trip deletes its entries.
@Model
final class Trip {
    @Attribute(.unique) var id: UUID
    var title: String
    var startDate: Date
    var endDate: Date
    var coverImageName: String

    /// Cached AI output (Foundation Models), so the summary is not generated again on every visit.
    var aiSummary: String?
    var aiHighlightsCSV: String?

    @Relationship(deleteRule: .cascade, inverse: \JournalEntry.trip)
    var entries: [JournalEntry] = []

    init(
        id: UUID = UUID(),
        title: String,
        startDate: Date,
        endDate: Date,
        coverImageName: String = "trip_beach",
        aiSummary: String? = nil,
        aiHighlightsCSV: String? = nil
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.coverImageName = coverImageName
        self.aiSummary = aiSummary
        self.aiHighlightsCSV = aiHighlightsCSV
    }
}

extension Trip {

    /// "1 entry", "4 entries"
    var entryCountText: String {
        entries.count == 1 ? String(localized: "1 entry") : String(localized: "\(entries.count) entries")
    }

    /// "May 2, 2026 – May 7, 2026"
    var dateRangeText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return "\(formatter.string(from: startDate)) – \(formatter.string(from: endDate))"
    }
}
