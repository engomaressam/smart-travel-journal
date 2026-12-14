import SwiftUI
import SwiftData

/// One journal entry in a trip: mood, title, date and time, a preview, and the smart tags.
struct EntryRowView: View {

    let entry: JournalEntry

    @Environment(\.modelContext) private var modelContext
    @State private var tagViewModel = SmartTagViewModel()

    @ScaledMetric private var circleSize: CGFloat = 40

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(entry.mood.mapColor.opacity(0.2))
                        .frame(width: circleSize, height: circleSize)
                    Image(systemName: entry.mood.mapIcon)
                        .font(.title3)
                        .foregroundStyle(entry.mood.mapColor)
                }
                .accessibilityLabel("Mood: \(entry.mood.label)")

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(entry.title)
                            .font(.headline)
                        Spacer()
                        Text(entry.timestamp, style: .date)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Text(entry.timestamp, format: .dateTime.hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(entry.body)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            if tagViewModel.isGenerating {
                ProgressView()
                    .controlSize(.mini)
                    .padding(.leading, circleSize + 12)
            } else if !tagViewModel.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(tagViewModel.tags, id: \.self) { tag in
                            TagChipView(tag: tag)
                        }
                    }
                }
                .padding(.leading, circleSize + 12)
                .accessibilityLabel("Tags: \(tagViewModel.tags.joined(separator: ", "))")
            }
        }
        .padding(.vertical, 4)
        // VoiceOver reads the whole card as one item.
        .accessibilityElement(children: .combine)
        .task(id: entry.smartTagsCSV ?? "") {
            await tagViewModel.generate(for: entry, context: modelContext)
        }
    }
}
