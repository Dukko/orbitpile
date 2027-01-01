import SwiftUI

enum StudioStep: Equatable {
    case criterion(String)
    case reveal
}

struct RatingStudioView: View {
    @Bindable var appState: AppState
    let item: MediaItem

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var variantID: String
    @State private var scores: [String: Int]
    @State private var step: StudioStep
    @State private var showGuide: Bool = false
    @State private var showVibeHelper: Bool
    @State private var selectedBand: VibeBand? = nil
    @State private var didSave = false

    private var isRegular: Bool {
        horizontalSizeClass == .regular
    }

    private var module: any RatingModulePlugin {
        appState.module(for: item.moduleID) ?? appState.activeModule
    }

    private var criteria: [RatingCriterion] {
        module.criteria(for: variantID)
    }

    init(appState: AppState, item: MediaItem) {
        self.appState = appState
        self.item = item

        let plugin = appState.module(for: item.moduleID) ?? appState.activeModule
        let args = ProcessInfo.processInfo.arguments

        if args.contains("-uitest-open-reveal") {
            let defVariant = plugin.defaultVariant
            var sampleScores: [String: Int] = [:]
            let preset = [9, 8, 9, 8, 9, 8, 10]
            for (idx, criterion) in defVariant.criteria.enumerated() {
                sampleScores[criterion.id] = preset[idx % preset.count]
            }
            _variantID = State(initialValue: defVariant.id)
            _scores = State(initialValue: sampleScores)
            _step = State(initialValue: .reveal)
            _showVibeHelper = State(initialValue: true)
            return
        }

        if let draft = appState.draft(for: item) {
            let validCriteria = plugin.criteria(for: draft.variantID)
            let fallbackID = validCriteria.first?.id ?? plugin.defaultVariant.criteria[0].id
            let startID = validCriteria.contains(where: { $0.id == draft.currentCriterionID })
                ? draft.currentCriterionID
                : fallbackID
            _variantID = State(initialValue: draft.variantID)
            _scores = State(initialValue: draft.scores)
            _step = State(initialValue: .criterion(startID))
        } else if let existing = item.rating {
            let validCriteria = plugin.criteria(for: existing.variantID)
            _variantID = State(initialValue: existing.variantID)
            _scores = State(initialValue: existing.scores)
            _step = State(initialValue: .criterion(validCriteria.first?.id ?? plugin.defaultVariant.criteria[0].id))
        } else {
            let defVariant = plugin.defaultVariant
            _variantID = State(initialValue: defVariant.id)
            _scores = State(initialValue: [:])
            _step = State(initialValue: .criterion(defVariant.criteria[0].id))
        }
        _showVibeHelper = State(initialValue: appState.showVibeHelperByDefault)
    }

    private var activeCriterionID: String? {
        if case .criterion(let id) = step { return id }
        return nil
    }

    private var scoredCount: Int {
        criteria.filter { scores[$0.id] != nil }.count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !didSave {
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            MediaCoverView(item: item, client: appState.liveClient, width: 32, height: 46, cornerRadius: 5)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.displayTitle)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(ZineTheme.ink)
                                    .lineLimit(1)
                                Text("\(scoredCount) of \(criteria.count) stamped")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(ZineTheme.secondaryInk)
                            }
                            Spacer()
                            if module.variants.count > 1 {
                                Picker("Kind", selection: $variantID) {
                                    ForEach(module.variants) { option in
                                        Text(option.shortName).tag(option.id)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(maxWidth: 185)
                            }
                        }

                        RatingLetterRail(
                            criteria: criteria,
                            scores: scores,
                            systemName: module.systemName,
                            activeCriterionID: activeCriterionID,
                            showRevealChip: true,
                            isRevealActive: step == .reveal,
                            onSelectCriterion: { jumpTo(criterionID: $0.id) },
                            onSelectReveal: {
                                if criteria.allSatisfy({ scores[$0.id] != nil }) {
                                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                                        step = .reveal
                                    }
                                }
                            }
                        )
                    }
                    .padding(.horizontal, isRegular ? 28 : 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .frame(maxWidth: isRegular ? 980 : .infinity)
                    .frame(maxWidth: .infinity)
                    .background(ZineTheme.paper)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(ZineTheme.border).frame(height: 1)
                    }
                }

                Group {
                    switch step {
                    case .criterion(let id):
                        if let criterion = module.criterion(id: id, variantID: variantID) ?? criteria.first {
                            criterionStage(for: criterion)
                        }
                    case .reveal:
                        RatingRevealView(
                            appState: appState,
                            item: item,
                            module: module,
                            variantID: variantID,
                            scores: scores,
                            didSave: $didSave,
                            onEditCriterion: { jumpTo(criterionID: $0) },
                            onDone: { dismiss() },
                            onRateNext: { nextItem in
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                    appState.startRating(nextItem)
                                }
                            }
                        )
                    }
                }
            }
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle(module.systemName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !didSave {
                        Button("Save & Pause") {
                            persistDraftNow()
                            dismiss()
                        }
                        .fontWeight(.semibold)
                        .foregroundStyle(ZineTheme.cobalt)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if !didSave {
                        Button {
                            appState.hapticsEnabled.toggle()
                        } label: {
                            Image(systemName: appState.hapticsEnabled ? "iphone.radiowaves.left.and.right" : "iphone.slash")
                                .foregroundStyle(ZineTheme.cobalt)
                        }
                        .accessibilityLabel(appState.hapticsEnabled ? "Haptics on" : "Haptics off")
                    }
                }
            }
        }
        .focusable()
        .onKeyPress { press in
            handleKeyPress(press)
        }
        .onChange(of: variantID) { _, newValue in
            let validCriteria = module.criteria(for: newValue)
            if case .criterion(let currentID) = step,
               !validCriteria.contains(where: { $0.id == currentID }),
               let first = validCriteria.first {
                step = .criterion(first.id)
            }
            persistDraftNow()
        }
    }

    private func criterionStage(for criterion: RatingCriterion) -> some View {
        let currentValue = scores[criterion.id]
        let activeBand = currentValue.map { VibeBand.band(for: $0) } ?? selectedBand
        let prevCriterion = module.previousCriterion(before: criterion.id, variantID: variantID)

        return VStack(spacing: 0) {
            ScrollView {
                if isRegular {
                    HStack(alignment: .top, spacing: 24) {
                        VStack(alignment: .leading, spacing: 18) {
                            criterionHeader(for: criterion)
                            alwaysVisibleGuideCard(for: criterion)
                        }
                        .frame(maxWidth: .infinity, alignment: .topLeading)

                        VStack(alignment: .leading, spacing: 18) {
                            if showVibeHelper {
                                vibeHelperSection(for: criterion, currentValue: currentValue, activeBand: activeBand)
                            }
                            scoreCard(for: criterion, currentValue: currentValue, activeBand: activeBand)
                            Text("Keyboard: press 1-9 (0 for 10), arrow keys to move.")
                                .font(.caption)
                                .foregroundStyle(ZineTheme.secondaryInk)
                                .padding(.horizontal, 4)
                        }
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 24)
                    .padding(.bottom, 24)
                    .frame(maxWidth: 980)
                    .frame(maxWidth: .infinity)
                } else {
                    VStack(alignment: .leading, spacing: 18) {
                        criterionHeader(for: criterion)
                        collapsibleGuideCard(for: criterion)
                        if showVibeHelper {
                            vibeHelperSection(for: criterion, currentValue: currentValue, activeBand: activeBand)
                        }
                        scoreCard(for: criterion, currentValue: currentValue, activeBand: activeBand)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 20)
                }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 60)
                    .onEnded { value in
                        guard abs(value.translation.width) > 90,
                              abs(value.translation.height) < 55 else { return }
                        if value.translation.width < 0, scores[criterion.id] != nil {
                            goNext(from: criterion)
                        } else if value.translation.width > 0, let prev = prevCriterion {
                            jumpTo(criterionID: prev.id)
                        }
                    }
            )

            // Bottom step navigation bar
            HStack(spacing: 12) {
                Button {
                    if let prev = prevCriterion {
                        jumpTo(criterionID: prev.id)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.left")
                        Text("Back")
                    }
                    .font(.headline.weight(.semibold))
                    .frame(minWidth: 92, minHeight: 50)
                    .foregroundStyle(prevCriterion == nil ? ZineTheme.secondaryInk.opacity(0.4) : ZineTheme.cobalt)
                    .background(ZineTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(prevCriterion == nil ? ZineTheme.border : ZineTheme.cobalt, lineWidth: 1.5)
                    )
                }
                .buttonStyle(.plain)
                .disabled(prevCriterion == nil)

                Button {
                    goNext(from: criterion)
                } label: {
                    HStack(spacing: 8) {
                        Text(nextButtonTitle(for: criterion))
                            .font(.headline.weight(.bold))
                        Image(systemName: isLastCriterion(criterion) ? "checkmark.seal.fill" : "arrow.right")
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .foregroundStyle(scores[criterion.id] == nil ? ZineTheme.secondaryInk : .white)
                    .background(scores[criterion.id] == nil ? ZineTheme.cardMuted : ZineTheme.coralSolid)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(scores[criterion.id] == nil ? ZineTheme.border : Color.clear, lineWidth: 1.25)
                    )
                }
                .buttonStyle(.plain)
                .disabled(scores[criterion.id] == nil)
            }
            .padding(.horizontal, isRegular ? 28 : 16)
            .padding(.top, 10)
            .padding(.bottom, 14)
            .frame(maxWidth: isRegular ? 980 : .infinity)
            .frame(maxWidth: .infinity)
            .background(ZineTheme.paper)
            .overlay(alignment: .top) {
                Rectangle().fill(ZineTheme.border).frame(height: 1)
            }
        }
    }

    private func criterionHeader(for criterion: RatingCriterion) -> some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(ZineTheme.cobaltSolid)
                    .frame(width: isRegular ? 56 : 52, height: isRegular ? 56 : 52)
                Text(criterion.code)
                    .font(.title2.weight(.black))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(criterion.name)
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(ZineTheme.ink)
                Text(criterion.shortPrompt)
                    .font(.subheadline)
                    .foregroundStyle(ZineTheme.secondaryInk)
            }
        }
    }

    private func alwaysVisibleGuideCard(for criterion: RatingCriterion) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "questionmark.circle.fill")
                    .foregroundStyle(ZineTheme.cobalt)
                Text("What this measures")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ZineTheme.cobalt)
            }

            guideContentBody(for: criterion)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .zineCard()
    }

    private func collapsibleGuideCard(for criterion: RatingCriterion) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    showGuide.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "questionmark.circle.fill")
                        .foregroundStyle(ZineTheme.cobalt)
                    Text(showGuide ? "Hide guide & questions" : "What does this mean? Examples & tips")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ZineTheme.cobalt)
                    Spacer()
                    Image(systemName: showGuide ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(ZineTheme.cobalt)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showGuide {
                guideContentBody(for: criterion)
                    .padding(.bottom, 6)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .zineCard()
    }

    private func guideContentBody(for criterion: RatingCriterion) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(criterion.plainExplanation)
                .font(.subheadline)
                .foregroundStyle(ZineTheme.ink)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "leaf.fill")
                    .font(.caption)
                    .foregroundStyle(ZineTheme.teal)
                    .padding(.top, 2)
                Text(criterion.notToOverthink)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(ZineTheme.secondaryInk)
            }

            Divider().overlay(ZineTheme.border)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(criterion.reflectionQuestions, id: \.self) { question in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 5))
                            .foregroundStyle(ZineTheme.cobalt)
                            .padding(.top, 6)
                        Text(question)
                            .font(.footnote)
                            .foregroundStyle(ZineTheme.ink)
                    }
                }
            }
        }
    }

    private func vibeHelperSection(
        for criterion: RatingCriterion,
        currentValue: Int?,
        activeBand: VibeBand?
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Narrow it down first")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ZineTheme.ink)
                Spacer()
                Text("Optional")
                    .font(.caption)
                    .foregroundStyle(ZineTheme.secondaryInk)
            }

            HStack(spacing: 8) {
                ForEach(VibeBand.allCases) { band in
                    let copy = criterion.vibeCopy(for: band)
                    let isSelected = activeBand == band
                    let bandTint = ZineTheme.bandColor(band)

                    Button {
                        HapticEngine.bandSnap(enabled: appState.hapticsEnabled)
                        selectedBand = band
                        if let existing = currentValue, band.contains(existing) {
                            // Keep fine-tuned value inside this band
                        } else {
                            scores[criterion.id] = band.defaultScore
                            persistDraftNow()
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(band.rangeLabel)
                                .font(.caption2.weight(.heavy))
                                .monospacedDigit()
                                .foregroundStyle(isSelected ? .white : bandTint)
                            Text(copy.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(isSelected ? .white : ZineTheme.ink)
                                .lineLimit(2)
                                .minimumScaleFactor(0.85)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, minHeight: 62, alignment: .topLeading)
                        .background(isSelected ? bandTint : ZineTheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(isSelected ? bandTint : ZineTheme.border, lineWidth: isSelected ? 2 : 1.25)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func scoreCard(
        for criterion: RatingCriterion,
        currentValue: Int?,
        activeBand: VibeBand?
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                if let value = currentValue {
                    Text("\(value)")
                        .font(.system(.largeTitle, design: .rounded).weight(.black))
                        .monospacedDigit()
                        .foregroundStyle(ZineTheme.scoreColor(value))
                    Text("/ 10")
                        .font(.headline.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(ZineTheme.secondaryInk)
                } else {
                    Text("Slide or tap a number")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(ZineTheme.cobalt)
                }
                Spacer()
                if let value = currentValue {
                    Text(VibeBand.band(for: value).rangeLabel + " band")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .foregroundStyle(ZineTheme.scoreColor(value))
                        .background(ZineTheme.scoreColor(value).opacity(0.14))
                        .clipShape(Capsule())
                }
            }

            Text(
                currentValue.map { criterion.anchor(for: $0) }
                    ?? "Slide or tap a number from 1 to 10 below to see what each score feels like."
            )
            .font(.body.weight(currentValue != nil ? .medium : .regular))
            .foregroundStyle(currentValue != nil ? ZineTheme.ink : ZineTheme.secondaryInk)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)

            GesturalScoreTrack(
                value: currentValue,
                highlightedBand: activeBand,
                hapticsEnabled: appState.hapticsEnabled,
                slotName: criterion.name
            ) { newValue in
                scores[criterion.id] = newValue
                selectedBand = VibeBand.band(for: newValue)
                persistDraftNow()
            }
        }
        .padding(16)
        .zineCard()
    }

    private func handleKeyPress(_ press: KeyPress) -> KeyPress.Result {
        guard !didSave, case .criterion(let id) = step,
              let criterion = module.criterion(id: id, variantID: variantID) else {
            return .ignored
        }

        if let char = press.characters.first, press.modifiers.isEmpty {
            if let digit = char.wholeNumberValue {
                let score = digit == 0 ? 10 : digit
                scores[criterion.id] = score
                selectedBand = VibeBand.band(for: score)
                HapticEngine.stampPress(enabled: appState.hapticsEnabled)
                persistDraftNow()
                return .handled
            }
        }

        switch press.key {
        case .leftArrow:
            if let prev = module.previousCriterion(before: criterion.id, variantID: variantID) {
                jumpTo(criterionID: prev.id)
                return .handled
            }
        case .rightArrow, .return:
            if scores[criterion.id] != nil {
                goNext(from: criterion)
                return .handled
            }
        default:
            break
        }
        return .ignored
    }

    private func isLastCriterion(_ criterion: RatingCriterion) -> Bool {
        criteria.last?.id == criterion.id
    }

    private func nextButtonTitle(for criterion: RatingCriterion) -> String {
        if scores[criterion.id] == nil {
            return "Pick a score to continue"
        }
        if let next = module.nextCriterion(after: criterion.id, variantID: variantID) {
            return "Next: \(next.name)"
        }
        let allComplete = criteria.allSatisfy { scores[$0.id] != nil }
        return allComplete ? "See Final Rating" : "Finish remaining steps"
    }

    private func jumpTo(criterionID: String) {
        HapticEngine.stepTick(enabled: appState.hapticsEnabled)
        selectedBand = scores[criterionID].map { VibeBand.band(for: $0) }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
            step = .criterion(criterionID)
        }
        persistDraftNow()
    }

    private func goNext(from criterion: RatingCriterion) {
        if let next = module.nextCriterion(after: criterion.id, variantID: variantID) {
            jumpTo(criterionID: next.id)
        } else if criteria.allSatisfy({ scores[$0.id] != nil }) {
            HapticEngine.stampPress(enabled: appState.hapticsEnabled)
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                step = .reveal
            }
        } else if let missing = criteria.first(where: { scores[$0.id] == nil }) {
            jumpTo(criterionID: missing.id)
        }
    }

    private func persistDraftNow() {
        let saveID = activeCriterionID ?? criteria.last?.id ?? ""
        appState.saveDraft(for: item, variantID: variantID, scores: scores, currentCriterionID: saveID)
    }
}
