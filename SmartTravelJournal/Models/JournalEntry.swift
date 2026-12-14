import Foundation
import SwiftData

/// One journal entry: what happened, how it felt, where and when.
@Model
final class JournalEntry {
    @Attribute(.unique) var id: UUID
    var title: String
    var body: String
    var moodRawValue: String
    var latitude: Double
    var longitude: Double
    var timestamp: Date
    var imageName: String

    /// Cached AI tags (Foundation Models), comma-separated.
    var smartTagsCSV: String?

    /// The inverse side of Trip.entries.
    var trip: Trip?

    init(
        id: UUID = UUID(),
        title: String,
        body: String,
        mood: Mood,
        latitude: Double,
        longitude: Double,
        timestamp: Date = .now,
        imageName: String = "trip_beach",
        smartTagsCSV: String? = nil
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.moodRawValue = mood.rawValue
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
        self.imageName = imageName
        self.smartTagsCSV = smartTagsCSV
    }

    var mood: Mood {
        get { Mood(rawValue: moodRawValue) ?? .calm }
        set { moodRawValue = newValue.rawValue }
    }

    /// True when the entry was saved before a location was detected.
    var hasLocation: Bool {
        !(latitude == 0 && longitude == 0)
    }
}
