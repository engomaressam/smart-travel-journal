import SwiftUI
import SwiftData

/// A trip: cover, dates and length, the summary, and its journal entries, which can be searched,
/// filtered by mood, and shared as text.
struct TripDetailView: View {

    @Environment(JournalEntryViewModel.self) private var entryViewModel
    @Environment(\.modelContext) private var modelContext

    let trip: Trip
    let namespace: Namespace.ID

    @State private var showAddEntry = false
    @State private var showEditTrip = false
    @State private var appeared = false
    @State private var entrySearchText = ""
    @State private var moodFilter: Mood? = nil
    @State private var summaryViewModel = TripSummaryViewModel()

    @ScaledMetric private var coverHeight: CGFloat = 200

    private var sortedEntries: [JournalEntry] {
        trip.entriesByDate
    }

    private var visibleEntries: [JournalEntry] {
        entryViewModel.filteredEntries(sortedEntries, searchText: entrySearchText, mood: moodFilter)
    }

    /// What the entries section says when the search or the mood filter leaves nothing.
    private var noMatchText: Text {
        let query = entrySearchText.trimmingCharacters(in: .whitespaces)
        switch (moodFilter, query.isEmpty) {
        case (let mood?, true):
            return Text("No \(mood.label) entries in this trip.")
        case (let mood?, false):
            return Text("No \(mood.label) entries match \"\(query)\".")
        case (nil, _):
            return Text("No entries match \"\(entrySearchText)\".")
        }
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
                LabeledContent("Length", value: trip.dayCountText)
                LabeledContent("Entries", value: "\(trip.entries.count)")
                    .contentTransition(.numericText())
            }

            Section {
                AISummaryCard(viewModel: summaryViewModel, trip: trip)
                    .listRowInsets(EdgeInsets())
            }

            Section {
                if sortedEntries.isEmpty {
                    Text("No entries yet. Tap + Add Entry to create one.")
                        .foregroundStyle(.secondary)
                } else if visibleEntries.isEmpty {
                    noMatchText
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
            } header: {
                if let moodFilter {
                    Text("JOURNAL ENTRIES · \(moodFilter.label.uppercased())")
                } else {
                    Text("JOURNAL ENTRIES")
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
        .navigationSubtitle("\(trip.dateRangeText) · \(trip.entryCountText)")
        .searchable(
            text: $entrySearchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search entries"
        )
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                moodFilterMenu

                ShareLink(item: trip.journalText, subject: Text(trip.title)) {
                    Label("Share Trip", systemImage: "square.and.arrow.up")
                }
                .accessibilityHint("Shares the trip and its entries as text.")
            }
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
        .onChange(of: trip.entries.count) {
            // The chosen mood may have no entries left after a delete.
            if let moodFilter, !trip.entries.contains(where: { $0.mood == moodFilter }) {
                self.moodFilter = nil
            }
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

    // MARK: - Mood filter

    /// Shows only the entries with one mood. Lists the moods the trip has, with their counts.
    private var moodFilterMenu: some View {
        Menu {
            Picker("Mood", selection: $moodFilter.animation()) {
                Text("All Moods").tag(Mood?.none)
                ForEach(trip.moodCounts) { item in
                    Label("\(item.mood.label) (\(item.count))", systemImage: item.mood.mapIcon)
                        .tag(Mood?.some(item.mood))
                }
            }
        } label: {
            Label(
                "Filter by Mood",
                systemImage: moodFilter == nil
                    ? "line.3.horizontal.decrease.circle"
                    : "line.3.horizontal.decrease.circle.fill"
            )
        }
        .disabled(trip.entries.isEmpty)
        .accessibilityValue(moodFilter?.label ?? String(localized: "All Moods"))
        .accessibilityHint("Shows only the entries with one mood.")
    }
}
