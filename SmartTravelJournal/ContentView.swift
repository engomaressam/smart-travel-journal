import SwiftUI
import SwiftData

/// The root TabView: Trips, Map and Charts. Each tab has its own NavigationStack.
struct ContentView: View {

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TabView {
            TripListView()
                .tabItem {
                    Label("Trips", systemImage: "suitcase.fill")
                }

            MapTabView()
                .tabItem {
                    Label("Map", systemImage: "map.fill")
                }

            ChartsTabView()
                .tabItem {
                    Label("Charts", systemImage: "chart.bar.fill")
                }
        }
        .task {
            // UI tests launch with -resetStore to start from an empty journal.
            if ProcessInfo.processInfo.arguments.contains("-resetStore") {
                try? modelContext.delete(model: JournalEntry.self)
                try? modelContext.delete(model: Trip.self)
                try? modelContext.save()
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Trip.self, JournalEntry.self], inMemory: true)
        .environment(TripsViewModel())
        .environment(JournalEntryViewModel())
        .environment(LocationManager())
}
