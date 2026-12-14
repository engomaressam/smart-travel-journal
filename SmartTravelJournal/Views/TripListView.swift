import SwiftUI
import SwiftData

/// The Trips tab: a searchable list of trips, newest first.
struct TripListView: View {

    @Environment(TripsViewModel.self) private var tripsViewModel
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Trip.startDate, order: .reverse)
    private var trips: [Trip]

    @State private var showAddTrip = false
    @Namespace private var tripNamespace

    var body: some View {
        @Bindable var vm = tripsViewModel

        NavigationStack {
            List {
                ForEach(tripsViewModel.filteredTrips(trips)) { trip in
                    NavigationLink(
                        destination: TripDetailView(
                            trip: trip,
                            namespace: tripNamespace
                        )
                    ) {
                        TripRowView(trip: trip, namespace: tripNamespace)
                    }
                    .accessibilityHint("Opens the trip. Swipe left to delete it.")
                }
                .onDelete { offsets in
                    withAnimation {
                        tripsViewModel.deleteTrips(
                            at: offsets,
                            from: tripsViewModel.filteredTrips(trips),
                            context: modelContext
                        )
                    }
                }
            }
            .navigationTitle("My Trips")
            .searchable(text: $vm.searchText, prompt: "Search trips")
            .overlay {
                if trips.isEmpty {
                    ContentUnavailableView {
                        Label("No Trips Yet", systemImage: "suitcase")
                    } description: {
                        Text("Tap + Trip to start a journal, or add four sample trips to explore the app.")
                    } actions: {
                        Button("Add Sample Trips") {
                            withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                                tripsViewModel.addSampleTrips(context: modelContext)
                            }
                        }
                        .buttonStyle(.bordered)
                        .accessibilityHint("Adds four example trips with journal entries.")
                    }
                } else if tripsViewModel.filteredTrips(trips).isEmpty {
                    ContentUnavailableView.search(text: tripsViewModel.searchText)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                            showAddTrip = true
                        }
                    } label: {
                        Text("+ Trip")
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                    }
                    .tint(.accentColor)
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .accessibilityLabel("Add Trip")
                    .accessibilityHint("Opens a form to create a new trip.")
                }
            }
            .sheet(isPresented: $showAddTrip) {
                AddTripView()
            }
        }
    }
}

#Preview {
    TripListView()
        .modelContainer(for: [Trip.self, JournalEntry.self], inMemory: true)
        .environment(TripsViewModel())
        .environment(JournalEntryViewModel())
        .environment(LocationManager())
}
