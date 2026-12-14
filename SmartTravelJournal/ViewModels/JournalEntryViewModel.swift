import Foundation
import SwiftData

/// State of the journal entry editor, plus entry create, update, delete and search.
@Observable
final class JournalEntryViewModel {

    var title: String = ""
    var body: String = ""
    var mood: Mood = .calm
    var imageName: String = "trip_beach"
    var latitude: Double = 0.0
    var longitude: Double = 0.0
    var timestamp: Date = .now

    /// The entry being edited, or nil when the editor creates a new one.
    private(set) var editingEntry: JournalEntry? = nil

    // Editor lifecycle

    /// Prepares an empty form for a new entry.
    func startNewEntry() {
        editingEntry = nil
        resetForm()
    }

    /// Fills the form from an existing entry.
    func startEditing(_ entry: JournalEntry) {
        editingEntry = entry
        title = entry.title
        body = entry.body
        mood = entry.mood
        imageName = entry.imageName
        latitude = entry.latitude
        longitude = entry.longitude
        timestamp = entry.timestamp
    }

    var isEditing: Bool { editingEntry != nil }

    var hasCoordinates: Bool { !(latitude == 0 && longitude == 0) }

    // Save

    /// Creates a new entry on the trip, or updates the one being edited.
    func saveEntry(to trip: Trip, context: ModelContext) {
        if let entry = editingEntry {
            updateEntry(entry)
        } else {
            let entry = JournalEntry(
                title: title.trimmingCharacters(in: .whitespaces),
                body: body,
                mood: mood,
                latitude: latitude,
                longitude: longitude,
                timestamp: timestamp,
                imageName: imageName
            )
            trip.entries.append(entry)
            context.insert(entry)
            // A new entry changes the trip, so the cached AI summary is out of date.
            trip.aiSummary = nil
            trip.aiHighlightsCSV = nil
        }
        try? context.save()
        resetForm()
    }

    func updateEntry(_ entry: JournalEntry) {
        let textChanged = entry.title != title || entry.body != body
        entry.title = title.trimmingCharacters(in: .whitespaces)
        entry.body = body
        entry.mood = mood
        entry.imageName = imageName
        entry.latitude = latitude
        entry.longitude = longitude
        entry.timestamp = timestamp
        if textChanged {
            // The AI tags and the trip summary describe the old text.
            entry.smartTagsCSV = nil
            entry.trip?.aiSummary = nil
            entry.trip?.aiHighlightsCSV = nil
        }
        editingEntry = nil
    }

    func deleteEntry(_ entry: JournalEntry, context: ModelContext) {
        if let trip = entry.trip {
            trip.aiSummary = nil
            trip.aiHighlightsCSV = nil
        }
        context.delete(entry)
        try? context.save()
    }

    // Search

    /// Entries whose title or body contains the search text and, when `mood` is set, that have that mood.
    func filteredEntries(_ entries: [JournalEntry], searchText: String, mood: Mood? = nil) -> [JournalEntry] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        return entries.filter { entry in
            if let mood, entry.mood != mood { return false }
            if query.isEmpty { return true }
            return entry.title.localizedStandardContains(query) || entry.body.localizedStandardContains(query)
        }
    }

    // Helpers

    var isFormValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func resetForm() {
        title = ""
        body = ""
        mood = .calm
        imageName = "trip_beach"
        latitude = 0.0
        longitude = 0.0
        timestamp = .now
    }
}
