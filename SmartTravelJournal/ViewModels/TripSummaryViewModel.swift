import Foundation
import SwiftData
import FoundationModels

/// State of the trip summary card: generating, the result, the SwiftData cache, and the
/// summary built from the entries (TripDigest) when the on-device model cannot run.
@Observable
final class TripSummaryViewModel {

    var summary: TripSummary? = nil
    var isGenerating: Bool = false
    var wasGeneratedByAI: Bool = false

    /// Set when `summary` was built from the entries instead of by the model; says why.
    var fallbackNote: String? = nil

    /// True when the model was available but failed, so trying again may work.
    var canRetry: Bool = false

    private let service = TripSummaryService()

    func generate(for trip: Trip, context: ModelContext) async {

        // Cached on the trip: show it without generating again.
        if let cachedSummary = trip.aiSummary {
            let highlights = trip.aiHighlightsCSV?
                .components(separatedBy: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty } ?? []
            summary = TripSummary(summary: cachedSummary, highlights: highlights)
            wasGeneratedByAI = true
            clearFallback()
            return
        }

        // No entries yet: nothing to summarize.
        if trip.entries.isEmpty {
            summary = TripSummary(
                summary: "Add journal entries to generate an AI trip summary.",
                highlights: []
            )
            wasGeneratedByAI = false
            clearFallback()
            return
        }

        // Apple Intelligence not available on this device: summarize the entries without it.
        if case .unavailable = SystemLanguageModel.default.availability {
            showDigest(
                for: trip,
                note: String(localized: "Apple Intelligence is not available, so this summary is built from your entries."),
                canRetry: false
            )
            return
        }

        isGenerating = true
        clearFallback()

        do {
            let result = try await service.generateSummary(for: trip)
            summary = result
            wasGeneratedByAI = true
            trip.aiSummary = result.summary
            trip.aiHighlightsCSV = result.highlights.joined(separator: ",")
            try? context.save()
        } catch {
            showDigest(
                for: trip,
                note: String(localized: "The on-device model could not finish, so this summary is built from your entries."),
                canRetry: true
            )
        }

        isGenerating = false
    }

    func retry(for trip: Trip, context: ModelContext) async {
        summary = nil
        trip.aiSummary = nil
        trip.aiHighlightsCSV = nil
        await generate(for: trip, context: context)
    }

    private func showDigest(for trip: Trip, note: String, canRetry: Bool) {
        summary = TripDigest.summary(for: trip)
        wasGeneratedByAI = false
        fallbackNote = note
        self.canRetry = canRetry
    }

    private func clearFallback() {
        fallbackNote = nil
        canRetry = false
    }
}
