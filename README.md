# Smart Travel Journal

A SwiftUI app for iOS 26 for keeping a journal of your trips. It has three tabs:

- **Trips:**
  - a searchable list of trips;
  - each trip has a cover image, its journal entries and an AI trip summary;
  - each entry has a title, text, mood, travel image, GPS location and the weather there;
  - entries show AI smart tags, and can be searched, viewed, edited and deleted.
- **Map:** every entry as a mood-colored marker, with Standard, Satellite and Hybrid styles and a My Location button.
- **Charts:**
  - entries per trip;
  - entries over time;
  - mood trends;
  - summary cards.

It was built as the capstone project of IBM's *Developing iOS Apps with Swift* course on Coursera.

## How it is built

| Folder | What is in it |
|---|---|
| `SmartTravelJournal/Models` | SwiftData `Trip` and `JournalEntry` (one-to-many, cascade delete), `Mood`, the weather response models, the `@Generable` `TripSummary` and `SmartTags`, sample data |
| `SmartTravelJournal/ViewModels` | `@Observable` view models for trips, the entry editor, the AI summary and the smart tags |
| `SmartTravelJournal/Services` | `LocationManager` (CoreLocation), `LocationService` (weather over `URLSession` async/await), the Foundation Models services, typed errors |
| `SmartTravelJournal/Views` | the screens and reusable components (trip and entry rows, editor, map annotation, stat cards, tag chips) |
| `SmartTravelJournal/Resources` | `Localizable.xcstrings`, the String Catalog |

**Weather:** without an API key, the app uses [Open-Meteo](https://open-meteo.com), and MapKit names the place. Paste an OpenWeatherMap key into `LocationService.apiKey` to use OpenWeatherMap instead.

**AI:** the summaries and tags use Apple's on-device Foundation Models. When Apple Intelligence is unavailable, as on the Simulator, the app shows fallback content.

## Building

The project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen), and the generated `SmartTravelJournal.xcodeproj` is committed. You need Xcode 26 and the iOS 26 SDK.

The GitHub Actions workflow runs on a `macos-26` runner. It:

1. builds the app;
2. runs the unit tests and a UI walkthrough on an iPhone 16 simulator set to San Francisco;
3. exports the localizations;
4. packs the project into a ZIP and builds that ZIP again from a clean unzip.

## Credits

The travel photos are from [Unsplash](https://unsplash.com), under the [Unsplash License](https://unsplash.com/license).

## License

MIT
