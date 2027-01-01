import SwiftUI

struct AddMediaItemSheet: View {
    @Bindable var appState: AppState
    let module: any RatingModulePlugin
    let onAdded: (MediaItem, Bool) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var creator = ""
    @State private var detail = ""

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("\(module.itemNounSingular.capitalized) title", text: $title)
                    TextField(module.creatorLabel, text: $creator)
                    TextField(detailPlaceholder, text: $detail)
                } header: {
                    Text("New \(module.itemNounSingular.capitalized)")
                } footer: {
                    Text("Saved locally on this device. You can separate multiple details with commas.")
                }

                Section {
                    Button {
                        let created = appState.addLocalItem(
                            to: module.id,
                            title: title,
                            subtitle: creator,
                            detail: detail
                        )
                        HapticEngine.savedSuccess(enabled: appState.hapticsEnabled)
                        dismiss()
                        onAdded(created, true)
                    } label: {
                        HStack {
                            Image(systemName: "seal.fill")
                            Text("Add & Rate Now")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(!canSave)
                    .foregroundStyle(canSave ? ZineTheme.coral : ZineTheme.secondaryInk)

                    Button {
                        let created = appState.addLocalItem(
                            to: module.id,
                            title: title,
                            subtitle: creator,
                            detail: detail
                        )
                        HapticEngine.stampPress(enabled: appState.hapticsEnabled)
                        dismiss()
                        onAdded(created, false)
                    } label: {
                        Text("Add to Queue")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(!canSave)
                    .foregroundStyle(canSave ? ZineTheme.cobalt : ZineTheme.secondaryInk)
                }
            }
            .scrollContentBackground(.hidden)
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("Add \(module.itemNounSingular.capitalized)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(ZineTheme.cobalt)
                }
            }
        }
    }

    private var detailPlaceholder: String {
        switch module.id {
        case MoviesModulePlugin.moduleID:
            return "Optional (e.g. 2026, 118 min)"
        case VideoGamesModulePlugin.moduleID:
            return "Optional (e.g. 24 hr, PC)"
        default:
            return "Optional details"
        }
    }
}
