import Foundation

/// A trip summary built from the entries alone, shown when the on-device model cannot run
/// (no Apple Intelligence, or the Simulator). It only restates what the entries say: how many
/// there are, over how many days, the leading mood, and the first and last entry.
enum TripDigest {

    static func summary(for trip: Trip) -> TripSummary {
        let entries = trip.entriesByDate
        guard let first = entries.first, let last = entries.last else {
            return TripSummary(
                summary: String(localized: "Add journal entries to generate an AI trip summary."),
                highlights: []
            )
        }

        var sentences: [String] = []
        if let mood = trip.dominantMood {
            sentences.append(String(localized: "\(trip.entryCountText) over \(trip.dayCountText), mostly \(mood.label.lowercased())."))
        } else {
            sentences.append(String(localized: "\(trip.entryCountText) over \(trip.dayCountText), with a mix of moods."))
        }

        guard entries.count > 1 else {
            sentences.append(String(localized: "It starts with \(first.title)."))
            return TripSummary(summary: sentences.joined(separator: " "), highlights: [])
        }
        sentences.append(String(localized: "It runs from \(first.title) to \(last.title)."))

        // Highlights: the entries with the brightest mood, earlier ones first on a tie.
        let highlights = entries.enumerated()
            .sorted { ($0.element.mood.numericValue, -$0.offset) > ($1.element.mood.numericValue, -$1.offset) }
            .prefix(3)
            .map(\.element.title)

        return TripSummary(summary: sentences.joined(separator: " "), highlights: Array(highlights))
    }
}
