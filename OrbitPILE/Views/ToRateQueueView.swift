import SwiftUI

struct ToRateQueueView: View {
    @Bindable var appState: AppState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if let error = appState.errorMessage {
                        errorBanner(error)
                    }

                    if let featured = appState.featuredNextItem {
                        featuredCard(for: featured)
                    } else if !appState.isLoading {
                        allCaughtUpState
                    }

                    let otherDrafts = appState.draftItems.filter { $0.id != appState.featuredNextItem?.id }
                    if !otherDrafts.isEmpty {
                        queueSection(title: "Saved Drafts", items: otherDrafts, style: .draft)
                    }

                    let remainingUnrated = appState.unratedItems.filter { $0.id != appState.featuredNextItem?.id }
                    if !remainingUnrated.isEmpty {
                        queueSection(title: "Finished Recently", items: remainingUnrated, style: .unrated)
                    }

                    let upgrades = appState.starsOnlyItems.filter { $0.id != appState.featuredNextItem?.id }
                    if !upgrades.isEmpty {
                        queueSection(title: "Upgrade Stars to CAWPILE", items: upgrades, style: .starsOnly)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("To Rate")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        appState.selectedTab = .server
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(appState.connectionMode.isDemo ? ZineTheme.cobalt : ZineTheme.teal)
                                .frame(width: 7, height: 7)
                            Text(appState.connectionMode.badgeLabel)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(ZineTheme.cobalt)
                        }
                        .padding(.horizontal, 4)
                    }
                    .accessibilityLabel("Connection: \(appState.connectionMode.badgeLabel). Opens Server settings.")
                }
            }
            .refreshable {
                await appState.loadBooks()
            }
            .overlay {
                if appState.isLoading && appState.items.isEmpty {
                    ProgressView("Loading finished books…")
                        .padding(20)
                        .zineCard()
                }
            }
        }
    }

    private func featuredCard(for item: ReadingHistoryItem) -> some View {
        let draft = appState.drafts[item.id]
        let scores = draft?.scores ?? [:]
        let ctaLabel: String = {
            if let draft {
                let nextName = CawpileGuide.slotName(for: draft.currentSlot, variant: draft.variant)
                return "Resume at \(nextName)"
            }
            if item.isStarsOnly {
                return "Upgrade with CAWPILE"
            }
            return "Start CAWPILE Rating"
        }()

        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                BookCoverView(item: item, client: appState.liveClient, width: 78, height: 114, cornerRadius: 9)

                VStack(alignment: .leading, spacing: 6) {
                    Text(item.displayTitle)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(ZineTheme.ink)
                        .lineLimit(3)

                    Text(item.displayAuthor)
                        .font(.subheadline)
                        .foregroundStyle(ZineTheme.secondaryInk)
                        .lineLimit(2)

                    // Status & metadata chips live calmly beneath the title
                    FlowMetaRow(items: metadataChips(for: item, draft: draft))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            MiniCawpileStrip(scores: scores, activeSlot: draft?.currentSlot ?? .c)

            Button {
                HapticEngine.stampPress(enabled: appState.hapticsEnabled)
                appState.startRating(item)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: draft != nil ? "play.fill" : "seal.fill")
                        .font(.subheadline.weight(.bold))
                    Text(ctaLabel)
                        .font(.headline.weight(.bold))
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.right")
                        .font(.subheadline.weight(.bold))
                }
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity, minHeight: 52)
                .foregroundStyle(.white)
                .background(ZineTheme.coralSolid)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the step-by-step CAWPILE rating flow for \(item.displayTitle).")
        }
        .padding(18)
        .zineHeroCard()
        .padding(.trailing, 4)
        .padding(.bottom, 4)
    }

    private func metadataChips(for item: ReadingHistoryItem, draft: CawpileDraft?) -> [ChipSpec] {
        var chips: [ChipSpec] = []
        if let draft {
            chips.append(.init(text: "\(draft.scoredCount)/7 saved", isAccent: true))
        } else if let stars = item.effectiveStars, item.isStarsOnly {
            chips.append(.init(text: "\(CawpileEngine.formattedStars(stars)) stars only", isAccent: true))
        }
        if let finished = item.finishedLabel {
            chips.append(.init(text: finished, isAccent: false))
        }
        if let pages = item.pageCount, pages > 0 {
            chips.append(.init(text: "\(pages) pp", isAccent: false))
        } else if item.format == "audiobook" {
            chips.append(.init(text: "Audio", isAccent: false))
        }
        return chips
    }

    private enum RowStyle {
        case draft, unrated, starsOnly
    }

    private func queueSection(title: String, items: [ReadingHistoryItem], style: RowStyle) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(ZineTheme.cobalt)
                Spacer()
                Text("\(items.count)")
                    .font(.footnote.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(ZineTheme.secondaryInk)
            }
            .padding(.horizontal, 2)

            VStack(spacing: 10) {
                ForEach(items) { item in
                    Button {
                        HapticEngine.stepTick(enabled: appState.hapticsEnabled)
                        appState.startRating(item)
                    } label: {
                        HStack(spacing: 12) {
                            BookCoverView(item: item, client: appState.liveClient, width: 46, height: 68, cornerRadius: 7)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.displayTitle)
                                    .font(.body.weight(.bold))
                                    .foregroundStyle(ZineTheme.ink)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)

                                Text(rowSubtitle(for: item))
                                    .font(.footnote)
                                    .foregroundStyle(ZineTheme.secondaryInk)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            rowBadge(for: item, style: style)
                        }
                        .padding(12)
                        .zineCard()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func rowSubtitle(for item: ReadingHistoryItem) -> String {
        if let finished = item.finishedLabel {
            return "\(item.displayAuthor) · \(finished)"
        }
        return item.displayAuthor
    }

    @ViewBuilder
    private func rowBadge(for item: ReadingHistoryItem, style: RowStyle) -> some View {
        switch style {
        case .draft:
            let count = appState.drafts[item.id]?.scoredCount ?? 0
            Text("\(count)/7")
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .foregroundStyle(ZineTheme.coral)
                .background(ZineTheme.coralTint)
                .clipShape(Capsule())
        case .starsOnly:
            HStack(spacing: 3) {
                Image(systemName: "star.fill")
                    .font(.caption2)
                Text(CawpileEngine.formattedStars(item.effectiveStars ?? 0))
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(ZineTheme.coral)
            .background(ZineTheme.coralTint)
            .clipShape(Capsule())
        case .unrated:
            Text("Rate")
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(ZineTheme.cobalt)
                .background(ZineTheme.cobaltTint)
                .clipShape(Capsule())
        }
    }

    private var allCaughtUpState: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 46))
                .foregroundStyle(ZineTheme.teal)
            Text("Every finished book is rated")
                .font(.title3.weight(.heavy))
                .foregroundStyle(ZineTheme.ink)
            Text("Nice work taking it one letter at a time. You can always revisit or tweak any book in History.")
                .font(.subheadline)
                .foregroundStyle(ZineTheme.secondaryInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            Button {
                appState.selectedTab = .history
            } label: {
                Text("Browse History")
                    .font(.headline.weight(.bold))
                    .padding(.horizontal, 22)
                    .frame(minHeight: 46)
                    .foregroundStyle(.white)
                    .background(ZineTheme.cobaltSolid)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 20)
        .zineCard()
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(ZineTheme.coral)
            Text(message)
                .font(.footnote)
                .foregroundStyle(ZineTheme.ink)
            Spacer()
        }
        .padding(12)
        .background(ZineTheme.coralTint)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(ZineTheme.coral, lineWidth: 1.25)
        )
    }
}

private struct ChipSpec: Hashable {
    let text: String
    let isAccent: Bool
}

private struct FlowMetaRow: View {
    let items: [ChipSpec]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(items.prefix(3), id: \.self) { chip in
                Text(chip.text)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .foregroundStyle(chip.isAccent ? ZineTheme.coral : ZineTheme.cobalt)
                    .background(chip.isAccent ? ZineTheme.coralTint : ZineTheme.cardMuted)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
        }
    }
}
