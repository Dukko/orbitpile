import SwiftUI

struct RatingRevealView: View {
    @Bindable var appState: AppState
    let item: MediaItem
    let module: any RatingModulePlugin
    let variantID: String
    let scores: [String: Int]
    @Binding var didSave: Bool

    let onEditCriterion: (String) -> Void
    let onDone: () -> Void
    let onRateNext: (MediaItem) -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var isSaving = false
    @State private var saveError: String?

    private var isRegular: Bool {
        horizontalSizeClass == .regular
    }

    private var criteria: [RatingCriterion] {
        module.criteria(for: variantID)
    }

    private var isComplete: Bool {
        !criteria.isEmpty && criteria.allSatisfy { scores[$0.id] != nil }
    }

    private var computedScore: Double {
        RatingEngine.score(for: scores, criteria: criteria)
    }

    private var computedStars: Double {
        RatingEngine.stars(for: computedScore)
    }

    private var variantDisplayName: String {
        module.variant(for: variantID).displayName
    }

    private var saveButtonTitle: String {
        if module.id == BooksModulePlugin.moduleID {
            return appState.connectionMode.isDemo ? "Save to Demo Library" : "Save to BookOrbit"
        }
        if item.refractID != nil && appState.isRefractConnected {
            return "Save to Refract"
        }
        return "Save to \(module.displayName) Library"
    }

    private var starDestinationLabel: String {
        if module.id == BooksModulePlugin.moduleID {
            return "\(RatingEngine.formattedStars(computedStars)) stars in BookOrbit"
        }
        if item.refractID != nil && appState.isRefractConnected {
            let val = RatingEngine.refractValue(forStars: computedStars)
            return "\(RatingEngine.formattedStars(computedStars)) stars (\(val)/10) in Refract"
        }
        return "\(RatingEngine.formattedStars(computedStars)) stars"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if didSave {
                    savedCelebration
                        .frame(maxWidth: isRegular ? 520 : .infinity)
                        .frame(maxWidth: .infinity)
                } else if isRegular {
                    HStack(alignment: .top, spacing: 24) {
                        VStack(spacing: 16) {
                            scoreHeroCard
                            errorBannerIfNeeded
                            saveButton
                        }
                        .frame(maxWidth: .infinity)

                        criteriaSummaryColumn
                            .frame(maxWidth: .infinity)
                    }
                    .frame(maxWidth: 940)
                    .frame(maxWidth: .infinity)
                } else {
                    VStack(spacing: 14) {
                        scoreHeroCard
                        criteriaSummaryColumn
                        errorBannerIfNeeded
                        saveButton
                    }
                }
            }
            .padding(.horizontal, isRegular ? 28 : 18)
            .padding(.top, isRegular ? 24 : 14)
            .padding(.bottom, 28)
        }
    }

    private var scoreHeroCard: some View {
        VStack(spacing: 10) {
            Text("Your \(module.systemName) Score")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(ZineTheme.cobalt)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(RatingEngine.formattedScore(computedScore))
                    .font(.system(size: isRegular ? 60 : 48, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ZineTheme.ink)
                Text("/ 10")
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(ZineTheme.secondaryInk)
            }

            StarRatingView(stars: computedStars, size: isRegular ? .title2 : .title3, tint: ZineTheme.coral)

            Text(starDestinationLabel)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(ZineTheme.coral)

            Text("Average rounded to a whole number, then halved into 0.5–5 stars.")
                .font(.caption)
                .foregroundStyle(ZineTheme.secondaryInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, isRegular ? 26 : 16)
        .padding(.horizontal, 18)
        .zineHeroCard()
        .padding(.trailing, 4)
        .padding(.bottom, 4)
    }

    private var criteriaSummaryColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tap any letter to adjust")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ZineTheme.cobalt)
                Spacer()
                Text(variantDisplayName)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .foregroundStyle(ZineTheme.cobalt)
                    .background(ZineTheme.cobaltTint)
                    .clipShape(Capsule())
            }

            VStack(spacing: isRegular ? 8 : 6) {
                ForEach(criteria) { criterion in
                    let score = scores[criterion.id] ?? 0
                    Button {
                        onEditCriterion(criterion.id)
                    } label: {
                        HStack(spacing: 12) {
                            Text(criterion.code)
                                .font(.caption.weight(.black))
                                .frame(width: 28, height: 28)
                                .foregroundStyle(.white)
                                .background(ZineTheme.scoreColor(score))
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                            Text(criterion.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(ZineTheme.ink)

                            Spacer()

                            Text("\(score)")
                                .font(.headline.weight(.heavy))
                                .monospacedDigit()
                                .foregroundStyle(ZineTheme.ink)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(ZineTheme.secondaryInk)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, isRegular ? 10 : 7)
                        .zineCard()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var errorBannerIfNeeded: some View {
        if let saveError {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(ZineTheme.coral)
                VStack(alignment: .leading, spacing: 2) {
                    Text(saveError)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(ZineTheme.ink)
                    Text("Your scores are still safely saved as a draft.")
                        .font(.caption)
                        .foregroundStyle(ZineTheme.secondaryInk)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ZineTheme.coralTint)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(ZineTheme.coral, lineWidth: 1.25)
            )
        }
    }

    private var saveButton: some View {
        Button {
            Task { await submitRating() }
        } label: {
            HStack(spacing: 8) {
                if isSaving {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "checkmark.seal.fill")
                }
                Text(saveButtonTitle)
                    .font(.headline.weight(.bold))
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(.white)
            .background(ZineTheme.coralSolid)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isSaving || !isComplete)
    }

    private var savedCelebration: some View {
        VStack(spacing: 18) {
            Spacer().frame(height: 36)

            ZStack {
                Circle()
                    .fill(ZineTheme.teal.opacity(0.16))
                    .frame(width: 96, height: 96)
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(ZineTheme.teal)
            }

            Text("Stamped & Saved!")
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(ZineTheme.ink)

            Text("\(item.displayTitle) is rated \(RatingEngine.formattedScore(computedScore)) / 10 (\(RatingEngine.formattedStars(computedStars)) stars).")
                .font(.body)
                .foregroundStyle(ZineTheme.secondaryInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            VStack(spacing: 10) {
                if let next = appState.nextUnratedAfterCurrent(in: module.id) {
                    Button {
                        onRateNext(next)
                    } label: {
                        HStack {
                            Text("Rate Next: \(next.displayTitle)")
                                .lineLimit(1)
                            Image(systemName: "arrow.right")
                        }
                        .font(.headline.weight(.bold))
                        .padding(.horizontal, 18)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .foregroundStyle(.white)
                        .background(ZineTheme.coralSolid)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    onDone()
                } label: {
                    Text("Done for now")
                        .font(.headline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .foregroundStyle(ZineTheme.cobalt)
                        .background(ZineTheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(ZineTheme.cobalt, lineWidth: 1.5)
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 12)
        }
    }

    private func submitRating() async {
        guard isComplete else { return }
        isSaving = true
        saveError = nil
        defer { isSaving = false }

        do {
            try await appState.saveRating(for: item, variantID: variantID, scores: scores)
            HapticEngine.savedSuccess(enabled: appState.hapticsEnabled)
            didSave = true
        } catch {
            saveError = error.localizedDescription
        }
    }
}
