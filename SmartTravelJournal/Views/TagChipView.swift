import SwiftUI

/// A small colored capsule showing one smart tag.
struct TagChipView: View {

    let tag: String

    /// A color picked from the tag's letters, so a tag keeps its color between launches.
    private var chipColor: Color {
        let colors: [Color] = [.blue, .green, .orange, .purple, .pink, .teal]
        let index = tag.unicodeScalars.reduce(0) { ($0 + Int($1.value)) % 997 } % colors.count
        return colors[index]
    }

    var body: some View {
        Text(tag)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(chipColor.opacity(0.15))
            .foregroundStyle(chipColor)
            .clipShape(Capsule())
            .accessibilityLabel("Tag: \(tag)")
    }
}
