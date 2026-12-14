import Foundation

extension Mood {

    /// The mood as a number for the Mood Trends chart, from Tired (1) to Excited (5).
    var numericValue: Int {
        switch self {
        case .tired:   return 1
        case .sad:     return 2
        case .calm:    return 3
        case .happy:   return 4
        case .excited: return 5
        }
    }

    init?(numericValue: Int) {
        guard let mood = Mood.allCases.first(where: { $0.numericValue == numericValue }) else { return nil }
        self = mood
    }
}
