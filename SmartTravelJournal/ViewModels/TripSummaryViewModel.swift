import Foundation
import SwiftData
import FoundationModels

/// State of the AI trip summary card: generating, error, result, and the SwiftData cache.
@Observable
final class TripSummaryViewModel {

    var summary: TripSummary? = nil
    var isGenerating: Bool = false
    var errorMessage: String? = nil
    var wasGeneratedByAI: Bool = false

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
            errorMessage = nil
            return
        }

        // No entries yet: nothing to summarize.
        if trip.entries.isEmpty {
            summary = TripSummary(
                summary: "Add journal entries to generate an AI trip summary.",
                highlights: []
            )
            wasGeneratedByAI = false
            errorMessage = nil
            return
        }

        // Apple Intelligence not available on this device: fallback message.
        if case .unavailable = SystemLanguageModel.default.availability {
            summary = TripSummary(
                summary: "AI features require Apple Intelligence.",
                highlights: []
            )
            wasGeneratedByAI = false
            errorMessage = nil
            return
        }

        isGenerating = true
        errorMessage = nil

        do {
            let result = try await service.generateSummary(for: trip)
            summary = result
            wasGeneratedByAI = true
            trip.aiSummary = result.summary
            trip.aiHighlightsCSV = result.highlights.joined(separator: ",")
            try? context.save()
        } catch {
            summary = nil
            errorMessage = "Unable to generate summary. Please try again."
        }

        isGenerating = false
    }

    func retry(for trip: Trip, context: ModelContext) async {
        summary = nil
        trip.aiSummary = nil
        trip.aiHighlightsCSV = nil
        await generate(for: trip, context: context)
    }
}
