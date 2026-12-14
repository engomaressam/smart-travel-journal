import Foundation
import Testing
import SwiftData
import CoreLocation
@testable import SmartTravelJournal

/// An in-memory SwiftData store for one test. Keep the container alive while the context is used.
@MainActor
private func makeStore() throws -> (ModelContainer, ModelContext) {
    let container = try ModelContainer(
        for: Trip.self, JournalEntry.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    return (container, container.mainContext)
}

@Suite("Models")
@MainActor
struct ModelTests {

    @Test("Mood keeps its raw value, label, symbol and chart value")
    func mood() {
        #expect(Mood.allCases.count == 5)
        #expect(Mood(rawValue: "excited") == .excited)
        #expect(Mood.happy.label == "Happy")
        #expect(Set(Mood.allCases.map(\.mapIcon)).count == 5)
        #expect(Mood.allCases.map(\.numericValue).sorted() == [1, 2, 3, 4, 5])
        #expect(Mood(numericValue: 5) == .excited)
        #expect(Mood(numericValue: 9) == nil)
    }

    @Test("JournalEntry stores the mood as its raw value")
    func entryMood() {
        let entry = JournalEntry(title: "T", body: "B", mood: .sad, latitude: 1, longitude: 2)
        #expect(entry.moodRawValue == "sad")
        entry.mood = .tired
        #expect(entry.moodRawValue == "tired")
        #expect(entry.hasLocation)
        #expect(!JournalEntry(title: "T", body: "B", mood: .calm, latitude: 0, longitude: 0).hasLocation)
    }

    @Test("A trip's entries are linked both ways and deleted with the trip")
    func relationshipAndCascade() throws {
        let (container, context) = try makeStore()
        _ = container
        let trip = Trip(title: "Test trip", startDate: .now, endDate: .now)
        let entry = JournalEntry(title: "Day 1", body: "Body", mood: .happy, latitude: 30, longitude: 31)
        trip.entries.append(entry)
        context.insert(trip)
        try context.save()

        #expect(entry.trip?.title == "Test trip")
        #expect(try context.fetchCount(FetchDescriptor<JournalEntry>()) == 1)

        context.delete(trip)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<Trip>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<JournalEntry>()) == 0)
    }

    @Test("#Predicate and SortDescriptor filter and order trips")
    func predicateQuery() throws {
        let (container, context) = try makeStore()
        _ = container
        context.insert(Trip(title: "Summer in Lisbon", startDate: .now, endDate: .now))
        context.insert(Trip(title: "Winter in Kyoto", startDate: .now, endDate: .now))
        context.insert(Trip(title: "summer camp", startDate: .now, endDate: .now))
        try context.save()

        let descriptor = FetchDescriptor<Trip>(
            predicate: #Predicate<Trip> { trip in trip.title.localizedStandardContains("summer") },
            sortBy: [SortDescriptor(\Trip.title, order: .forward)]
        )
        let titles = try context.fetch(descriptor).map(\.title)
        #expect(titles.count == 2)
        #expect(Set(titles) == ["Summer in Lisbon", "summer camp"])
    }
}

@Suite("View models")
@MainActor
struct ViewModelTests {

    @Test("TripsViewModel adds, searches, updates and deletes trips")
    func tripsViewModel() throws {
        let (container, context) = try makeStore()
        _ = container
        let viewModel = TripsViewModel()
        viewModel.addTrip(title: "  Lisbon by the Sea ", startDate: .now, endDate: .now, context: context)
        viewModel.addTrip(title: "Kyoto in Autumn", startDate: .now, endDate: .now, coverImageName: "trip_forest", context: context)

        var trips = try context.fetch(FetchDescriptor<Trip>(sortBy: [SortDescriptor(\Trip.title)]))
        #expect(trips.map(\.title) == ["Kyoto in Autumn", "Lisbon by the Sea"])

        viewModel.searchText = "LISB"
        #expect(viewModel.filteredTrips(trips).map(\.title) == ["Lisbon by the Sea"])
        viewModel.searchText = ""
        #expect(viewModel.filteredTrips(trips).count == 2)

        let start = Date(timeIntervalSince1970: 1_800_000_000)
        viewModel.updateTrip(trips[0], title: "Kyoto again", startDate: start, endDate: start.addingTimeInterval(-60))
        #expect(trips[0].title == "Kyoto again")
        #expect(trips[0].endDate == start)

        viewModel.deleteTrips(at: IndexSet(integer: 0), from: trips, context: context)
        trips = try context.fetch(FetchDescriptor<Trip>())
        #expect(trips.map(\.title) == ["Lisbon by the Sea"])
    }

    @Test("Sample trips: four trips with thirteen entries")
    func sampleTrips() throws {
        let (container, context) = try makeStore()
        _ = container
        TripsViewModel().addSampleTrips(context: context)
        #expect(try context.fetchCount(FetchDescriptor<Trip>()) == 4)
        #expect(try context.fetchCount(FetchDescriptor<JournalEntry>()) == 13)
        let entries = try context.fetch(FetchDescriptor<JournalEntry>())
        #expect(entries.allSatisfy { $0.hasLocation && $0.trip != nil })
    }

    @Test("JournalEntryViewModel saves a new entry to the trip and resets the form")
    func saveNewEntry() throws {
        let (container, context) = try makeStore()
        _ = container
        let trip = Trip(title: "Trip", startDate: .now, endDate: .now, aiSummary: "old", aiHighlightsCSV: "a,b")
        context.insert(trip)

        let viewModel = JournalEntryViewModel()
        viewModel.startNewEntry()
        #expect(!viewModel.isFormValid)
        viewModel.title = "   "
        #expect(!viewModel.isFormValid)
        viewModel.title = "Golden Gate"
        viewModel.body = "Windy walk"
        viewModel.mood = .excited
        viewModel.imageName = "trip_city"
        viewModel.latitude = 37.7749
        viewModel.longitude = -122.4194
        #expect(viewModel.isFormValid)

        viewModel.saveEntry(to: trip, context: context)

        #expect(trip.entries.count == 1)
        let entry = try #require(trip.entries.first)
        #expect(entry.title == "Golden Gate")
        #expect(entry.mood == .excited)
        #expect(entry.imageName == "trip_city")
        #expect(entry.latitude == 37.7749)
        #expect(trip.aiSummary == nil)
        #expect(viewModel.title.isEmpty)
        #expect(viewModel.mood == .calm)
    }

    @Test("Editing an entry updates it in place and clears its cached tags")
    func editEntry() throws {
        let (container, context) = try makeStore()
        _ = container
        let trip = Trip(title: "Trip", startDate: .now, endDate: .now)
        let entry = JournalEntry(title: "Old", body: "Old body", mood: .sad, latitude: 1, longitude: 1, smartTagsCSV: "x,y")
        trip.entries.append(entry)
        context.insert(trip)

        let viewModel = JournalEntryViewModel()
        viewModel.startEditing(entry)
        #expect(viewModel.isEditing)
        #expect(viewModel.title == "Old")
        viewModel.title = "New"
        viewModel.mood = .happy
        viewModel.saveEntry(to: trip, context: context)

        #expect(trip.entries.count == 1)
        #expect(entry.title == "New")
        #expect(entry.mood == .happy)
        #expect(entry.smartTagsCSV == nil)
        #expect(!viewModel.isEditing)
    }

    @Test("Entry search matches the title or the body")
    func entrySearch() {
        let viewModel = JournalEntryViewModel()
        let entries = [
            JournalEntry(title: "Fado in Alfama", body: "Music", mood: .happy, latitude: 1, longitude: 1),
            JournalEntry(title: "Beach day", body: "Sand and fado on the radio", mood: .calm, latitude: 1, longitude: 1),
            JournalEntry(title: "Train", body: "Long day", mood: .tired, latitude: 1, longitude: 1)
        ]
        #expect(viewModel.filteredEntries(entries, searchText: "FADO").map(\.title) == ["Fado in Alfama", "Beach day"])
        #expect(viewModel.filteredEntries(entries, searchText: " ").count == 3)
    }

    @Test("Smart tags load from the SwiftData cache")
    func smartTagCache() async throws {
        let (container, context) = try makeStore()
        _ = container
        let entry = JournalEntry(title: "T", body: "B", mood: .happy, latitude: 1, longitude: 1, smartTagsCSV: "beach, food ,, hiking")
        context.insert(entry)
        let viewModel = SmartTagViewModel()
        await viewModel.generate(for: entry, context: context)
        #expect(viewModel.tags == ["beach", "food", "hiking"])
        #expect(!viewModel.isGenerating)
    }

    @Test("Trip summary: cached text is reused; a trip without entries gets a placeholder")
    func tripSummaryCacheAndPlaceholder() async throws {
        let (container, context) = try makeStore()
        _ = container

        let cached = Trip(title: "Cached", startDate: .now, endDate: .now, aiSummary: "A great trip.", aiHighlightsCSV: "food, views")
        cached.entries.append(JournalEntry(title: "E", body: "B", mood: .happy, latitude: 1, longitude: 1))
        context.insert(cached)
        let first = TripSummaryViewModel()
        await first.generate(for: cached, context: context)
        #expect(first.summary?.summary == "A great trip.")
        #expect(first.summary?.highlights == ["food", "views"])

        let empty = Trip(title: "Empty", startDate: .now, endDate: .now)
        context.insert(empty)
        let second = TripSummaryViewModel()
        await second.generate(for: empty, context: context)
        #expect(second.summary?.summary == "Add journal entries to generate an AI trip summary.")
        #expect(!second.wasGeneratedByAI)
    }
}

@Suite("Trip length, moods, sharing and summaries")
@MainActor
struct TripExtrasTests {

    /// The sample trips in an in-memory store: Nile Journey (Feb 10 to 17, 2026, four entries,
    /// two of them Happy) and Lisbon by the Sea (May 2 to 7, four entries, four different moods) first.
    private func sampleTrips() throws -> (ModelContainer, [Trip]) {
        let (container, context) = try makeStore()
        let trips = SampleData.makeTrips()
        for trip in trips {
            context.insert(trip)
        }
        try context.save()
        return (container, trips)
    }

    @Test("Trip length counts the first and the last day")
    func dayCount() throws {
        let start = SampleData.date(year: 2026, month: 2, day: 10, hour: 9)
        #expect(Trip(title: "T", startDate: start, endDate: start).dayCount == 1)
        #expect(Trip(title: "T", startDate: start, endDate: start).dayCountText == "1 day")
        let end = SampleData.date(year: 2026, month: 2, day: 17, hour: 8)
        #expect(Trip(title: "T", startDate: start, endDate: end).dayCount == 8)
        // February 2026 has 28 days: the 10th to March 1st is 20 days.
        #expect(Trip(title: "T", startDate: start, endDate: SampleData.date(year: 2026, month: 3, day: 1)).dayCount == 20)

        let (container, trips) = try sampleTrips()
        _ = container
        #expect(trips[0].dayCountText == "8 days")
        #expect(trips[1].dayCountText == "6 days")
    }

    @Test("Mood counts lead with the most common mood; a tie has no leading mood")
    func moodCounts() throws {
        let (container, trips) = try sampleTrips()
        _ = container
        let nile = trips[0]
        let lisbon = trips[1]
        #expect(nile.moodCounts.first == MoodCount(mood: .happy, count: 2))
        #expect(nile.moodCounts.map(\.count).reduce(0, +) == 4)
        #expect(nile.dominantMood == .happy)
        // Four moods, one entry each, in the order of Mood.allCases.
        #expect(lisbon.moodCounts.map(\.mood) == [.happy, .calm, .excited, .sad])
        #expect(lisbon.dominantMood == nil)
        #expect(Trip(title: "Empty", startDate: .now, endDate: .now).moodCounts.isEmpty)
    }

    @Test("Entry filter combines the search text and the mood")
    func moodFilter() {
        let viewModel = JournalEntryViewModel()
        let entries = [
            JournalEntry(title: "Fado in Alfama", body: "Music", mood: .happy, latitude: 1, longitude: 1),
            JournalEntry(title: "Beach day", body: "Sand and fado on the radio", mood: .calm, latitude: 1, longitude: 1),
            JournalEntry(title: "Train", body: "Long day", mood: .tired, latitude: 1, longitude: 1)
        ]
        #expect(viewModel.filteredEntries(entries, searchText: "", mood: .happy).map(\.title) == ["Fado in Alfama"])
        #expect(viewModel.filteredEntries(entries, searchText: "fado", mood: .calm).map(\.title) == ["Beach day"])
        #expect(viewModel.filteredEntries(entries, searchText: "fado", mood: .tired).isEmpty)
        #expect(viewModel.filteredEntries(entries, searchText: " ", mood: nil).count == 3)
    }

    @Test("The shared text lists the trip, its summary and every entry in date order")
    func journalText() throws {
        let (container, trips) = try sampleTrips()
        _ = container
        let nile = trips[0]
        nile.aiSummary = "A week on the Nile."
        let text = nile.journalText
        let lines = text.components(separatedBy: "\n")
        #expect(lines.first == "Nile Journey: Cairo to Luxor")
        #expect(lines[1].hasSuffix("8 days · 4 entries"))
        #expect(text.contains("A week on the Nile."))
        #expect(text.contains("Location: 29.9792, 31.1342"))
        #expect(text.contains("Excited"))

        // Entries added out of order still come out oldest first.
        let trip = Trip(title: "Two days", startDate: .now, endDate: .now)
        trip.entries.append(JournalEntry(title: "Second", body: "", mood: .calm, latitude: 0, longitude: 0, timestamp: .now))
        trip.entries.append(JournalEntry(title: "First", body: "", mood: .calm, latitude: 0, longitude: 0, timestamp: .now.addingTimeInterval(-86_400)))
        let shared = trip.journalText
        let first = try #require(shared.range(of: "First"))
        let second = try #require(shared.range(of: "Second"))
        #expect(first.lowerBound < second.lowerBound)
        #expect(!shared.contains("Location:"))
    }

    @Test("Without the on-device model, the summary is built from the entries")
    func digest() throws {
        let (container, trips) = try sampleTrips()
        _ = container

        let nile = TripDigest.summary(for: trips[0])
        #expect(nile.summary == "4 entries over 8 days, mostly happy. It runs from The Giza pyramids to Felucca at sunset.")
        #expect(nile.highlights == ["The Giza pyramids", "Egyptian Museum", "Karnak temple"])

        let lisbon = TripDigest.summary(for: trips[1])
        #expect(lisbon.summary.hasPrefix("4 entries over 6 days, with a mix of moods."))
        #expect(lisbon.highlights.first == "Belem tower and pastries")

        let single = Trip(title: "One", startDate: .now, endDate: .now)
        single.entries.append(JournalEntry(title: "Golden Gate at sunset", body: "", mood: .excited, latitude: 1, longitude: 1))
        let one = TripDigest.summary(for: single)
        #expect(one.summary == "1 entry over 1 day, mostly excited. It starts with Golden Gate at sunset.")
        #expect(one.highlights.isEmpty)

        let empty = TripDigest.summary(for: Trip(title: "Empty", startDate: .now, endDate: .now))
        #expect(empty.summary == "Add journal entries to generate an AI trip summary.")
    }
}

@Suite("Weather networking")
@MainActor
struct WeatherTests {

    @Test("WeatherResponse decodes OpenWeatherMap JSON, mapping feels_like")
    func decodesOpenWeatherMap() throws {
        let json = Data("""
        {"name":"San Francisco","main":{"temp":11.5,"feels_like":10.2,"humidity":82},
         "weather":[{"description":"scattered clouds","icon":"03d"}]}
        """.utf8)
        let weather = try JSONDecoder().decode(WeatherResponse.self, from: json)
        #expect(weather.name == "San Francisco")
        #expect(weather.main.feelsLike == 10.2)
        #expect(weather.summaryText == "San Francisco — 11.5°C, scattered clouds")
    }

    @Test("Open-Meteo JSON decodes and converts to WeatherResponse")
    func decodesOpenMeteo() throws {
        let json = Data("""
        {"current":{"time":"2026-12-14T10:00","interval":900,"temperature_2m":14.2,
         "apparent_temperature":12.9,"relative_humidity_2m":71,"weather_code":2,"is_day":1}}
        """.utf8)
        let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: json)
        let weather = decoded.weatherResponse(placeName: "San Francisco")
        #expect(weather.main.temp == 14.2)
        #expect(weather.main.humidity == 71)
        #expect(weather.weather.first?.description == "partly cloudy")
        #expect(weather.weather.first?.icon == "cloud.sun")
    }

    @Test("Every API error has a message")
    func apiErrors() {
        let errors: [APIError] = [.networkUnavailable, .invalidResponse, .decodingFailed, .serverError(503)]
        #expect(errors.allSatisfy { !($0.errorDescription ?? "").isEmpty })
        #expect(APIError.serverError(503).errorDescription?.contains("503") == true)
    }

    @Test("LocationService fetches live weather for San Francisco (needs the network)")
    func liveWeather() async throws {
        let weather = try await LocationService().fetchWeather(
            for: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
        )
        let condition = weather.weather.first?.description ?? ""
        #expect(weather.name.isEmpty == false)
        #expect((-40.0...50.0).contains(weather.main.temp))
        #expect(condition.isEmpty == false)
    }
}
