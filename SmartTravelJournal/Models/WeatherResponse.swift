import Foundation

/// The current weather at a place, in the shape of OpenWeatherMap's "current weather" response.
/// LocationService also fills it from Open-Meteo when no OpenWeatherMap key is set.
struct WeatherResponse: Codable {
    let name: String
    let main: MainWeather
    let weather: [WeatherCondition]

    struct MainWeather: Codable {
        let temp: Double
        let feelsLike: Double
        let humidity: Int

        enum CodingKeys: String, CodingKey {
            case temp
            case feelsLike = "feels_like"
            case humidity
        }
    }

    struct WeatherCondition: Codable {
        let description: String
        let icon: String
    }
}

extension WeatherResponse {

    /// "San Francisco — 14.2°C, partly cloudy"
    var summaryText: String {
        let condition = weather.first?.description ?? ""
        return "\(name) — \(String(format: "%.1f", main.temp))°C, \(condition)"
    }
}
