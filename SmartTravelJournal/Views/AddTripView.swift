import SwiftUI
import SwiftData

/// The sheet for creating a trip, or editing one when `trip` is given.
struct AddTripView: View {

    @Environment(TripsViewModel.self) private var tripsViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// The trip to edit; nil creates a new trip.
    var trip: Trip? = nil

    @State private var title = ""
    @State private var startDate = Date.now
    @State private var endDate = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
    @State private var coverImageName = "trip_beach"
    @State private var loaded = false

    private var screenTitle: String {
        trip == nil ? String(localized: "New Trip") : String(localized: "Edit Trip")
    }

    private var saveHint: String {
        trip == nil ? String(localized: "Saves the new trip.") : String(localized: "Saves your changes to the trip.")
    }

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Trip Details") {
                    TextField("Title", text: $title)
                        .textInputAutocapitalization(.words)
                    DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                    DatePicker("End Date", selection: $endDate, in: startDate..., displayedComponents: .date)
                }

                Section("Cover Image") {
                    TravelImagePicker(selection: $coverImageName)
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
                        save()
                    }
                    .disabled(!isValid)
                    .accessibilityHint(saveHint)
                }
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                if let trip {
                    title = trip.title
                    startDate = trip.startDate
                    endDate = trip.endDate
                    coverImageName = trip.coverImageName
                }
            }
        }
    }

    private func save() {
        withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
            if let trip {
                tripsViewModel.updateTrip(
                    trip,
                    title: title,
                    startDate: startDate,
                    endDate: endDate,
                    coverImageName: coverImageName
                )
                try? modelContext.save()
            } else {
                tripsViewModel.addTrip(
                    title: title,
                    startDate: startDate,
                    endDate: endDate,
                    coverImageName: coverImageName,
                    context: modelContext
                )
            }
        }
        dismiss()
    }
}
