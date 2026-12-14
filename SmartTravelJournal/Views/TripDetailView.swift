import SwiftUI
import SwiftData

/// A trip: cover, dates, the AI summary, and its searchable journal entries.
struct TripDetailView: View {

    @Environment(JournalEntryViewModel.self) private var entryViewModel
    @Environment(\.modelContext) private var modelContext

    let trip: Trip
    let namespace: Namespace.ID

    @State private var showAddEntry = false
    @State private var showEditTrip = false
    @State private var appeared = false
    @State private var entrySearchText = ""
    @State private var summaryViewModel = TripSummaryViewModel()

    @ScaledMetric private var coverHeight: CGFloat = 200

    private var sortedEntries: [JournalEntry] {
        trip.entries.sorted { $0.timestamp < $1.timestamp }
    }

    private var visibleEntries: [JournalEntry] {
        entryViewModel.filteredEntries(sortedEntries, searchText: entrySearchText)
    }

    var body: some View {
        List {
            Section {
                Image(trip.coverImageName)
                    .resizable()
                    .scaledToFill()
                    .frame(height: coverHeight)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .matchedGeometryEffect(id: trip.id, in: namespace)
                    .accessibilityLabel("\(TravelImages.label(for: trip.coverImageName)) cover image")
                    .listRowInsets(EdgeInsets())
            }

            Section("Trip Info") {
                LabeledContent("Dates", value: trip.dateRangeText)
                LabeledContent("Entries", value: "\(trip.entries.count)")
                    .contentTransition(.numericText())
            }

            Section {
                AISummaryCard(viewModel: summaryViewModel, trip: trip)
                    .listRowInsets(EdgeInsets())
            }

            Section("JOURNAL ENTRIES") {
                if sortedEntries.isEmpty {
                    Text("No entries yet. Tap + Add Entry to create one.")
                        .foregroundStyle(.secondary)
                } else if visibleEntries.isEmpty {
                    Text("No entries match \"\(entrySearchText)\".")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(visibleEntries.enumerated()), id: \.element.id) { index, entry in
                        NavigationLink {
                            EntryDetailView(entry: entry, trip: trip)
                        } label: {
                            EntryRowView(entry: entry)
                        }
                        .accessibilityHint("Opens the entry. Swipe left to delete it.")
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)
                        .animation(
                            .spring(duration: 1.2, bounce: 0.25).delay(Double(index) * 0.18),
                            value: appeared
                        )
                    }
                    .onDelete { offsets in
                        let entriesToDelete = offsets.map { visibleEntries[$0] }
                        withAnimation {
                            for entry in entriesToDelete {
                                entryViewModel.deleteEntry(entry, context: modelContext)
                            }
                        }
                    }
                }
            }

            Section {
                Button {
                    withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                        showAddEntry = true
                    }
                } label: {
                    Text("+ Add Entry")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue.opacity(0.7))
                .accessibilityLabel("Add Entry")
                .accessibilityHint("Opens the journal entry editor for this trip.")
            }
        }
        .navigationTitle(trip.title)
        .navigationSubtitle("\(trip.dateRangeText) · \(trip.entries.count) entries")
        .searchable(
            text: $entrySearchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search entries"
        )
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    showEditTrip = true
                }
                .accessibilityLabel("Edit Trip")
                .accessibilityHint("Change the trip title, dates or cover image.")
            }
        }
        .sheet(isPresented: $showAddEntry) {
            JournalEntryEditor(trip: trip)
        }
        .sheet(isPresented: $showEditTrip) {
            AddTripView(trip: trip)
        }
        .task(id: trip.entries.count) {
            await summaryViewModel.generate(for: trip, context: modelContext)
        }
        .onAppear {
            appeared = false
            Task {
                try? await Task.sleep(for: .milliseconds(100))
                withAnimation {
                    appeared = true
                }
            }
        }
    }
}
