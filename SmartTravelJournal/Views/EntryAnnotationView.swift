import SwiftUI

/// A custom map annotation: the mood symbol above a small card with the entry title and date.
struct EntryAnnotationView: View {

    let entry: JournalEntry

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: entry.mood.mapIcon)
                .font(.title2)
                .foregroundStyle(.white)
                .padding(6)
                .background(entry.mood.mapColor, in: Circle())

            VStack(spacing: 2) {
                Text(entry.title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(1)

                Text(entry.timestamp, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            Image(systemName: "triangle.fill")
                .font(.caption2)
                .foregroundStyle(.regularMaterial)
                .rotationEffect(.degrees(180))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.title), \(entry.mood.label) mood, \(entry.timestamp.formatted(date: .abbreviated, time: .omitted))")
    }
}
