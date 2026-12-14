import Foundation
import CoreLocation
import MapKit
import OSLog

/// Fetches the current weather for a coordinate with URLSession and async/await.
///
/// With an OpenWeatherMap key in `apiKey` it calls OpenWeatherMap, as in the course lab.
/// Without one it calls Open-Meteo, which needs no key, and names the place with
/// MapKit reverse geocoding. Both return the same WeatherResponse.
final class LocationService {

    /// Paste an OpenWeatherMap API key here to use OpenWeatherMap. Left empty, the app uses Open-Meteo.
    private let apiKey = ""

    private let logger = Logger(subsystem: "SmartTravelJournal", category: "Weather")

    func fetchWeather(for coordinate: CLLocationCoordinate2D) async throws -> WeatherResponse {
        logger.debug("Fetching weather for: \(coordinate.latitude), \(coordinate.longitude)")
        if apiKey.isEmpty {
            return try await fetchOpenMeteoWeather(for: coordinate)
        }
        return try await fetchOpenWeatherMapWeather(for: coordinate)
    }

    // MARK: - OpenWeatherMap

    private func fetchOpenWeatherMapWeather(for coordinate: CLLocationCoordinate2D) async throws -> WeatherResponse {
        let urlString = "https://api.openweathermap.org/data/2.5/weather?lat=\(coordinate.latitude)&lon=\(coordinate.longitude)&appid=\(apiKey)&units=metric"

        guard let url = URL(string: urlString) else {
            throw APIError.invalidResponse
        }

        let data = try await download(url)

        do {
            return try JSONDecoder().decode(WeatherResponse.self, from: data)
        } catch {
            throw APIError.decodingFailed
        }
    }

    // MARK: - Open-Meteo (no key)

    private func fetchOpenMeteoWeather(for coordinate: CLLocationCoordinate2D) async throws -> WeatherResponse {
        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=\(coordinate.latitude)&longitude=\(coordinate.longitude)&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day&timezone=auto"

        guard let url = URL(string: urlString) else {
            throw APIError.invalidResponse
        }

        let data = try await download(url)

        let decoded: OpenMeteoResponse
        do {
            decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        } catch {
            throw APIError.decodingFailed
        }

        let placeName = await placeName(for: coordinate)
        return decoded.weatherResponse(placeName: placeName)
    }

    /// The city at a coordinate, or the coordinate itself when MapKit cannot name it.
    private func placeName(for coordinate: CLLocationCoordinate2D) async -> String {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        if let request = MKReverseGeocodingRequest(location: location),
           let item = try? await request.mapItems.first {
            if let city = item.addressRepresentations?.cityName, !city.isEmpty {
                return city
            }
            if let name = item.name, !name.isEmpty {
                return name
            }
        }
        return String(format: "%.2f, %.2f", coordinate.latitude, coordinate.longitude)
    }

    // MARK: - Shared

    private func download(_ url: URL) async throws -> Data {
        let result: (Data, URLResponse)
        do {
            result = try await URLSession.shared.data(from: url)
        } catch {
            throw APIError.networkUnavailable
        }
        let (data, response) = result

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw APIError.serverError(httpResponse.statusCode)
        }

        return data
    }
}
