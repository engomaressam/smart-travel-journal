import SwiftUI
import SwiftData
import Charts

/// The Charts tab: entries per trip, entries over time, mood trends and summary cards.
struct ChartsTabView: View {

    @Query(sort: \Trip.startDate) private var trips: [Trip]
    @Query private var entries: [JournalEntry]

    /// The trip under the user's finger in the Entries per Trip chart.
    @State private var selectedTripTitle: String?

    @ScaledMetric private var chartHeight: CGFloat = 200

    private var sortedEntries: [JournalEntry] {
        entries.sorted { $0.timestamp < $1.timestamp }
    }

    private var topMood: Mood? {
        let moodCounts = Dictionary(grouping: entries, by: { $0.mood })
            .mapValues { $0.count }
        return moodCounts.max(by: { $0.value < $1.value })?.key
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if trips.isEmpty && entries.isEmpty {
                        ContentUnavailableView(
                            "No Data Yet",
                            systemImage: "chart.bar",
                            description: Text("Add trips and journal entries to see your statistics here.")
                        )
                        .padding(.top, 60)
                    } else {
                        HStack(spacing: 12) {
                            StatCard(title: "Total Entries", color: .blue) {
                                Text("\(entries.count)")
                                    .contentTransition(.numericText())
                            }
                            StatCard(title: "Total Trips", color: .green) {
                                Text("\(trips.count)")
                                    .contentTransition(.numericText())
                            }
                            StatCard(title: "Top Mood", color: .purple) {
                                if let topMood {
                                    HStack(spacing: 4) {
                                        Image(systemName: topMood.mapIcon)
                                            .font(.title3)
                                        Text(topMood.label)
                                            .font(.title3)
                                            .minimumScaleFactor(0.5)
                                    }
                                    .accessibilityElement(children: .combine)
                                } else {
                                    Text("None")
                                }
                            }
                        }

                        if !trips.isEmpty {
                            entriesPerTripChart
                        }

                        if !entries.isEmpty {
                            entriesOverTimeChart
                            moodTrendsChart
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Charts")
        }
    }

    // MARK: - Entries per trip (BarMark)

    private var entriesPerTripChart: some View {
        ChartCard(title: "Entries per Trip", subtitle: selectedTripCaption) {
            Chart(trips) { trip in
                BarMark(
                    x: .value("Entries", trip.entries.count),
                    y: .value("Trip", trip.title)
                )
                .foregroundStyle(.blue.gradient)
                .opacity(selectedTripTitle == nil || selectedTripTitle == trip.title ? 1 : 0.35)
                .annotation(position: .trailing) {
                    Text("\(trip.entries.count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel(trip.title)
                .accessibilityValue("\(trip.entries.count) entries")
            }
            .chartYSelection(value: $selectedTripTitle)
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .frame(height: max(chartHeight * 0.6, CGFloat(trips.count) * 44))
        }
    }

    private var selectedTripCaption: String {
        if let title = selectedTripTitle, let trip = trips.first(where: { $0.title == title }) {
            return "\(trip.title): \(trip.entries.count) entries"
        }
        return "BarMark · Tap a bar to highlight a trip"
    }

    // MARK: - Entries over time (LineMark + AreaMark)

    private var entriesOverTimeChart: some View {
        ChartCard(title: "Entries over Time", subtitle: "LineMark · Running total of entries, one step per entry") {
            Chart {
                ForEach(Array(sortedEntries.enumerated()), id: \.element.id) { index, entry in
                    LineMark(
                        x: .value("Date", entry.timestamp),
                        y: .value("Entry", index + 1)
                    )
                    .foregroundStyle(.blue)
                    .interpolationMethod(.stepEnd)
                    .accessibilityLabel(entry.timestamp.formatted(date: .abbreviated, time: .omitted))
                    .accessibilityValue("\(index + 1) entries so far")

                    AreaMark(
                        x: .value("Date", entry.timestamp),
                        y: .value("Entry", index + 1)
                    )
                    .foregroundStyle(.blue.opacity(0.15))
                    .interpolationMethod(.stepEnd)
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic) { value in
                    AxisGridLine()
                    AxisValueLabel(
                        format: .dateTime.month(.abbreviated).day(),
                        anchor: Self.labelAnchor(for: value)
                    )
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .chartXScale(range: .plotDimension(padding: 16))
            .frame(height: chartHeight)
        }
    }

    // MARK: - Mood trends (LineMark + AreaMark)

    private var moodTrendsChart: some View {
        ChartCard(title: "Mood Trends", subtitle: "LineMark · Mood of each entry over time") {
            Chart {
                ForEach(sortedEntries) { entry in
                    LineMark(
                        x: .value("Date", entry.timestamp),
                        y: .value("Mood", entry.mood.numericValue)
                    )
                    .foregroundStyle(.orange)
                    .interpolationMethod(.monotone)
                    .symbol(.circle)
                    .accessibilityLabel("\(entry.title), \(entry.timestamp.formatted(date: .abbreviated, time: .omitted))")
                    .accessibilityValue(entry.mood.label)

                    AreaMark(
                        x: .value("Date", entry.timestamp),
                        y: .value("Mood", entry.mood.numericValue)
                    )
                    .foregroundStyle(.orange.opacity(0.15))
                    .interpolationMethod(.monotone)
                }
            }
            .chartYScale(domain: 0...5)
            .chartXScale(range: .plotDimension(padding: 16))
            .chartXAxis {
                AxisMarks(values: .automatic) { value in
                    AxisGridLine()
                    AxisValueLabel(
                        format: .dateTime.month(.abbreviated).day(),
                        anchor: Self.labelAnchor(for: value)
                    )
                }
            }
            .chartYAxis {
                AxisMarks(values: [1, 2, 3, 4, 5]) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let number = value.as(Int.self), let mood = Mood(numericValue: number) {
                            Text(mood.label)
                                .font(.caption2)
                        }
                    }
                }
            }
            .frame(height: chartHeight)
        }
    }

    /// The last date label on an x axis is anchored at its top trailing corner, so it ends at
    /// its grid line instead of being centered on it and truncated at the card's edge.
    nonisolated private static func labelAnchor(for value: AxisValue) -> UnitPoint? {
        value.index == value.count - 1 ? .topTrailing : nil
    }
}

/// The white card around each chart, with a title and a caption.
private struct ChartCard<Content: View>: View {

    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            content()
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 2)
    }
}
