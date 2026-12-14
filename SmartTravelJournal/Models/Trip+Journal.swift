import Foundation

/// How many entries of a trip have one mood.
struct MoodCount: Identifiable, Equatable {
    let mood: Mood
    let count: Int

    var id: Mood { mood }
}

extension Trip {

    /// The trip's entries, oldest first.
    var entriesByDate: [JournalEntry] {
        entries.sorted { $0.timestamp < $1.timestamp }
    }

    /// How many calendar days the trip covers, counting the first and the last day.
    var dayCount: Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: startDate),
            to: calendar.startOfDay(for: endDate)
        ).day ?? 0
        return max(days, 0) + 1
    }

    /// "1 day", "6 days"
    var dayCountText: String {
        dayCount == 1 ? String(localized: "1 day") : String(localized: "\(dayCount) days")
    }

    /// The moods of the trip's entries, most common first. Ties keep the order of `Mood.allCases`.
    var moodCounts: [MoodCount] {
        let order = Mood.allCases
        return order
            .map { mood in MoodCount(mood: mood, count: entries.filter { $0.mood == mood }.count) }
            .filter { $0.count > 0 }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return (order.firstIndex(of: lhs.mood) ?? 0) < (order.firstIndex(of: rhs.mood) ?? 0)
            }
    }

    /// The mood with the most entries, or nil when the trip has no entries or two moods share the lead.
    var dominantMood: Mood? {
        let counts = moodCounts
        guard let first = counts.first else { return nil }
        if counts.count > 1 && counts[1].count == first.count { return nil }
        return first.mood
    }

    /// The whole trip as plain text for the share sheet: title, dates, the saved AI summary
    /// when there is one, then every entry in date order with its mood and where it was written.
    var journalText: String {
        var lines = [title, "\(dateRangeText) · \(dayCountText) · \(entryCountText)"]
        if let aiSummary, !aiSummary.isEmpty {
            lines += ["", aiSummary]
        }
        for entry in entriesByDate {
            lines.append("")
            lines.append("\(entry.timestamp.formatted(date: .abbreviated, time: .shortened)) · \(entry.mood.label)")
            lines.append(entry.title)
            if !entry.body.isEmpty {
                lines.append(entry.body)
            }
            if entry.hasLocation {
                lines.append(String(format: "Location: %.4f, %.4f", entry.latitude, entry.longitude))
            }
        }
        return lines.joined(separator: "\n")
    }
}
