import SwiftUI

struct BookRatingDetailSheet: View {
    @Bindable var appState: AppState
    let item: ReadingHistoryItem
    @Environment(\.dismiss) private var dismiss

    @State private var confirmDelete = false
    @State private var isDeleting = false
    @State private var errorText: String?

    private var currentItem: ReadingHistoryItem {
        appState.items.first(where: { $0.id == item.id }) ?? item
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top, spacing: 14) {
                        BookCoverView(item: currentItem, client: appState.liveClient, width: 72, height: 106, cornerRadius: 9)

                        VStack(alignment: .leading, spacing: 6) {
                            Text(currentItem.displayTitle)
                                .font(.title3.weight(.heavy))
                                .foregroundStyle(ZineTheme.ink)
                            Text(currentItem.displayAuthor)
                                .font(.subheadline)
                                .foregroundStyle(ZineTheme.secondaryInk)
                            if let cawpile = currentItem.cawpile {
                                HStack(spacing: 8) {
                                    Text("\(CawpileEngine.formattedScore(cawpile.score)) / 10")
                                        .font(.headline.weight(.heavy))
                                        .monospacedDigit()
                                        .foregroundStyle(ZineTheme.cobalt)
                                    Text(cawpile.variant.displayName)
                                        .font(.caption.weight(.bold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .foregroundStyle(ZineTheme.cobalt)
                                        .background(ZineTheme.cobaltTint)
                                        .clipShape(Capsule())
                                }
                            }
                            if let stars = currentItem.effectiveStars {
                                StarRatingView(stars: stars, size: .subheadline)
                            }
                        }
                    }

                    if let errorText {
                        Text(errorText)
                            .font(.footnote)
                            .foregroundStyle(ZineTheme.coral)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(ZineTheme.coralTint)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }

                    if let cawpile = currentItem.cawpile {
                        VStack(spacing: 8) {
                            ForEach(CawpileSlot.allCases) { slot in
                                let score = cawpile.scores[slot]
                                let name = CawpileGuide.slotName(for: slot, variant: cawpile.variant)
                                HStack(spacing: 10) {
                                    Text(slot.letter)
                                        .font(.caption.weight(.heavy))
                                        .frame(width: 28, height: 28)
                                        .foregroundStyle(.white)
                                        .background(ZineTheme.scoreColor(score))
                                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                                    Text(name)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(ZineTheme.ink)

                                    Spacer()

                                    Text("\(score)")
                                        .font(.headline.weight(.heavy))
                                        .monospacedDigit()
                                        .foregroundStyle(ZineTheme.ink)
                                    Text("/ 10")
                                        .font(.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(ZineTheme.secondaryInk)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .zineCard()
                            }
                        }
                    } else {
                        Text("This book doesn't have a CAWPILE breakdown yet. Break it down step by step whenever you're ready.")
                            .font(.subheadline)
                            .foregroundStyle(ZineTheme.secondaryInk)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .zineCard()
                    }

                    Button {
                        let target = currentItem
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            appState.startRating(target)
                        }
                    } label: {
                        Text(currentItem.hasCawpile ? "Re-rate with CAWPILE" : "Rate with CAWPILE")
                            .font(.headline.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .foregroundStyle(.white)
                            .background(ZineTheme.coralSolid)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    if currentItem.hasCawpile {
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            HStack {
                                if isDeleting { ProgressView().tint(ZineTheme.coral) }
                                Text("Remove CAWPILE Breakdown")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .disabled(isDeleting)
                    }
                }
                .padding(18)
            }
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("Book Rating")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .confirmationDialog(
                "Remove CAWPILE breakdown?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Remove CAWPILE", role: .destructive) {
                    Task {
                        isDeleting = true
                        defer { isDeleting = false }
                        do {
                            try await appState.removeCawpile(for: currentItem)
                            dismiss()
                        } catch {
                            errorText = error.localizedDescription
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("BookOrbit keeps the existing star rating when you remove the 7-letter breakdown.")
            }
        }
    }
}
