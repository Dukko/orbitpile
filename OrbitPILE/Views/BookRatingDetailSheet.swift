import SwiftUI

struct MediaRatingDetailContent: View {
    @Bindable var appState: AppState
    let item: MediaItem
    var onDismiss: (() -> Void)? = nil

    @State private var confirmDelete = false
    @State private var isDeleting = false
    @State private var errorText: String?

    private var currentItem: MediaItem {
        appState.items(for: item.moduleID).first(where: { $0.id == item.id }) ?? item
    }

    private var module: any RatingModulePlugin {
        appState.module(for: currentItem.moduleID) ?? appState.activeModule
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 14) {
                    MediaCoverView(item: currentItem, client: appState.liveClient, width: 78, height: 114, cornerRadius: 9)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(currentItem.displayTitle)
                            .font(.title3.weight(.heavy))
                            .foregroundStyle(ZineTheme.ink)
                        Text(currentItem.displaySubtitle)
                            .font(.subheadline)
                            .foregroundStyle(ZineTheme.secondaryInk)
                        if let finished = currentItem.finishedLabel {
                            Text("\(currentItem.activityVerb) \(finished)")
                                .font(.caption)
                                .foregroundStyle(ZineTheme.secondaryInk)
                        }
                        if let rating = currentItem.rating {
                            HStack(spacing: 8) {
                                Text("\(RatingEngine.formattedScore(rating.score)) / 10")
                                    .font(.headline.weight(.heavy))
                                    .monospacedDigit()
                                    .foregroundStyle(ZineTheme.cobalt)
                                Text(module.variant(for: rating.variantID).displayName)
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

                if let rating = currentItem.rating {
                    let criteria = module.criteria(for: rating.variantID)
                    VStack(spacing: 8) {
                        ForEach(criteria) { criterion in
                            let score = rating.scores[criterion.id] ?? 0
                            HStack(spacing: 10) {
                                Text(criterion.code)
                                    .font(.caption.weight(.heavy))
                                    .frame(width: 28, height: 28)
                                    .foregroundStyle(.white)
                                    .background(ZineTheme.scoreColor(score))
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                                Text(criterion.name)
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
                    Text("This \(module.itemNounSingular) doesn't have a \(module.systemName) breakdown yet. Rate it step by step whenever you're ready.")
                        .font(.subheadline)
                        .foregroundStyle(ZineTheme.secondaryInk)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .zineCard()
                }

                Button {
                    let target = currentItem
                    if let onDismiss {
                        onDismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            appState.startRating(target)
                        }
                    } else {
                        appState.startRating(target)
                    }
                } label: {
                    Text(currentItem.hasStructuredRating ? "Re-rate with \(module.systemName)" : "Rate with \(module.systemName)")
                        .font(.headline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .foregroundStyle(.white)
                        .background(ZineTheme.coralSolid)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                if currentItem.hasStructuredRating {
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        HStack {
                            if isDeleting { ProgressView().tint(ZineTheme.coral) }
                            Text("Remove \(module.systemName) Breakdown")
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .disabled(isDeleting)
                }
            }
            .padding(22)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .background(ZineTheme.paper)
        .confirmationDialog(
            "Remove \(module.systemName) breakdown?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Remove \(module.systemName)", role: .destructive) {
                Task {
                    isDeleting = true
                    defer { isDeleting = false }
                    do {
                        try await appState.removeRating(for: currentItem)
                        onDismiss?()
                    } catch {
                        errorText = error.localizedDescription
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if module.id == BooksModulePlugin.moduleID {
                Text("BookOrbit keeps the existing star rating when you remove the 7-letter breakdown.")
            } else if currentItem.refractID != nil && appState.isRefractConnected {
                Text("This removes your rating from Refract and clears the local 7-letter breakdown.")
            } else {
                Text("This clears the saved breakdown and moves the \(module.itemNounSingular) back to Unrated.")
            }
        }
    }
}

struct BookRatingDetailSheet: View {
    @Bindable var appState: AppState
    let item: MediaItem
    @Environment(\.dismiss) private var dismiss

    private var module: any RatingModulePlugin {
        appState.module(for: item.moduleID) ?? appState.activeModule
    }

    var body: some View {
        NavigationStack {
            MediaRatingDetailContent(appState: appState, item: item) {
                dismiss()
            }
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("\(module.itemNounSingular.capitalized) Rating")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}
