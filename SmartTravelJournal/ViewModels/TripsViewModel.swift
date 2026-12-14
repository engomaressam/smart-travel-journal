import Foundation
import SwiftData

/// Trip state and business logic: search, selection, create, update, delete.
@Observable
final class TripsViewModel {

    var searchText: String = ""
    var selectedTrip: Trip? = nil

    // Search

    func filteredTrips(_ trips: [Trip]) -> [Trip] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if query.isEmpty { return trips }
        return trips.filter {
            $0.title.localizedStandardContains(query)
        }
    }

    // CRUD

    func addTrip(
        title: String,
        startDate: Date,
        endDate: Date,
        coverImageName: String = "trip_beach",
        context: ModelContext
    ) {
        let trip = Trip(
            title: title.trimmingCharacters(in: .whitespaces),
            startDate: startDate,
            endDate: max(startDate, endDate),
            coverImageName: coverImageName
        )
        context.insert(trip)
        try? context.save()
    }

    func updateTrip(
        _ trip: Trip,
        title: String,
        startDate: Date,
        endDate: Date,
        coverImageName: String? = nil
    ) {
        trip.title = title.trimmingCharacters(in: .whitespaces)
        trip.startDate = startDate
        trip.endDate = max(startDate, endDate)
        if let coverImageName {
            trip.coverImageName = coverImageName
        }
    }

    func deleteTrip(_ trip: Trip, context: ModelContext) {
        if selectedTrip?.id == trip.id {
            selectedTrip = nil
        }
        context.delete(trip)
        try? context.save()
    }

    func deleteTrips(at offsets: IndexSet, from trips: [Trip], context: ModelContext) {
        for index in offsets {
            context.delete(trips[index])
        }
        try? context.save()
    }

    /// Adds the four sample trips (SampleData) with their entries.
    func addSampleTrips(context: ModelContext) {
        for trip in SampleData.makeTrips() {
            context.insert(trip)
        }
        try? context.save()
    }
}
