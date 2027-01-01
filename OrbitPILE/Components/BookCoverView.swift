import SwiftUI
import UIKit

struct BookCoverView: View {
    let item: ReadingHistoryItem
    let client: BookOrbitClient?
    var width: CGFloat = 68
    var height: CGFloat = 100
    var cornerRadius: CGFloat = 8

    @State private var loadedImage: UIImage?

    var body: some View {
        Group {
            if let image = loadedImage {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if let style = item.demoCoverStyle {
                demoCover(style: style)
            } else {
                fallbackCover
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(ZineTheme.cobalt.opacity(0.28), lineWidth: 1)
        )
        .accessibilityHidden(true)
        .task(id: "\(item.bookId ?? 0)-\(item.coverVersion ?? "")") {
            await loadRemoteCoverIfNeeded()
        }
    }

    private func demoCover(style: DemoCoverStyle) -> some View {
        let base = ZineTheme.color(hex: style.baseHex)
        let accent = ZineTheme.color(hex: style.accentHex)
        let ink = ZineTheme.color(hex: style.inkHex)

        return ZStack(alignment: .bottomLeading) {
            base

            // Subtle risograph geometric stamp ring for visual variety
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
                } else if width >= 40 {
                    Spacer()
                    Image(systemName: item.format == "audiobook" ? "headphones" : "book.closed.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ink.opacity(0.9))
                } else {
                    Spacer()
                    Image(systemName: item.format == "audiobook" ? "headphones" : "book.closed.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ink.opacity(0.9))
                }
            }
            .padding(width >= 58 ? 8 : 5)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }

    private var fallbackCover: some View {
        ZStack(alignment: .bottomLeading) {
            ZineTheme.cobaltSolid
            VStack(alignment: .leading) {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: max(12, width * 0.24)))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Text(shortWord)
                    .font(.system(size: width >= 58 ? 10 : 8, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
            .padding(width >= 58 ? 8 : 5)
        }
    }

    private var shortWord: String {
        let stopWords: Set<String> = ["the", "a", "an", "of", "how"]
        let words = item.displayTitle
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        let chosen = words.first(where: { !stopWords.contains($0.lowercased()) }) ?? words.first ?? "BOOK"
        return String(chosen.prefix(5)).uppercased()
    }

    private func loadRemoteCoverIfNeeded() async {
        guard let client, let bookId = item.bookId else {
            loadedImage = nil
            return
        }
        loadedImage = await MediaArtworkLoader.shared.loadBookOrbitCover(
            client: client,
            bookId: bookId,
            coverVersion: item.coverVersion
        )
    }
}
