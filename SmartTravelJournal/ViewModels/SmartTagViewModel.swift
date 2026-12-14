import Foundation
import SwiftData
import FoundationModels

/// State of one entry's smart tags: generating, the tags, and the SwiftData cache.
@Observable
final class SmartTagViewModel {

    var tags: [String] = []
    var isGenerating: Bool = false
    var errorMessage: String? = nil

    /// Shown when Apple Intelligence is unavailable or generation fails.
    static let fallbackTags = ["travel", "journal"]

    private let service = SmartTagService()

    func generate(for entry: JournalEntry, context: ModelContext) async {

        // Cached on the entry: show it without generating again.
        if let cached = entry.smartTagsCSV {
            tags = Self.parse(cached)
            return
        }

        if case .unavailable = SystemLanguageModel.default.availability {
            tags = Self.fallbackTags
            return
        }

        isGenerating = true
        errorMessage = nil

        do {
            let result = try await service.generateTags(for: entry)
            tags = result.tags
            entry.smartTagsCSV = result.tags.joined(separator: ",")
            try? context.save()
        } catch {
            errorMessage = error.localizedDescription
            tags = Self.fallbackTags
        }

        isGenerating = false
    }

    /// "beach, food ,hiking" -> ["beach", "food", "hiking"]
    static func parse(_ csv: String) -> [String] {
        csv.components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}
