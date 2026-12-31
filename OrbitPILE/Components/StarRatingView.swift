import SwiftUI

struct StarRatingView: View {
    let stars: Double
    var size: Font = .caption
    var tint: Color = ZineTheme.coral

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { position in
                let symbol = symbolName(for: position)
                Image(systemName: symbol)
                    .font(size)
                    .foregroundStyle(symbol == "star" ? ZineTheme.stampOutline : tint)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(CawpileEngine.formattedStars(stars)) out of 5 stars")
    }

    private func symbolName(for position: Int) -> String {
        let value = Double(position)
        if stars >= value {
            return "star.fill"
        } else if stars >= value - 0.5 {
            return "star.leadinghalf.filled"
        } else {
            return "star"
        }
    }
}
