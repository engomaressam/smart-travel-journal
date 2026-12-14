import SwiftUI
import MapKit
import SwiftData

/// The Map tab: every journal entry as a mood-colored marker, with style picker and My Location.
struct MapTabView: View {

    /// Entries with a location, newest first. Entries saved before a location was detected
    /// would sit at 0, 0 in the ocean, so the #Predicate leaves them off the map.
    @Query(
        filter: #Predicate<JournalEntry> { entry in
            entry.latitude != 0 || entry.longitude != 0
        },
        sort: [SortDescriptor(\JournalEntry.timestamp, order: .reverse)]
    )
    private var mappedEntries: [JournalEntry]

    @Environment(LocationManager.self)
    private var locationManager

    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedMapStyle: MapStyleOption = .standard
    @State private var hasFramedEntries = false

    /// A camera that shows every entry. `.automatic` does not fit entries spread around the
    /// world (San Francisco to Kyoto), so the region is computed from the entries.
    private var allEntriesPosition: MapCameraPosition {
        guard !mappedEntries.isEmpty else { return .automatic }
        var rect = MKMapRect.null
        for entry in mappedEntries {
            let point = MKMapPoint(entry.coordinate)
            rect = rect.union(MKMapRect(x: point.x, y: point.y, width: 0, height: 0))
        }
        let padX = max(rect.size.width * 0.15, 40_000)
        let padY = max(rect.size.height * 0.3, 40_000)
        return .rect(rect.insetBy(dx: -padX, dy: -padY))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                Picker("Map Style", selection: $selectedMapStyle) {
                    ForEach(MapStyleOption.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                .accessibilityHint("Switches between standard, satellite and hybrid maps.")

                ZStack(alignment: .bottom) {
                    Map(position: $cameraPosition) {
                        UserAnnotation()

                        ForEach(mappedEntries) { entry in
                            if entry.id == mappedEntries.first?.id {
                                // The newest entry gets the custom annotation card.
                                Annotation(entry.title, coordinate: entry.coordinate) {
                                    EntryAnnotationView(entry: entry)
                                }
                            } else {
                                Marker(
                                    entry.title,
                                    systemImage: entry.mood.mapIcon,
                                    coordinate: entry.coordinate
                                )
                                .tint(entry.mood.mapColor)
                            }
                        }
                    }
                    .mapStyle(selectedMapStyle.style)
                    .mapControls {
                        MapCompass()
                        MapScaleView()
                    }
                    .overlay(alignment: .bottomTrailing) {
                        Button {
                            locationManager.requestPermission()
                            locationManager.startUpdating()
                            withAnimation {
                                cameraPosition = .userLocation(fallback: .automatic)
                            }
                        } label: {
                            Image(systemName: "location.circle.fill")
                                .font(.system(size: 36))
                                .foregroundStyle(.blue)
                                .padding(8)
                                .background(.thinMaterial)
                                .clipShape(Circle())
                        }
                        .padding()
                        .padding(.bottom, 72)
                        .accessibilityLabel("My Location")
                        .accessibilityHint("Centers the map on where you are.")
                    }

                    MapSummaryCard(entryCount: mappedEntries.count)
                }
            }
            .navigationTitle("Map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation {
                            cameraPosition = allEntriesPosition
                        }
                    } label: {
                        Image(systemName: "globe")
                    }
                    .accessibilityLabel("Show All Entries")
                    .accessibilityHint("Zooms the map out to show every journal entry.")
                }
            }
            .onAppear {
                if !hasFramedEntries {
                    hasFramedEntries = true
                    cameraPosition = allEntriesPosition
                }
            }
            .onChange(of: mappedEntries.count) { _, _ in
                withAnimation {
                    cameraPosition = allEntriesPosition
                }
            }
        }
    }
}
