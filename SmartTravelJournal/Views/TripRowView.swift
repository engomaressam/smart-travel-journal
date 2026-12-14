import SwiftUI

/// One row of the trip list: cover image, title, dates, length and entry count.
struct TripRowView: View {

    let trip: Trip
    var namespace: Namespace.ID? = nil

    @ScaledMetric private var imageSize: CGFloat = 60

    var body: some View {
        HStack(spacing: 12) {
            if let namespace = namespace {
                coverImage
                    .matchedGeometryEffect(id: trip.id, in: namespace)
            } else {
                coverImage
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(trip.title)
                    .font(.headline)

                Text(trip.dateRangeText)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("\(trip.dayCountText) · \(trip.entryCountText)")
                    .font(.caption2)
                    .foregroundStyle(.tint)
                    .contentTransition(.numericText())
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var coverImage: some View {
        Image(trip.coverImageName)
            .resizable()
            .scaledToFill()
            .frame(width: imageSize, height: imageSize)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .accessibilityHidden(true)
    }
}
