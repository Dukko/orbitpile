import SwiftUI
import UIKit

enum ZineTheme {
    // Adaptive Zine Stamp Palette (Warm Newsprint + Cobalt + Coral-Vermilion)
    static let paper = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.075, green: 0.102, blue: 0.161, alpha: 1.0) // #131A29 indigo night
            : UIColor(red: 0.965, green: 0.945, blue: 0.906, alpha: 1.0) // #F6F1E7 warm newsprint
    })

    static let card = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.110, green: 0.145, blue: 0.224, alpha: 1.0) // #1C2539 slate card
            : UIColor(red: 1.000, green: 0.992, blue: 0.973, alpha: 1.0) // #FFFDF8 warm white
    })

    static let cardMuted = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.149, green: 0.192, blue: 0.286, alpha: 1.0) // #263149
            : UIColor(red: 0.945, green: 0.914, blue: 0.851, alpha: 1.0) // #F1E9D9
    })

    static let cobalt = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.510, green: 0.675, blue: 0.922, alpha: 1.0) // #82ACEB
            : UIColor(red: 0.122, green: 0.306, blue: 0.549, alpha: 1.0) // #1F4E8C
    })

    static let cobaltSolid = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.243, green: 0.431, blue: 0.722, alpha: 1.0) // #3E6EB8
            : UIColor(red: 0.122, green: 0.306, blue: 0.549, alpha: 1.0) // #1F4E8C
    })

    static let cobaltTint = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.173, green: 0.247, blue: 0.380, alpha: 1.0) // #2C3F61
            : UIColor(red: 0.890, green: 0.925, blue: 0.973, alpha: 1.0) // #E3ECF8
    })

    static let coral = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.941, green: 0.482, blue: 0.404, alpha: 1.0) // #F07B67
            : UIColor(red: 0.878, green: 0.322, blue: 0.243, alpha: 1.0) // #E0523E
    })

    static let coralSolid = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.867, green: 0.349, blue: 0.271, alpha: 1.0) // #DD5945
            : UIColor(red: 0.878, green: 0.322, blue: 0.243, alpha: 1.0) // #E0523E
    })

    static let coralTint = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.345, green: 0.180, blue: 0.165, alpha: 1.0) // #582E2A
            : UIColor(red: 0.984, green: 0.894, blue: 0.875, alpha: 1.0) // #FBE4DF
    })

    static let teal = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.404, green: 0.761, blue: 0.678, alpha: 1.0) // #67C2AD
            : UIColor(red: 0.176, green: 0.416, blue: 0.373, alpha: 1.0) // #2D6A5F
    })

    static let ink = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.953, green: 0.937, blue: 0.902, alpha: 1.0) // #F3EFE6
            : UIColor(red: 0.098, green: 0.141, blue: 0.220, alpha: 1.0) // #192438
    })

    static let secondaryInk = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.690, green: 0.745, blue: 0.835, alpha: 1.0) // #B0BED5
            : UIColor(red: 0.290, green: 0.337, blue: 0.424, alpha: 1.0) // #4A566C
    })

    static let border = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.239, green: 0.302, blue: 0.420, alpha: 1.0) // #3D4D6B
            : UIColor(red: 0.851, green: 0.812, blue: 0.753, alpha: 1.0) // #D9CFC0
    })

    static let stampOutline = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.365, green: 0.443, blue: 0.580, alpha: 1.0)
            : UIColor(red: 0.718, green: 0.776, blue: 0.863, alpha: 1.0) // #B7C6DC
    })

    static func bandColor(_ band: VibeBand) -> Color {
        switch band {
        case .low: return coral
        case .mid: return cobalt
        case .high: return teal
        }
    }

    static func scoreColor(_ score: Int) -> Color {
        bandColor(VibeBand.band(for: score))
    }

    static func color(hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }
}

struct ZineHeroCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(ZineTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(ZineTheme.cobalt, lineWidth: 2)
            )
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(ZineTheme.cobaltSolid)
                    .offset(x: 4, y: 4)
            )
    }
}

struct ZineCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(ZineTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(ZineTheme.border, lineWidth: 1.5)
            )
    }
}

extension View {
    func zineHeroCard() -> some View {
        modifier(ZineHeroCardModifier())
    }

    func zineCard() -> some View {
        modifier(ZineCardModifier())
    }
}
