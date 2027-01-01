import SwiftUI
import UIKit

struct MediaCoverView: View {
    let item: MediaItem
    let client: BookOrbitClient?
    var width: CGFloat = 68
    var height: CGFloat = 100
    var cornerRadius: CGFloat = 8

    @State private var loadedImage: UIImage?
    @State private var loadedItemID: String?

    var body: some View {
        if let bookItem = item.bookOrbitItem {
            BookCoverView(
                item: bookItem,
                client: client,
                width: width,
                height: height,
                cornerRadius: cornerRadius
            )
        } else {
            Group {
                if loadedItemID == item.id, let image = loadedImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    artworkCard
                }
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(ZineTheme.cobalt.opacity(0.28), lineWidth: 1)
            )
            .accessibilityHidden(true)
            .task(id: "\(item.id)-\(item.coverImageURL ?? "")") {
                let currentID = item.id
                let image = await MediaArtworkLoader.shared.loadMediaCover(for: item)
                guard !Task.isCancelled else { return }
                loadedItemID = currentID
                loadedImage = image
            }
        }
    }

    private var artworkCard: some View {
        let style = item.demoCoverStyle ?? DemoCoverStyle(
            spineHex: "#E0523E",
            baseHex: "#1F4E8C",
            accentHex: "#F4C26B",
            inkHex: "#F6F1E7",
            badgeText: item.moduleID.uppercased()
        )
        let base = ZineTheme.color(hex: style.baseHex)
        let accent = ZineTheme.color(hex: style.accentHex)
        let ink = ZineTheme.color(hex: style.inkHex)

        return ZStack(alignment: .bottomLeading) {
            base

            Circle()
                .strokeBorder(accent.opacity(0.32), lineWidth: max(2, width * 0.06))
                .frame(width: width * 0.85, height: width * 0.85)
                .offset(x: width * 0.34, y: -height * 0.42)

            VStack(alignment: .leading, spacing: 3) {
                if width >= 58 {
                    Text(style.badgeText)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .textCase(.uppercase)
                        .tracking(0.4)
                        .foregroundStyle(accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    Text(item.displayTitle)
                        .font(.system(size: 11, weight: .heavy, design: .default))
                        .foregroundStyle(ink)
                        .lineLimit(3)
                        .minimumScaleFactor(0.7)
                        .multilineTextAlignment(.leading)
                } else {
                    Spacer()
                    Image(systemName: item.mediaKindSymbol)
                        .font(.system(size: width >= 40 ? 13 : 11, weight: .semibold))
                        .foregroundStyle(ink.opacity(0.9))
                }
            }
            .padding(width >= 58 ? 8 : 5)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }
}
