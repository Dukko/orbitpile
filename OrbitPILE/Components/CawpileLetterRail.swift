import SwiftUI

struct CawpileLetterRail: View {
    let scores: [CawpileSlot: Int]
    let variant: CawpileVariant
    var activeSlot: CawpileSlot? = nil
    var showRevealChip: Bool = false
    var isRevealActive: Bool = false
    var interactive: Bool = true
    var onSelectSlot: ((CawpileSlot) -> Void)? = nil
    var onSelectReveal: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 6) {
            ForEach(CawpileSlot.allCases) { slot in
                let score = scores[slot]
                let isActive = activeSlot == slot && !isRevealActive
                tileButton(slot: slot, score: score, isActive: isActive)
            }

            if showRevealChip {
                revealButton
            }
        }
    }

    @ViewBuilder
    private func tileButton(slot: CawpileSlot, score: Int?, isActive: Bool) -> some View {
        let content = VStack(spacing: 2) {
            Text(slot.letter)
                .font(.caption.weight(.heavy))
                .monospacedDigit()
            if let score {
                Text("\(score)")
                    .font(.caption2.weight(.bold))
                    .monospacedDigit()
            } else {
                Text("–")
                    .font(.caption2.weight(.semibold))
                    .opacity(0.65)
            }
        }
        .frame(maxWidth: .infinity, minHeight: interactive ? 44 : 36)
        .foregroundStyle(foreground(isActive: isActive, hasScore: score != nil))
        .background(background(isActive: isActive, hasScore: score != nil))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(borderColor(isActive: isActive, hasScore: score != nil), lineWidth: isActive ? 2 : 1.5)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(slot: slot, score: score, isActive: isActive))

        if interactive, let onSelectSlot {
            Button {
                onSelectSlot(slot)
            } label: {
                content
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
        } else {
            content
        }
    }

    private var revealButton: some View {
        let ready = CawpileSlot.allCases.allSatisfy { scores[$0] != nil }
        return Button {
            onSelectReveal?()
        } label: {
            VStack(spacing: 2) {
                Image(systemName: ready ? "checkmark.seal.fill" : "sparkles")
                    .font(.caption.weight(.bold))
                Text(ready ? "End" : "Sum")
                    .font(.caption2.weight(.bold))
            }
            .frame(minWidth: 40, minHeight: 44)
            .foregroundStyle(isRevealActive ? .white : (ready ? ZineTheme.teal : ZineTheme.secondaryInk))
            .background(isRevealActive ? ZineTheme.teal : (ready ? ZineTheme.card : ZineTheme.cardMuted))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isRevealActive ? ZineTheme.teal : (ready ? ZineTheme.teal : ZineTheme.stampOutline), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .disabled(!ready)
        .accessibilityLabel(ready ? "Review final CAWPILE score" : "Score all seven letters to reveal final rating")
    }

    private func foreground(isActive: Bool, hasScore: Bool) -> Color {
        if isActive { return .white }
        if hasScore { return .white }
        return ZineTheme.secondaryInk
    }

    private func background(isActive: Bool, hasScore: Bool) -> Color {
        if isActive { return ZineTheme.coralSolid }
        if hasScore { return ZineTheme.cobaltSolid }
        return ZineTheme.paper
    }

    private func borderColor(isActive: Bool, hasScore: Bool) -> Color {
        if isActive { return ZineTheme.coralSolid }
        if hasScore { return ZineTheme.cobaltSolid }
        return ZineTheme.stampOutline
    }

    private func accessibilityText(slot: CawpileSlot, score: Int?, isActive: Bool) -> String {
        let name = CawpileGuide.slotName(for: slot, variant: variant)
        let state = isActive ? ", current step" : ""
        if let score {
            return "\(name), scored \(score) out of 10\(state)"
        }
        return "\(name), not scored yet\(state)"
    }
}

/// Compact read-only 7-letter stamp bar used on To Rate hero cards and History rows.
struct MiniCawpileStrip: View {
    let scores: [CawpileSlot: Int]
    var activeSlot: CawpileSlot? = nil

    var body: some View {
        HStack(spacing: 5) {
            ForEach(CawpileSlot.allCases) { slot in
                let value = scores[slot]
                let isActive = activeSlot == slot
                Text(value.map { "\(slot.letter)\($0)" } ?? slot.letter)
                    .font(.caption2.weight(.heavy))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 28)
                    .foregroundStyle(isActive || value != nil ? .white : ZineTheme.secondaryInk)
                    .background(
                        isActive ? ZineTheme.coralSolid : (value != nil ? ZineTheme.cobaltSolid : ZineTheme.paper)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(
                                isActive ? ZineTheme.coralSolid : (value != nil ? ZineTheme.cobaltSolid : ZineTheme.stampOutline),
                                lineWidth: 1.25
                            )
                    )
            }
        }
        .accessibilityHidden(true)
    }
}
