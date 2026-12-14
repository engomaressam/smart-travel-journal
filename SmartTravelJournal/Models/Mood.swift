import Foundation

/// How the traveler felt. SwiftData stores it on JournalEntry as its String raw value.
/// The app shows each mood with an SF Symbol (see `mapIcon` in MapExtensions.swift).
enum Mood: String, CaseIterable, Codable, Identifiable {
    case happy
    case calm
    case excited
    case sad
    case tired

    var id: String { rawValue }

    var label: String {
        switch self {
        case .happy:    return "Happy"
        case .calm:     return "Calm"
        case .excited:  return "Excited"
        case .sad:      return "Sad"
        case .tired:    return "Tired"
        }
    }
}
