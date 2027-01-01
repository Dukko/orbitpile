import SwiftUI

struct ToRateQueueView: View {
    @Bindable var appState: AppState
    @State private var showAddSheet = false

    private var activeModule: any RatingModulePlugin {
        appState.activeModule
    }

    private var isBooks: Bool {
        activeModule.id == BooksModulePlugin.moduleID
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if appState.enabledModules.count > 1 {
                        ModuleSwitcherBar(appState: appState)
                    }

                    if isBooks, let error = appState.errorMessage {
                        errorBanner(error)
                    }

                    if let featured = appState.activeFeaturedNextItem {
                        featuredCard(for: featured)
                    } else if !appState.isLoading {
                        allCaughtUpState
                    }

                    let otherDrafts = appState.activeDraftItems.filter { $0.id != appState.activeFeaturedNextItem?.id }
                    if !otherDrafts.isEmpty {
                        queueSection(title: "Saved Drafts", items: otherDrafts, style: .draft)
                    }

                    let remainingUnrated = appState.activeUnratedItems.filter { $0.id != appState.activeFeaturedNextItem?.id }
                    if !remainingUnrated.isEmpty {
                        queueSection(title: "Finished Recently", items: remainingUnrated, style: .unrated)
                    }

                    let upgrades = appState.activeStarsOnlyItems.filter { $0.id != appState.activeFeaturedNextItem?.id }
                    if !upgrades.isEmpty {
                        queueSection(title: "Upgrade Stars to \(activeModule.systemName)", items: upgrades, style: .starsOnly)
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
                    HStack(spacing: 8) {
                        if activeModule.supportsManualAdd {
                            Button {
                                showAddSheet = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.body.weight(.bold))
                                    .foregroundStyle(ZineTheme.cobalt)
                            }
                            .accessibilityLabel("Add \(activeModule.itemNounSingular)")
                        }

                        Button {
                            appState.selectedTab = .server
                        } label: {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(statusDotColor)
                                    .frame(width: 7, height: 7)
                                Text(statusBadgeLabel)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(ZineTheme.cobalt)
                            }
                            .padding(.horizontal, 4)
                        }
                        .accessibilityLabel("Status: \(statusBadgeLabel). Opens Settings.")
                    }
                }
            }
            .refreshable {
                await appState.loadActiveModule()
            }
            .sheet(isPresented: $showAddSheet) {
                AddMediaItemSheet(appState: appState, module: activeModule) { created, rateNow in
                    if rateNow {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            appState.startRating(created)
                        }
                    }
                }
            }
            .overlay {
                if isBooks && appState.isLoading && appState.items.isEmpty {
                    ProgressView("Loading finished books…")
                        .padding(20)
                        .zineCard()
                }
            }
        }
    }

    private var statusDotColor: Color {
        if isBooks {
            return appState.connectionMode.isDemo ? ZineTheme.cobalt : ZineTheme.teal
        }
        return ZineTheme.teal
    }

    private var statusBadgeLabel: String {
        if isBooks {
            return appState.connectionMode.badgeLabel
        }
        return "Local"
    }

    private func featuredCard(for item: MediaItem) -> some View {
        let draft = appState.draft(for: item)
        let variantID = draft?.variantID ?? item.rating?.variantID ?? activeModule.defaultVariantID
        let criteria = activeModule.criteria(for: variantID)
        let scores = draft?.scores ?? [:]
        let ctaLabel: String = {
            if let draft {
                let nextName = activeModule.criterion(id: draft.currentCriterionID, variantID: draft.variantID)?.name
                    ?? criteria.first?.name
                    ?? "Step 1"
                return "Resume at \(nextName)"
            }
            if item.isStarsOnly {
                return "Upgrade with \(activeModule.systemName)"
            }
            return "Start \(activeModule.systemName) Rating"
        }()

        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                MediaCoverView(item: item, client: appState.liveClient, width: 78, height: 114, cornerRadius: 9)

                VStack(alignment: .leading, spacing: 6) {
                    Text(item.displayTitle)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(ZineTheme.ink)
                        .lineLimit(3)

                    Text(item.displaySubtitle)
                        .font(.subheadline)
                        .foregroundStyle(ZineTheme.secondaryInk)
                        .lineLimit(2)

                    FlowMetaRow(items: metadataChips(for: item, draft: draft, totalSteps: criteria.count))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            MiniRatingStrip(
                criteria: criteria,
                scores: scores,
                activeCriterionID: draft?.currentCriterionID ?? criteria.first?.id
            )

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
            .accessibilityHint("Opens the step-by-step \(activeModule.systemName) rating flow for \(item.displayTitle).")
        }
        .padding(18)
        .zineHeroCard()
        .padding(.trailing, 4)
        .padding(.bottom, 4)
    }

    private func metadataChips(for item: MediaItem, draft: ModuleDraft?, totalSteps: Int) -> [ChipSpec] {
        var chips: [ChipSpec] = []
        if let draft {
            let count = draft.scoredCount(for: activeModule.criteria(for: draft.variantID))
            chips.append(.init(text: "\(count)/\(totalSteps) saved", isAccent: true))
        } else if let stars = item.effectiveStars, item.isStarsOnly {
            chips.append(.init(text: "\(RatingEngine.formattedStars(stars)) stars only", isAccent: true))
        }
        if let finished = item.finishedLabel {
            chips.append(.init(text: finished, isAccent: false))
        }
        for detail in item.metadataChips {
            chips.append(.init(text: detail, isAccent: false))
        }
        return chips
    }

    private enum RowStyle {
        case draft, unrated, starsOnly
    }

    private func queueSection(title: String, items: [MediaItem], style: RowStyle) -> some View {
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
                            MediaCoverView(item: item, client: appState.liveClient, width: 46, height: 68, cornerRadius: 7)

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

    private func rowSubtitle(for item: MediaItem) -> String {
        if let finished = item.finishedLabel {
            return "\(item.displaySubtitle) · \(finished)"
        }
        return item.displaySubtitle
    }

    @ViewBuilder
    private func rowBadge(for item: MediaItem, style: RowStyle) -> some View {
        switch style {
        case .draft:
            let draft = appState.draft(for: item)
            let criteria = activeModule.criteria(for: draft?.variantID ?? activeModule.defaultVariantID)
            let count = draft?.scoredCount(for: criteria) ?? 0
            Text("\(count)/\(criteria.count)")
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
                Text(RatingEngine.formattedStars(item.effectiveStars ?? 0))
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
            Text("Every finished \(activeModule.itemNounSingular) is rated")
                .font(.title3.weight(.heavy))
                .foregroundStyle(ZineTheme.ink)
                .multilineTextAlignment(.center)
            Text("You're all caught up. You can revisit or change any rating in History.")
                .font(.subheadline)
                .foregroundStyle(ZineTheme.secondaryInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            HStack(spacing: 10) {
                if activeModule.supportsManualAdd {
                    Button {
                        showAddSheet = true
                    } label: {
                        Text("Add \(activeModule.itemNounSingular.capitalized)")
                            .font(.headline.weight(.bold))
                            .padding(.horizontal, 20)
                            .frame(minHeight: 46)
                            .foregroundStyle(.white)
                            .background(ZineTheme.coralSolid)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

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
