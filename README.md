# Smart Travel Journal

[![iOS build and tests](https://github.com/engomaressam/smart-travel-journal/actions/workflows/ios.yml/badge.svg)](https://github.com/engomaressam/smart-travel-journal/actions/workflows/ios.yml)

A SwiftUI app for iOS 26 for keeping a journal of your trips. Each entry records a mood, a photo, the GPS location and the weather there. The trips appear on a map and in charts, and the on-device model writes trip summaries and tags. It uses SwiftData, MVVM with `@Observable` view models, CoreLocation and MapKit, `URLSession` with async/await, Swift Charts and Apple's Foundation Models.

## Features

- **Trips:** a searchable list, newest first, with each trip's dates, length and number of entries. Swipe to delete a trip. An empty journal offers four sample trips.
- **Trip screen:**
  - the cover image, the dates, the length and the trip summary;
  - the journal entries, which you can search, filter by mood and swipe to delete (the mood menu lists the trip's moods with their counts);
  - **Share Trip**, which sends the whole trip as text: the dates, the AI summary when there is one, and each entry with its mood and place;
  - **Edit**, which changes the title, the dates or the cover.
- **Entries:** a title, text, a mood (Happy, Calm, Excited, Sad or Tired) and a travel image. The GPS location and the weather fill in when the editor opens. The entry screen shows the photo, the tags and a small map.
- **Map:** every entry as a marker in its mood's color and symbol. It has Standard, Satellite and Hybrid styles, a My Location button and a button that frames all entries.
- **Charts:**
  - entries per trip (tap a bar to highlight it);
  - the running total of entries over time;
  - mood trends;
  - cards for the total entries, the trips and the top mood.
- **AI:** trip summaries and smart tags are generated on the device by Foundation Models (`@Generable`). They are saved with SwiftData, so they are not generated again. Where the model cannot run, as on the Simulator:
  - the summary card shows a summary built from the entries, and says so;
  - the tags fall back to general ones.
- **Weather:** the app uses [Open-Meteo](https://open-meteo.com) when no API key is set, and MapKit names the place when it can. To use OpenWeatherMap instead, paste a key into `LocationService.apiKey`.
- **Accessibility and localization:** VoiceOver labels and hints, and sizes that follow Dynamic Type (`@ScaledMetric`). Every string is in a String Catalog.

## Screenshots

iPhone 16 simulator, iOS 26.5. The UI tests took these on GitHub Actions.

| Trips | Trip | Filter by mood | New entry |
|---|---|---|---|
| ![The trip list with the sample trips](docs/screenshots/trips.png) | ![A trip with its length and the summary built from its entries](docs/screenshots/trip.png) | ![The trip's entries filtered to Happy](docs/screenshots/mood-filter.png) | ![The entry editor with location, weather, mood and image](docs/screenshots/entry-editor.png) |

| Entry | Map | Charts | Mood trends |
|---|---|---|---|
| ![An entry with its photo, mood, tags and map](docs/screenshots/entry.png) | ![Entries on the map](docs/screenshots/map.png) | ![Summary cards and entries per trip](docs/screenshots/charts.png) | ![Entries over time and mood trends](docs/screenshots/charts-trends.png) |

## Beyond the course project

The capstone asked for:

- trips and journal entries in SwiftData, with MVVM;
- the map with the user's location, and live weather;
- the charts and accessibility;
- the AI summaries and tags, and localization.

On top of that I added:

- the trip's length, on the list and on the trip screen;
- the Filter by Mood menu, which works together with the entry search;
- Share Trip, which sends the trip as plain text;
- the summary built from the entries when the on-device model cannot run. It is labelled as such, with a Retry button when the model failed;
- a step line for the running total of entries, and room for the last date label on the time charts;
- unit tests for all of these, and a second UI test for the mood filter and the share sheet.

## Structure

| Folder | What is in it |
|---|---|
| `SmartTravelJournal/Models` | SwiftData `Trip` and `JournalEntry` (one-to-many, cascade delete), `Mood`, the weather response models, the `@Generable` `TripSummary` and `SmartTags`, the trip's length, moods and shared text (`Trip+Journal.swift`), `TripDigest` (the summary built from the entries), sample data |
| `SmartTravelJournal/ViewModels` | `@Observable` view models for trips, the entry editor and entry filter, the trip summary and the smart tags |
| `SmartTravelJournal/Services` | `LocationManager` (CoreLocation), `LocationService` (weather over `URLSession` async/await), the Foundation Models services, typed errors |
| `SmartTravelJournal/Views` | the screens and reusable components: trip and entry rows, the editor, the map annotation, stat cards, tag chips |
| `SmartTravelJournal/Resources` | `Localizable.xcstrings`, the String Catalog |
| `SmartTravelJournalTests` | Swift Testing unit tests |
| `SmartTravelJournalUITests` | two XCUITests that save screenshots |

## Tests

On the last CI run, 20 unit tests in 4 suites and 2 UI tests all passed.

- **Models (4 tests):**
  - moods: raw values, labels, symbols and chart values;
  - how an entry stores its mood;
  - the trip and entry relationship, with cascade delete;
  - a `#Predicate` query with sorting.
- **View models (7 tests):**
  - adding, searching, updating and deleting trips;
  - the four sample trips;
  - saving a new entry;
  - editing an entry, which clears its saved tags;
  - entry search;
  - smart tags loaded from SwiftData;
  - the saved trip summary and the placeholder.
- **Trip length, moods, sharing and summaries (5 tests):**
  - the trip's length;
  - mood counts and the leading mood;
  - the mood filter combined with search;
  - the shared text;
  - the summary built from the entries.
- **Weather networking (4 tests):**
  - OpenWeatherMap and Open-Meteo decoding;
  - the error messages;
  - one live Open-Meteo request (this one needs the network).
- **UI tests:**
  - a walkthrough: the sample trips; a new trip and entry, with location and weather; editing, searching and swipe to delete; the three map styles and My Location; the charts; entry search; a cover change; a relaunch that keeps everything;
  - a test of the summary card, the mood filter and the share sheet.

## Building

You need Xcode 26 and the iOS 26 SDK. Open `SmartTravelJournal.xcodeproj` and run the app on an iPhone simulator. For the location and the weather, set the simulator's location (Features > Location).

The project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen). After you change `project.yml` or add a file, run `xcodegen generate`.

The GitHub Actions workflow runs on a `macos-26` runner. It:

1. generates the project;
2. boots an iPhone 16 simulator located in San Francisco;
3. runs the unit and UI tests;
4. exports the localizations;
5. uploads the screenshots, the logs and the generated project.

## Known limits

- On iOS 26 a zoomed-out map is a globe, so entries spread around the world cannot all be framed at once. The map opens on the sample trips, from Lisbon to Cairo. The globe button frames all the entries as well as it can.
- The AI summaries and tags need a device with Apple Intelligence. Elsewhere, the app uses the fallbacks described above.

## Credits

It was built as the capstone project of IBM's *Developing iOS Apps with Swift* on Coursera. The travel photos are from [Unsplash](https://unsplash.com), under the [Unsplash License](https://unsplash.com/license).

## License

MIT. See `LICENSE`.
