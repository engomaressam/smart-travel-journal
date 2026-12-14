import SwiftUI
import SwiftData
import CoreLocation

/// The form for a new journal entry, or for editing one when `entry` is given.
/// New entries take the current GPS location; the weather there is fetched from the network.
struct JournalEntryEditor: View {

    @Environment(JournalEntryViewModel.self) private var entryViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(LocationManager.self) private var locationManager

    let trip: Trip

    /// The entry to edit; nil creates a new entry.
    var entry: JournalEntry? = nil

    let imageNames = ["trip_beach", "trip_mountain", "trip_city", "trip_forest", "trip_desert"]
    let imageLabels = ["Beach", "Mountain", "City", "Forest", "Desert"]

    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    @State private var weatherText: String = ""
    @State private var weatherSymbol: String = "cloud.sun"
    @State private var isLoadingWeather: Bool = false
    @State private var weatherError: String? = nil
    @State private var prepared = false

    @ScaledMetric private var thumbnailHeight: CGFloat = 70

    private let locationService = LocationService()

    var body: some View {
        @Bindable var vm = entryViewModel

        NavigationStack {
            Form {
                Section("Entry Details") {
                    TextField("Title", text: $vm.title)
                        .textInputAutocapitalization(.sentences)
                    TextField("What happened?", text: $vm.body, axis: .vertical)
                        .lineLimit(4...8)
                    DatePicker("Date", selection: $vm.timestamp, displayedComponents: [.date, .hourAndMinute])
                }

                Section("Location") {
                    if vm.hasCoordinates {
                        LabeledContent("Latitude", value: String(format: "%.4f", vm.latitude))
                        LabeledContent("Longitude", value: String(format: "%.4f", vm.longitude))
                        if vm.isEditing, let current = locationManager.currentCoordinate {
                            Button("Use Current Location") {
                                vm.latitude = current.latitude
                                vm.longitude = current.longitude
                                Task { await fetchWeather() }
                            }
                            .accessibilityHint("Replaces the entry's location with where you are now.")
                        }
                    } else if locationManager.isDenied {
                        Text("Location access is off. Turn it on in Settings to tag entries with where you were.")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    } else {
                        Text("Detecting location...")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Weather at Location") {
                    if isLoadingWeather {
                        HStack {
                            ProgressView()
                            Text("Fetching weather...")
                                .foregroundStyle(.secondary)
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    } else if let error = weatherError {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(error)
                                .foregroundStyle(.red)
                                .font(.caption)
                            Button("Retry") {
                                Task { await fetchWeather() }
                            }
                            .accessibilityHint("Tries to fetch the weather again.")
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    } else if !weatherText.isEmpty {
                        Label(weatherText, systemImage: weatherSymbol)
                            .font(.subheadline)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    } else {
                        Text("Weather will appear after location is detected.")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.easeInOut(duration: 0.3), value: isLoadingWeather)
                .animation(.easeInOut(duration: 0.3), value: weatherText)

                Section("Mood") {
                    HStack {
                        ForEach(Mood.allCases) { mood in
                            Button {
                                withAnimation(.spring(duration: 0.3)) {
                                    vm.mood = mood
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: mood.mapIcon)
                                        .font(.title2)
                                        .foregroundStyle(mood.mapColor)
                                    Text(mood.label)
                                        .font(.caption2)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    vm.mood == mood ? Color.accentColor.opacity(0.2) : Color.clear
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(mood.label)
                            .accessibilityHint("Sets the mood of this entry.")
                            .accessibilityAddTraits(vm.mood == mood ? .isSelected : [])
                        }
                    }
                }

                Section("Travel Image") {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(Array(imageNames.enumerated()), id: \.offset) { index, name in
                            Button {
                                withAnimation(.spring(duration: 0.3)) {
                                    vm.imageName = name
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    Image(name)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: thumbnailHeight)
                                        .frame(maxWidth: .infinity)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(
                                                    vm.imageName == name ? Color.accentColor : Color.clear,
                                                    lineWidth: 3
                                                )
                                        )
                                    Text(imageLabels[index])
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(imageLabels[index]) image")
                            .accessibilityHint("Selects this travel image.")
                            .accessibilityAddTraits(vm.imageName == name ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(footer: Text(footerText)) {
                    EmptyView()
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle(screenTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                            entryViewModel.saveEntry(to: trip, context: modelContext)
                        }
                        dismiss()
                    }
                    .disabled(!entryViewModel.isFormValid)
                    .accessibilityHint("Saves the journal entry to this trip.")
                }
            }
            .onAppear {
                guard !prepared else { return }
                prepared = true

                if let entry {
                    vm.startEditing(entry)
                } else {
                    vm.startNewEntry()
                    locationManager.requestPermission()
                    if let coordinate = locationManager.currentCoordinate {
                        vm.latitude = coordinate.latitude
                        vm.longitude = coordinate.longitude
                    }
                }

                if vm.hasCoordinates {
                    Task {
                        await fetchWeather()
                    }
                }
            }
            .onChange(of: locationManager.currentCoordinate?.latitude) { _, newValue in
                guard newValue != nil, !vm.isEditing else { return }

                if let coordinate = locationManager.currentCoordinate {
                    vm.latitude = coordinate.latitude
                    vm.longitude = coordinate.longitude
                }

                // GPS keeps updating; fetch the weather once per editor.
                if weatherText.isEmpty && weatherError == nil && !isLoadingWeather {
                    Task {
                        await fetchWeather()
                    }
                }
            }
        }
    }

    private var screenTitle: String {
        entry == nil ? String(localized: "New Entry") : String(localized: "Edit Entry")
    }

    private var footerText: String {
        entry == nil ? String(localized: "Entry will be timestamped automatically") : String(localized: "Changes are saved to this entry.")
    }

    private func fetchWeather() async {
        let vm = entryViewModel
        guard vm.hasCoordinates else { return }
        let coordinate = CLLocationCoordinate2D(latitude: vm.latitude, longitude: vm.longitude)

        isLoadingWeather = true
        weatherError = nil
        do {
            let weather = try await locationService.fetchWeather(for: coordinate)
            weatherText = weather.summaryText
            weatherSymbol = weather.weather.first.map { Self.symbolName(forIcon: $0.icon) } ?? "cloud.sun"
        } catch let error as APIError {
            weatherError = error.errorDescription
        } catch {
            weatherError = APIError.networkUnavailable.errorDescription
        }
        isLoadingWeather = false
    }

    /// Open-Meteo icons are already SF Symbol names; OpenWeatherMap codes like "10d" get a generic symbol.
    private static func symbolName(forIcon icon: String) -> String {
        icon.contains(".") || icon.allSatisfy({ $0.isLetter }) ? icon : "cloud.sun"
    }
}
