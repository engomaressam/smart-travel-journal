import Foundation
import FoundationModels

/// The content tags the on-device model generates for one journal entry.
@Generable
struct SmartTags {

    @Guide(description: "A list of up to 4 short content tags describing the journal entry. Examples: beach, food, hiking, culture.")
    var tags: [String]
}
