import Foundation

/// The parts of Open-Meteo's forecast response the app reads (https://open-meteo.com, no API key).
struct OpenMeteoResponse: Codable {
    let current: Current

    struct Current: Codable {
        let temperature: Double
        let apparentTemperature: Double
        let relativeHumidity: Int
        let weatherCode: Int
        let isDay: Int

        enum CodingKeys: String, CodingKey {
            case temperature = "temperature_2m"
            case apparentTemperature = "apparent_temperature"
            case relativeHumidity = "relative_humidity_2m"
            case weatherCode = "weather_code"
            case isDay = "is_day"
        }
    }
}

extension OpenMeteoResponse {

    /// Converts to the app's WeatherResponse, using `placeName` as the location name.
    func weatherResponse(placeName: String) -> WeatherResponse {
        WeatherResponse(
            name: placeName,
            main: WeatherResponse.MainWeather(
                temp: current.temperature,
                feelsLike: current.apparentTemperature,
                humidity: current.relativeHumidity
            ),
            weather: [
                WeatherResponse.WeatherCondition(
                    description: Self.describe(code: current.weatherCode),
                    icon: Self.symbol(code: current.weatherCode, isDay: current.isDay == 1)
                )
            ]
        )
    }

    /// WMO weather interpretation codes, as listed in Open-Meteo's documentation.
    static func describe(code: Int) -> String {
        switch code {
        case 0: return "clear sky"
        case 1: return "mainly clear"
        case 2: return "partly cloudy"
        case 3: return "overcast"
        case 45, 48: return "fog"
        case 51, 53, 55: return "drizzle"
        case 56, 57: return "freezing drizzle"
        case 61, 63, 65: return "rain"
        case 66, 67: return "freezing rain"
        case 71, 73, 75: return "snow"
        case 77: return "snow grains"
        case 80, 81, 82: return "rain showers"
        case 85, 86: return "snow showers"
        case 95: return "thunderstorm"
        case 96, 99: return "thunderstorm with hail"
        default: return "unknown conditions"
        }
    }

    /// An SF Symbol name for the condition.
    static func symbol(code: Int, isDay: Bool) -> String {
        switch code {
        case 0, 1: return isDay ? "sun.max" : "moon.stars"
        case 2: return isDay ? "cloud.sun" : "cloud.moon"
        case 3: return "cloud"
        case 45, 48: return "cloud.fog"
        case 51...67, 80...82: return "cloud.rain"
        case 71...77, 85, 86: return "cloud.snow"
        case 95...99: return "cloud.bolt.rain"
        default: return "questionmark.circle"
        }
    }
}
