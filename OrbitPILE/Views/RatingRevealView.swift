import SwiftUI

struct RatingRevealView: View {
    @Bindable var appState: AppState
    let item: ReadingHistoryItem
    let variant: CawpileVariant
    let scores: [CawpileSlot: Int]
    @Binding var didSave: Bool

    let onEditSlot: (CawpileSlot) -> Void
    let onDone: () -> Void
    let onRateNext: (ReadingHistoryItem) -> Void

    @State private var isSaving = false
    @State private var saveError: String?

    private var completeScores: CawpileScores? {
        CawpileScores(dictionary: scores)
    }

    private var computedScore: Double {
        completeScores.map { CawpileEngine.score(for: $0) } ?? 0
    }

    private var computedStars: Double {
        CawpileEngine.stars(for: computedScore)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if didSave {
                    savedCelebration
                } else {
                    reviewContent
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
    }

    private var reviewContent: some View {
        VStack(spacing: 14) {
            // Final score stamp card
            VStack(spacing: 8) {
                Text("Your CAWPILE Score")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ZineTheme.cobalt)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(CawpileEngine.formattedScore(computedScore))
                        .font(.system(size: 48, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(ZineTheme.ink)
                    Text("/ 10")
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(ZineTheme.secondaryInk)
                }

                StarRatingView(stars: computedStars, size: .title3, tint: ZineTheme.coral)

                Text("\(CawpileEngine.formattedStars(computedStars)) stars in BookOrbit")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ZineTheme.coral)

                Text("Average rounded to a whole number, then halved into 0.5–5 stars.")
                    .font(.caption)
                    .foregroundStyle(ZineTheme.secondaryInk)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 16)
            .zineHeroCard()
            .padding(.trailing, 4)
            .padding(.bottom, 4)

            // Tappable 7-letter summary grid
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Tap any letter to adjust")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(ZineTheme.cobalt)
                    Spacer()
                    Text(variant.displayName)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .foregroundStyle(ZineTheme.cobalt)
                        .background(ZineTheme.cobaltTint)
                        .clipShape(Capsule())
                }

                VStack(spacing: 6) {
                    ForEach(CawpileSlot.allCases) { slot in
                        let score = scores[slot] ?? 0
                        Button {
                            onEditSlot(slot)
                        } label: {
                            HStack(spacing: 12) {
                                Text(slot.letter)
                                    .font(.caption.weight(.black))
                                    .frame(width: 28, height: 28)
                                    .foregroundStyle(.white)
                                    .background(ZineTheme.scoreColor(score))
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                                Text(CawpileGuide.slotName(for: slot, variant: variant))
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
                            .padding(.vertical, 7)
                            .zineCard()
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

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

            Button {
                Task { await submitRating() }
            } label: {
                HStack(spacing: 8) {
                    if isSaving {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "checkmark.seal.fill")
                    }
                    Text(appState.connectionMode.isDemo ? "Save to Demo Library" : "Save to BookOrbit")
                        .font(.headline.weight(.bold))
                }
                .frame(maxWidth: .infinity, minHeight: 50)
                .foregroundStyle(.white)
                .background(ZineTheme.coralSolid)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(isSaving || completeScores == nil)
        }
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

            Text("\(item.displayTitle) is rated \(CawpileEngine.formattedScore(computedScore)) / 10 (\(CawpileEngine.formattedStars(computedStars)) stars).")
                .font(.body)
                .foregroundStyle(ZineTheme.secondaryInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            VStack(spacing: 10) {
                if let next = appState.nextUnratedAfterCurrent {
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
        guard let completeScores else { return }
        isSaving = true
        saveError = nil
        defer { isSaving = false }

        do {
            try await appState.saveCawpile(
                for: item,
                request: SaveCawpileRequest(variant: variant, scores: completeScores)
            )
            HapticEngine.savedSuccess(enabled: appState.hapticsEnabled)
            didSave = true
        } catch {
            saveError = error.localizedDescription
        }
    }
}
