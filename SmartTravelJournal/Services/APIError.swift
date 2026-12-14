import Foundation

/// What can go wrong when fetching the weather.
enum APIError: Error, LocalizedError {
    case networkUnavailable
    case invalidResponse
    case decodingFailed
    case serverError(Int)

    var errorDescription: String? {
        switch self {
        case .networkUnavailable:    return "No internet connection. Please check your network."
        case .invalidResponse:       return "The server returned an unexpected response."
        case .decodingFailed:        return "Could not read the server response."
        case .serverError(let code): return "Server error (\(code)). Please try again."
        }
    }
}
