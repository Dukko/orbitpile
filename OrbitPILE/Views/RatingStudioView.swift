import SwiftUI

enum StudioStep: Equatable {
    case slot(CawpileSlot)
    case reveal
}

struct RatingStudioView: View {
    @Bindable var appState: AppState
    let item: ReadingHistoryItem

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var variant: CawpileVariant
    @State private var scores: [CawpileSlot: Int]
    @State private var step: StudioStep
    @State private var showGuide: Bool = false
    @State private var showVibeHelper: Bool
    @State private var selectedBand: VibeBand? = nil
    @State private var didSave = false

    init(appState: AppState, item: ReadingHistoryItem) {
        self.appState = appState
        self.item = item

        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uitest-open-reveal") {
            _variant = State(initialValue: .fiction)
            _scores = State(initialValue: [.c: 9, .a: 8, .w: 9, .p: 8, .i: 9, .l: 8, .e: 10])
            _step = State(initialValue: .reveal)
            _showVibeHelper = State(initialValue: true)
            return
        }

        if let draft = appState.drafts[item.id] {
            _variant = State(initialValue: draft.variant)
            _scores = State(initialValue: draft.scores)
            _step = State(initialValue: .slot(draft.currentSlot))
        } else if let existing = item.cawpile {
            _variant = State(initialValue: existing.variant)
            _scores = State(initialValue: existing.scores.dictionary)
            _step = State(initialValue: .slot(.c))
        } else {
            _variant = State(initialValue: .fiction)
            _scores = State(initialValue: [:])
            _step = State(initialValue: .slot(.c))
        }
        _showVibeHelper = State(initialValue: appState.showVibeHelperByDefault)
    }

    private var activeSlot: CawpileSlot? {
        if case .slot(let slot) = step { return slot }
        return nil
    }

    private var scoredCount: Int {
        CawpileSlot.allCases.filter { scores[$0] != nil }.count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !didSave {
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            BookCoverView(item: item, client: appState.liveClient, width: 32, height: 46, cornerRadius: 5)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.displayTitle)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(ZineTheme.ink)
                                    .lineLimit(1)
                                Text("\(scoredCount) of 7 stamped")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(ZineTheme.secondaryInk)
                            }
                            Spacer()
                            Picker("Book kind", selection: $variant) {
                                ForEach(CawpileVariant.allCases) { option in
                                    Text(option.shortName).tag(option)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(maxWidth: 185)
                        }

                        CawpileLetterRail(
                            scores: scores,
                            variant: variant,
                            activeSlot: activeSlot,
                            showRevealChip: true,
                            isRevealActive: step == .reveal,
                            onSelectSlot: { jumpTo(slot: $0) },
                            onSelectReveal: {
                                if CawpileSlot.allCases.allSatisfy({ scores[$0] != nil }) {
                                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                                        step = .reveal
                                    }
                                }
                            }
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .background(ZineTheme.paper)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(ZineTheme.border).frame(height: 1)
                    }
                }

                Group {
                    switch step {
                    case .slot(let slot):
                        slotStage(for: slot)
                    case .reveal:
                        RatingRevealView(
                            appState: appState,
                            item: item,
                            variant: variant,
                            scores: scores,
                            didSave: $didSave,
                            onEditSlot: { jumpTo(slot: $0) },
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
            .navigationTitle("CAWPILE")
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
        .onChange(of: variant) { _, _ in
            persistDraftNow()
        }
    }

    private func slotStage(for slot: CawpileSlot) -> some View {
        let guide = CawpileGuide.guide(for: slot, variant: variant)
        let currentValue = scores[slot]
        let activeBand = currentValue.map { VibeBand.band(for: $0) } ?? selectedBand

        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Category header — letter stamp inline beside title, zero eyebrow above
                    HStack(alignment: .center, spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(ZineTheme.cobaltSolid)
                                .frame(width: 52, height: 52)
                            Text(slot.letter)
                                .font(.title2.weight(.black))
                                .foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(guide.name)
                                .font(.title2.weight(.heavy))
                                .foregroundStyle(ZineTheme.ink)
                            Text(guide.shortPrompt)
                                .font(.subheadline)
                                .foregroundStyle(ZineTheme.secondaryInk)
                        }
                    }

                    // Expandable plain-language guide & reflection questions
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
                            VStack(alignment: .leading, spacing: 10) {
                                Text(guide.plainExplanation)
                                    .font(.subheadline)
                                    .foregroundStyle(ZineTheme.ink)
                                    .fixedSize(horizontal: false, vertical: true)

                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "leaf.fill")
                                        .font(.caption)
                                        .foregroundStyle(ZineTheme.teal)
                                        .padding(.top, 2)
                                    Text(guide.notToOverthink)
                                        .font(.footnote.weight(.medium))
                                        .foregroundStyle(ZineTheme.secondaryInk)
                                }

                                Divider().overlay(ZineTheme.border)

                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(guide.reflectionQuestions, id: \.self) { question in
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
                            .padding(.bottom, 6)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .zineCard()

                    // Optional "Narrow it down" 3-band vibe funnel for decision paralysis
                    if showVibeHelper {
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
                                    let copy = guide.vibeCopy(for: band)
                                    let isSelected = activeBand == band
                                    let bandTint = ZineTheme.bandColor(band)

                                    Button {
                                        HapticEngine.bandSnap(enabled: appState.hapticsEnabled)
                                        selectedBand = band
                                        if let existing = currentValue, band.contains(existing) {
                                            // Keep fine-tuned value inside this band
                                        } else {
                                            scores[slot] = band.defaultScore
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

                    // Live readout + concrete per-number example anchor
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
                            currentValue.map { guide.anchor(for: $0) }
                                ?? "Drag your finger across the 1–10 tiles below—each number shows a real example so you never have to guess."
                        )
                        .font(.body.weight(currentValue != nil ? .medium : .regular))
                        .foregroundStyle(currentValue != nil ? ZineTheme.ink : ZineTheme.secondaryInk)
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                        GesturalScoreTrack(
                            value: currentValue,
                            highlightedBand: activeBand,
                            hapticsEnabled: appState.hapticsEnabled,
                            slotName: guide.name
                        ) { newValue in
                            scores[slot] = newValue
                            selectedBand = VibeBand.band(for: newValue)
                            persistDraftNow()
                        }
                    }
                    .padding(16)
                    .zineCard()
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 20)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 60)
                    .onEnded { value in
                        // Swipe left/right only when clearly horizontal (won't interfere with score scrubber)
                        guard abs(value.translation.width) > 90,
                              abs(value.translation.height) < 55 else { return }
                        if value.translation.width < 0, scores[slot] != nil {
                            goNext(from: slot)
                        } else if value.translation.width > 0, let prev = slot.previous {
                            jumpTo(slot: prev)
                        }
                    }
            )

            // Bottom step navigation bar
            HStack(spacing: 12) {
                Button {
                    if let prev = slot.previous {
                        jumpTo(slot: prev)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.left")
                        Text("Back")
                    }
                    .font(.headline.weight(.semibold))
                    .frame(minWidth: 92, minHeight: 50)
                    .foregroundStyle(slot.previous == nil ? ZineTheme.secondaryInk.opacity(0.4) : ZineTheme.cobalt)
                    .background(ZineTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(slot.previous == nil ? ZineTheme.border : ZineTheme.cobalt, lineWidth: 1.5)
                    )
                }
                .buttonStyle(.plain)
                .disabled(slot.previous == nil)

                Button {
                    goNext(from: slot)
                } label: {
                    HStack(spacing: 8) {
                        Text(nextButtonTitle(for: slot))
                            .font(.headline.weight(.bold))
                        Image(systemName: slot == .e ? "checkmark.seal.fill" : "arrow.right")
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .foregroundStyle(scores[slot] == nil ? ZineTheme.secondaryInk : .white)
                    .background(scores[slot] == nil ? ZineTheme.cardMuted : ZineTheme.coralSolid)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(scores[slot] == nil ? ZineTheme.border : Color.clear, lineWidth: 1.25)
                    )
                }
                .buttonStyle(.plain)
                .disabled(scores[slot] == nil)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 14)
            .background(ZineTheme.paper)
            .overlay(alignment: .top) {
                Rectangle().fill(ZineTheme.border).frame(height: 1)
            }
        }
    }

    private func nextButtonTitle(for slot: CawpileSlot) -> String {
        if scores[slot] == nil {
            return "Pick a score to continue"
        }
        if let next = slot.next {
            return "Next: \(CawpileGuide.slotName(for: next, variant: variant))"
        }
        let allComplete = CawpileSlot.allCases.allSatisfy { scores[$0] != nil }
        return allComplete ? "See Final Rating" : "Finish remaining letters"
    }

    private func jumpTo(slot: CawpileSlot) {
        HapticEngine.stepTick(enabled: appState.hapticsEnabled)
        selectedBand = scores[slot].map { VibeBand.band(for: $0) }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
            step = .slot(slot)
        }
        persistDraftNow()
    }

    private func goNext(from slot: CawpileSlot) {
        if let next = slot.next {
            jumpTo(slot: next)
        } else if CawpileSlot.allCases.allSatisfy({ scores[$0] != nil }) {
            HapticEngine.stampPress(enabled: appState.hapticsEnabled)
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                step = .reveal
            }
        } else if let missing = CawpileSlot.allCases.first(where: { scores[$0] == nil }) {
            jumpTo(slot: missing)
        }
    }

    private func persistDraftNow() {
        let slotToSave = activeSlot ?? .e
        appState.saveDraft(for: item, variant: variant, scores: scores, currentSlot: slotToSave)
    }
}
