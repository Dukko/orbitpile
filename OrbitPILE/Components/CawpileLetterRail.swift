import SwiftUI

struct RatingLetterRail: View {
    let criteria: [RatingCriterion]
    let scores: [String: Int]
    var systemName: String = "Score"
    var activeCriterionID: String? = nil
    var showRevealChip: Bool = false
    var isRevealActive: Bool = false
    var interactive: Bool = true
    var onSelectCriterion: ((RatingCriterion) -> Void)? = nil
    var onSelectReveal: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 6) {
            ForEach(criteria) { criterion in
                let score = scores[criterion.id]
                let isActive = activeCriterionID == criterion.id && !isRevealActive
                tileButton(criterion: criterion, score: score, isActive: isActive)
            }

            if showRevealChip {
                revealButton
            }
        }
    }

    @ViewBuilder
    private func tileButton(criterion: RatingCriterion, score: Int?, isActive: Bool) -> some View {
        let content = VStack(spacing: 2) {
            Text(criterion.code)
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
        .accessibilityLabel(accessibilityText(criterion: criterion, score: score, isActive: isActive))

        if interactive, let onSelectCriterion {
            Button {
                onSelectCriterion(criterion)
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
        let ready = !criteria.isEmpty && criteria.allSatisfy { scores[$0.id] != nil }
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
        .accessibilityLabel(ready ? "Review final \(systemName) score" : "Score all \(criteria.count) categories to reveal final rating")
    }

    private func foreground(isActive: Bool, hasScore: Bool) -> Color {
        if isActive || hasScore { return .white }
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

    private func accessibilityText(criterion: RatingCriterion, score: Int?, isActive: Bool) -> String {
        let state = isActive ? ", current step" : ""
        if let score {
            return "\(criterion.name), scored \(score) out of 10\(state)"
        }
        return "\(criterion.name), not scored yet\(state)"
    }
}

struct MiniRatingStrip: View {
    let criteria: [RatingCriterion]
    let scores: [String: Int]
    var activeCriterionID: String? = nil

    var body: some View {
        HStack(spacing: 5) {
            ForEach(criteria) { criterion in
                let value = scores[criterion.id]
                let isActive = activeCriterionID == criterion.id
                Text(value.map { "\(criterion.code)\($0)" } ?? criterion.code)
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
        let plugin = BooksModulePlugin()
        RatingLetterRail(
            criteria: plugin.criteria(for: variant.rawValue),
            scores: Dictionary(uniqueKeysWithValues: scores.map { ($0.key.rawValue, $0.value) }),
            systemName: plugin.systemName,
            activeCriterionID: activeSlot?.rawValue,
            showRevealChip: showRevealChip,
            isRevealActive: isRevealActive,
            interactive: interactive,
            onSelectCriterion: onSelectSlot.map { callback in
                { criterion in
                    if let slot = CawpileSlot(rawValue: criterion.id) {
                        callback(slot)
                    }
                }
            },
            onSelectReveal: onSelectReveal
        )
    }
}

/// Compact read-only 7-letter stamp bar used on To Rate hero cards and History rows.
struct MiniCawpileStrip: View {
    let scores: [CawpileSlot: Int]
    var activeSlot: CawpileSlot? = nil

    var body: some View {
        let plugin = BooksModulePlugin()
        MiniRatingStrip(
            criteria: plugin.criteria(for: CawpileVariant.fiction.rawValue),
            scores: Dictionary(uniqueKeysWithValues: scores.map { ($0.key.rawValue, $0.value) }),
            activeCriterionID: activeSlot?.rawValue
        )
    }
}
