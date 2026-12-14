import Foundation

/// Four sample trips with entries around the world, so the map and charts have something to show.
/// Added from the empty Trips screen ("Add Sample Trips").
enum SampleData {

    struct EntrySeed {
        let title: String
        let body: String
        let mood: Mood
        let latitude: Double
        let longitude: Double
        let day: Int
        let hour: Int
        let imageName: String
    }

    struct TripSeed {
        let title: String
        let year: Int
        let month: Int
        let startDay: Int
        let endDay: Int
        let coverImageName: String
        let entries: [EntrySeed]
    }

    static let trips: [TripSeed] = [
        TripSeed(
            title: "Nile Journey: Cairo to Luxor", year: 2026, month: 2, startDay: 10, endDay: 17,
            coverImageName: "trip_desert",
            entries: [
                EntrySeed(title: "The Giza pyramids", body: "Walked around Khufu's pyramid early, before the crowds, then watched the Sphinx catch the morning light.",
                          mood: .excited, latitude: 29.9792, longitude: 31.1342, day: 10, hour: 9, imageName: "trip_desert"),
                EntrySeed(title: "Egyptian Museum", body: "Spent the afternoon with the Tutankhamun collection and the royal mummies. Too much to see in one visit.",
                          mood: .happy, latitude: 30.0478, longitude: 31.2336, day: 11, hour: 15, imageName: "trip_city"),
                EntrySeed(title: "Karnak temple", body: "The hypostyle hall is a forest of columns. Took the evening train south and arrived tired but happy.",
                          mood: .happy, latitude: 25.7188, longitude: 32.6573, day: 14, hour: 11, imageName: "trip_desert"),
                EntrySeed(title: "Felucca at sunset", body: "A quiet sail on the Nile with mint tea while the west bank turned gold.",
                          mood: .calm, latitude: 25.6989, longitude: 32.6421, day: 16, hour: 18, imageName: "trip_beach")
            ]
        ),
        TripSeed(
            title: "Lisbon by the Sea", year: 2026, month: 5, startDay: 2, endDay: 7,
            coverImageName: "trip_beach",
            entries: [
                EntrySeed(title: "Fado in Alfama", body: "Wandered the narrow streets and listened to fado in a tiny tavern until late.",
                          mood: .happy, latitude: 38.7139, longitude: -9.1334, day: 2, hour: 21, imageName: "trip_city"),
                EntrySeed(title: "Belem tower and pastries", body: "Queued for pasteis de Belem, then walked along the river to the tower.",
                          mood: .excited, latitude: 38.6916, longitude: -9.2160, day: 3, hour: 13, imageName: "trip_city"),
                EntrySeed(title: "Cascais beach day", body: "Took the coastal train out of town and spent the whole day on the sand.",
                          mood: .calm, latitude: 38.6979, longitude: -9.4215, day: 5, hour: 12, imageName: "trip_beach"),
                EntrySeed(title: "Rainy last morning", body: "Grey skies and a cancelled boat tour. Coffee and a book instead.",
                          mood: .sad, latitude: 38.7223, longitude: -9.1393, day: 7, hour: 9, imageName: "trip_city")
            ]
        ),
        TripSeed(
            title: "Swiss Alps Hike", year: 2026, month: 8, startDay: 3, endDay: 8,
            coverImageName: "trip_mountain",
            entries: [
                EntrySeed(title: "Zermatt and the Matterhorn", body: "First clear view of the Matterhorn from the village. Hard to look anywhere else.",
                          mood: .excited, latitude: 46.0207, longitude: 7.7491, day: 3, hour: 17, imageName: "trip_mountain"),
                EntrySeed(title: "Gornergrat climb", body: "Six hours up and down. Legs gone, but the glacier views were worth it.",
                          mood: .tired, latitude: 45.9833, longitude: 7.7845, day: 5, hour: 16, imageName: "trip_mountain")
            ]
        ),
        TripSeed(
            title: "Kyoto in Autumn", year: 2026, month: 10, startDay: 20, endDay: 26,
            coverImageName: "trip_forest",
            entries: [
                EntrySeed(title: "Arashiyama bamboo grove", body: "Early walk through the bamboo, almost alone, wind moving the stalks.",
                          mood: .calm, latitude: 35.0170, longitude: 135.6713, day: 21, hour: 7, imageName: "trip_forest"),
                EntrySeed(title: "Fushimi Inari at dawn", body: "Climbed through thousands of torii gates up the mountain as the sun rose.",
                          mood: .excited, latitude: 34.9671, longitude: 135.7727, day: 23, hour: 6, imageName: "trip_forest"),
                EntrySeed(title: "Long train day", body: "Missed a connection and spent most of the day on trains. Ate too many convenience store snacks.",
                          mood: .tired, latitude: 34.9858, longitude: 135.7588, day: 25, hour: 19, imageName: "trip_city")
            ]
        )
    ]

    static func date(year: Int, month: Int, day: Int, hour: Int = 12) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .now
    }

    /// Builds the trips and their entries, ready to insert into a ModelContext.
    static func makeTrips() -> [Trip] {
        trips.map { seed in
            let trip = Trip(
                title: seed.title,
                startDate: date(year: seed.year, month: seed.month, day: seed.startDay),
                endDate: date(year: seed.year, month: seed.month, day: seed.endDay),
                coverImageName: seed.coverImageName
            )
            for item in seed.entries {
                trip.entries.append(
                    JournalEntry(
                        title: item.title,
                        body: item.body,
                        mood: item.mood,
                        latitude: item.latitude,
                        longitude: item.longitude,
                        timestamp: date(year: seed.year, month: seed.month, day: item.day, hour: item.hour),
                        imageName: item.imageName
                    )
                )
            }
            return trip
        }
    }
}
