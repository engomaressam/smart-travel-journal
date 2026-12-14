import SwiftUI

/// The card at the bottom of the map: how many entries are shown.
struct MapSummaryCard: View {

    let entryCount: Int

    var body: some View {
        HStack {
            Image(systemName: "map.circle.fill")
                .foregroundStyle(.blue)
                .accessibilityHidden(true)
            Text(
                entryCount == 1
                ? "1 entry on map"
                : "\(entryCount) entries on map"
            )
            .font(.subheadline)
            .fontWeight(.medium)
            .contentTransition(.numericText())
            Spacer()
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding()
        .accessibilityElement(children: .combine)
    }
}
