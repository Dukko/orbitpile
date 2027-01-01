import SwiftUI

struct ModuleSwitcherBar: View {
    @Bindable var appState: AppState

    var body: some View {
        if appState.enabledModules.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(appState.enabledModules, id: \.id) { plugin in
                        let isSelected = appState.activeModuleID == plugin.id
                        let count = appState.queueCount(for: plugin.id)

                        Button {
                            guard !isSelected else { return }
                            HapticEngine.stepTick(enabled: appState.hapticsEnabled)
                            appState.selectModule(plugin.id)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: plugin.sfSymbol)
                                    .font(.caption.weight(.bold))
                                Text(plugin.shortName)
                                    .font(.subheadline.weight(.bold))
                                if count > 0 {
                                    Text("\(count)")
                                        .font(.caption2.weight(.heavy))
                                        .monospacedDigit()
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .foregroundStyle(isSelected ? ZineTheme.cobalt : .white)
                                        .background(isSelected ? .white.opacity(0.92) : ZineTheme.coralSolid)
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .foregroundStyle(isSelected ? .white : ZineTheme.cobalt)
                            .background(isSelected ? ZineTheme.cobaltSolid : ZineTheme.card)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(isSelected ? ZineTheme.cobaltSolid : ZineTheme.border, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                        .accessibilityLabel("\(plugin.displayName), \(count) waiting to rate")
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}
