import SwiftUI

struct GesturalScoreTrack: View {
    let value: Int?
    let highlightedBand: VibeBand?
    let hapticsEnabled: Bool
    let slotName: String
    let onSelect: (Int) -> Void

    @State private var lastDraggedValue: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let numbers = Array(1...10)

    var body: some View {
        VStack(spacing: 12) {
            // Tactile scrub bar with 10 notched rubber-stamp cells
            GeometryReader { geo in
                let totalWidth = geo.size.width
                let spacing: CGFloat = 4
                let cellWidth = max(24, (totalWidth - spacing * 9) / 10)

                HStack(spacing: spacing) {
                    ForEach(numbers, id: \.self) { step in
                        let isSelected = value == step
                        let isFilled = (value ?? 0) >= step
                        let inBand = highlightedBand?.contains(step) ?? false

                        Button {
                            HapticEngine.stampPress(enabled: hapticsEnabled)
                            onSelect(step)
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(cellFill(step: step, isFilled: isFilled, isSelected: isSelected, inBand: inBand))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(cellBorder(step: step, isFilled: isFilled, isSelected: isSelected, inBand: inBand), lineWidth: isSelected ? 2 : 1.25)
                                    )
                                Text("\(step)")
                                    .font(isSelected ? .callout.weight(.black) : .footnote.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(isFilled || isSelected ? .white : ZineTheme.ink)
                            }
                            .frame(width: cellWidth, height: isSelected ? 54 : 46)
                            .animation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.72), value: value)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { gesture in
                            let rawFraction = gesture.location.x / max(1, totalWidth)
                            let clamped = min(max(rawFraction, 0), 0.9999)
                            let step = Int(clamped * 10) + 1
                            if step != lastDraggedValue {
                                lastDraggedValue = step
                                HapticEngine.stepTick(enabled: hapticsEnabled)
                                onSelect(step)
                            }
                        }
                        .onEnded { _ in
                            lastDraggedValue = nil
                        }
                )
            }
            .frame(height: 58)

            // Quiet gesture legend aligned under the three vibe zones
            HStack {
                Text("1–4  Low")
                    .foregroundStyle(highlightedBand == .low ? ZineTheme.coral : ZineTheme.secondaryInk)
                Spacer()
                Text("5–7  Middle")
                    .foregroundStyle(highlightedBand == .mid ? ZineTheme.cobalt : ZineTheme.secondaryInk)
                Spacer()
                Text("8–10  High")
                    .foregroundStyle(highlightedBand == .high ? ZineTheme.teal : ZineTheme.secondaryInk)
            }
            .font(.caption2.weight(.semibold))
            .monospacedDigit()
            .padding(.horizontal, 2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(slotName) score")
        .accessibilityValue(value.map { "\($0) out of 10" } ?? "Not scored yet")
        .accessibilityHint("Swipe up or down to adjust from 1 to 10.")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                let next = min(10, (value ?? 5) + 1)
                HapticEngine.stepTick(enabled: hapticsEnabled)
                onSelect(next)
            case .decrement:
                let prev = max(1, (value ?? 6) - 1)
                HapticEngine.stepTick(enabled: hapticsEnabled)
                onSelect(prev)
            @unknown default:
                break
            }
        }
    }

    private func cellFill(step: Int, isFilled: Bool, isSelected: Bool, inBand: Bool) -> Color {
        if isSelected {
            return ZineTheme.scoreColor(step)
        }
        if isFilled {
            return ZineTheme.cobaltSolid.opacity(0.82)
        }
        if inBand {
            return ZineTheme.bandColor(VibeBand.band(for: step)).opacity(0.16)
        }
        return ZineTheme.card
    }

    private func cellBorder(step: Int, isFilled: Bool, isSelected: Bool, inBand: Bool) -> Color {
        if isSelected {
            return ZineTheme.scoreColor(step)
        }
        if isFilled {
            return ZineTheme.cobaltSolid
        }
        if inBand {
            return ZineTheme.bandColor(VibeBand.band(for: step)).opacity(0.7)
        }
        return ZineTheme.stampOutline
    }
}
