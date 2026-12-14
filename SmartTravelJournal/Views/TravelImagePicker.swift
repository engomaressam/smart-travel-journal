import SwiftUI

/// The travel images in the asset catalog, used for trip covers and entry photos.
enum TravelImages {
    static let names = ["trip_beach", "trip_mountain", "trip_city", "trip_forest", "trip_desert"]
    static let labels = ["Beach", "Mountain", "City", "Forest", "Desert"]

    static func label(for name: String) -> String {
        guard let index = names.firstIndex(of: name) else { return name }
        return labels[index]
    }
}

/// A 3-column LazyVGrid of the travel images; tapping one selects it.
struct TravelImagePicker: View {

    @Binding var selection: String

    @ScaledMetric private var thumbnailHeight: CGFloat = 70

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Array(TravelImages.names.enumerated()), id: \.offset) { index, name in
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        selection = name
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(name)
                            .resizable()
                            .scaledToFill()
                            .frame(height: thumbnailHeight)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(
                                        selection == name ? Color.accentColor : Color.clear,
                                        lineWidth: 3
                                    )
                            )
                        Text(TravelImages.labels[index])
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(TravelImages.labels[index]) image")
                .accessibilityHint("Selects this travel image.")
                .accessibilityAddTraits(selection == name ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}
