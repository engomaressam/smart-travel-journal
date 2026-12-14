import SwiftUI
import SwiftData
import MapKit

/// One journal entry in full: photo, mood, text, tags and where it was written.
struct EntryDetailView: View {

    let entry: JournalEntry
    let trip: Trip

    @Environment(\.modelContext) private var modelContext
    @State private var tagViewModel = SmartTagViewModel()
    @State private var showEditor = false

    @ScaledMetric private var photoHeight: CGFloat = 220
    @ScaledMetric private var mapHeight: CGFloat = 180

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(entry.imageName)
                    .resizable()
                    .scaledToFill()
                    .frame(height: photoHeight)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel("\(TravelImages.label(for: entry.imageName)) photo")

                HStack(spacing: 8) {
                    Image(systemName: entry.mood.mapIcon)
                        .foregroundStyle(entry.mood.mapColor)
                    Text(entry.mood.label)
                        .fontWeight(.semibold)
                    Spacer()
                    Text(entry.timestamp, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                .accessibilityElement(children: .combine)

                Text(entry.title)
                    .font(.title2.bold())

                Text(entry.body)
                    .font(.body)

                if !tagViewModel.tags.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(tagViewModel.tags, id: \.self) { tag in
                            TagChipView(tag: tag)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Tags: \(tagViewModel.tags.joined(separator: ", "))")
                }

                if entry.hasLocation {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Where")
                            .font(.headline)
                        Map(initialPosition: .region(MKCoordinateRegion(
                            center: entry.coordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                        ))) {
                            Marker(entry.title, systemImage: entry.mood.mapIcon, coordinate: entry.coordinate)
                                .tint(entry.mood.mapColor)
                        }
                        .frame(height: mapHeight)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .allowsHitTesting(false)
                        .accessibilityLabel("Map of where this entry was written")

                        Text(String(format: "%.4f, %.4f", entry.latitude, entry.longitude))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding()
        }
        .navigationTitle(trip.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    showEditor = true
                }
                .accessibilityLabel("Edit Entry")
                .accessibilityHint("Change the text, mood, date or photo of this entry.")
            }
        }
        .sheet(isPresented: $showEditor) {
            JournalEntryEditor(trip: trip, entry: entry)
        }
        .task(id: entry.smartTagsCSV ?? "") {
            await tagViewModel.generate(for: entry, context: modelContext)
        }
    }
}
