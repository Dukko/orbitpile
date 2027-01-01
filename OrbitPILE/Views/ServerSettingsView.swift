import SwiftUI

enum ServerAuthInputMode: String, CaseIterable, Identifiable {
    case apiKey = "API Key"
    case login = "Username & Password"

    var id: String { rawValue }
}

struct ServerSettingsView: View {
    @Bindable var appState: AppState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var serverURLText = ""
    @State private var authInputMode: ServerAuthInputMode = .apiKey
    @State private var apiKeyText = ""
    @State private var usernameText = ""
    @State private var passwordText = ""
    @State private var isConnecting = false
    @State private var errorMessage: String?
    @State private var refractApiKeyText = ""
    @State private var isConnectingRefract = false
    @State private var refractFormError: String?

    private var showsRefractSection: Bool {
        appState.isModuleEnabled(MoviesModulePlugin.moduleID)
            || appState.isModuleEnabled(VideoGamesModulePlugin.moduleID)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let banner = appState.statusBanner {
                    Section {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(ZineTheme.teal)
                            Text(banner)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(ZineTheme.ink)
                        }
                    }
                }

                Section {
                    ForEach(appState.modules, id: \.id) { plugin in
                        moduleToggleRow(for: plugin)
                    }
                } header: {
                    Text("Modules")
                } footer: {
                    Text("Turn off any module you don't use to keep the app focused. Keep at least one module active.")
                }

                if appState.isModuleEnabled(BooksModulePlugin.moduleID) {
                    Section("Books Library") {
                        switch appState.connectionMode {
                        case .demo:
                            LabeledContent("Mode", value: "Demo Library")
                            LabeledContent("Books loaded", value: "\(appState.items.count)")
                            Button("Reset Demo Books & Draft") {
                                appState.resetDemoLibrary()
                            }
                            .foregroundStyle(ZineTheme.cobalt)
                        case .live(let info):
                            LabeledContent("Mode", value: "Live BookOrbit")
                            LabeledContent("Server", value: info.baseURLString)
                            LabeledContent("Auth", value: info.authKind == .apiKey ? "API Key" : (info.username ?? "Account"))
                            if let version = info.serverVersion {
                                LabeledContent("Version", value: version)
                            }
                            HStack {
                                Text("CAWPILE API")
                                Spacer()
                                Label(
                                    info.supportsCawpile ? "Supported" : "Missing",
                                    systemImage: info.supportsCawpile ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                                )
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(info.supportsCawpile ? ZineTheme.teal : ZineTheme.coral)
                            }
                            if let syncedAt = appState.bookOrbitLastSyncedAt {
                                LabeledContent("Last synced", value: syncedAt.formatted(date: .omitted, time: .shortened))
                            }
                            Button("Refresh Books") {
                                Task { await appState.loadBooks(force: true) }
                            }
                            .foregroundStyle(ZineTheme.cobalt)
                            Button("Disconnect & Use Demo Library", role: .destructive) {
                                appState.disconnectToDemo()
                            }
                        }
                    }

                    Section {
                        TextField("https://books.example.com", text: $serverURLText)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        Picker("Sign-in method", selection: $authInputMode) {
                            ForEach(ServerAuthInputMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }

                        if authInputMode == .apiKey {
                            SecureField("BookOrbit API Key", text: $apiKeyText)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        } else {
                            TextField("Username", text: $usernameText)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            SecureField("Password", text: $passwordText)
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.footnote)
                                .foregroundStyle(ZineTheme.coral)
                        }

                        if let notice = appState.bookOrbitStatusMessage {
                            inlineSuccessBanner(notice)
                        }

                        Button {
                            Task { await connect() }
                        } label: {
                            HStack {
                                if isConnecting {
                                    ProgressView()
                                } else {
                                    Image(systemName: "link")
                                }
                                Text("Test & Connect")
                                    .fontWeight(.bold)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .disabled(isConnecting || !canSubmit)
                    } header: {
                        Text("Connect to BookOrbit")
                    } footer: {
                        Text("When using an API key, create one with Read & Write access in BookOrbit so OrbitPILE can save your CAWPILE scores. Credentials stay in your iOS Keychain.")
                    }
                }

                if showsRefractSection {
                    refractSection
                }

                ForEach(appState.enabledModules.filter { $0.id != BooksModulePlugin.moduleID }, id: \.id) { plugin in
                    Section {
                        let isLive = appState.isRefractModule(plugin.id)
                        LabeledContent("Mode", value: isLive ? "Refract Live" : "Local Library")
                        LabeledContent(
                            "\(plugin.itemNounPlural.capitalized) loaded",
                            value: "\(appState.items(for: plugin.id).count)"
                        )
                        if isLive {
                            Button("Refresh from Refract") {
                                Task { await appState.loadRefractModules(force: true) }
                            }
                            .foregroundStyle(ZineTheme.cobalt)
                        } else {
                            Button("Reset Sample \(plugin.displayName)") {
                                appState.resetLocalModule(plugin.id)
                            }
                            .foregroundStyle(ZineTheme.cobalt)
                        }
                    } header: {
                        Text("\(plugin.displayName) Library")
                    } footer: {
                        if appState.isRefractModule(plugin.id) {
                            Text("Ratings sync to Refract as 1 to 10 (half stars). The 7-letter CAWPILE breakdown is saved locally on this device.")
                        } else if !plugin.plannedServiceNames.isEmpty {
                            let futureNames = plugin.plannedServiceNames.filter { $0 != "Refract" }
                            Text("Stored locally for now. Connect Refract above for live sync, or watch for future connectors: \(futureNames.joined(separator: ", ")).")
                        }
                    }
                }

                Section {
                    Toggle("Haptic Detents", isOn: $appState.hapticsEnabled)
                    Toggle("Show “Narrow it down” helper first", isOn: $appState.showVibeHelperByDefault)
                } header: {
                    Text("Comfort & Pacing")
                } footer: {
                    Text("OrbitPILE follows iOS Dynamic Type and Reduce Motion settings automatically.")
                }

                Section("About Active Rubrics") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(appState.enabledModules, id: \.id) { plugin in
                            let steps = plugin.defaultVariant.criteria.count
                            Text("\(plugin.displayName) (\(plugin.systemName), \(steps) steps): \(plugin.tagline)")
                                .font(.footnote)
                                .foregroundStyle(ZineTheme.secondaryInk)
                        }
                        Text("Every module uses the same rounding formula: mean rounded to 1 decimal; stars rounded to the nearest half star (0.5 to 5.0).")
                            .font(.footnote)
                            .foregroundStyle(ZineTheme.secondaryInk)
                    }
                    .padding(.vertical, 2)
                }
            }
            .scrollContentBackground(.hidden)
            .frame(maxWidth: horizontalSizeClass == .regular ? 760 : .infinity)
            .frame(maxWidth: .infinity)
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("Settings")
            .onAppear {
                if serverURLText.isEmpty, case .live(let info) = appState.connectionMode {
                    serverURLText = info.baseURLString
                }
            }
        }
    }

    private func moduleToggleRow(for plugin: any RatingModulePlugin) -> some View {
        let isEnabled = appState.isModuleEnabled(plugin.id)
        let lockedOn = isEnabled && !appState.canDisableModule(plugin.id)
        let steps = plugin.defaultVariant.criteria.count

        return Toggle(
            isOn: Binding(
                get: { appState.isModuleEnabled(plugin.id) },
                set: { newValue in
                    _ = appState.setModuleEnabled(plugin.id, enabled: newValue)
                }
            )
        ) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(isEnabled ? ZineTheme.cobaltSolid : ZineTheme.cardMuted)
                        .frame(width: 34, height: 34)
                    Image(systemName: plugin.sfSymbol)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(isEnabled ? .white : ZineTheme.secondaryInk)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(plugin.displayName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(ZineTheme.ink)
                    Text("\(plugin.systemName) · \(steps) steps")
                        .font(.caption)
                        .foregroundStyle(ZineTheme.secondaryInk)
                }
            }
        }
        .disabled(lockedOn)
        .tint(ZineTheme.cobalt)
    }

    private var canSubmit: Bool {
        guard !serverURLText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        switch authInputMode {
        case .apiKey:
            return !apiKeyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .login:
            return !usernameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !passwordText.isEmpty
        }
    }

    @ViewBuilder
    private func inlineSuccessBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(ZineTheme.teal)
            Text(message)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(ZineTheme.teal)
        }
        .padding(.vertical, 2)
    }

    private var refractSection: some View {
        Section {
            if let info = appState.refractConnection {
                if let notice = appState.refractStatusMessage {
                    inlineSuccessBanner(notice)
                }
                LabeledContent("Mode", value: "Refract Live")
                LabeledContent("Account", value: info.accountLabel)
                HStack {
                    Text("Ratings Write")
                    Spacer()
                    Label(
                        info.canWriteRatings ? "Ready" : "Missing ratings:write",
                        systemImage: info.canWriteRatings ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(info.canWriteRatings ? ZineTheme.teal : ZineTheme.coral)
                }
                if let syncedAt = appState.refractLastSyncedAt {
                    LabeledContent("Last synced", value: syncedAt.formatted(date: .omitted, time: .shortened))
                }
                Button("Refresh Movies & Games") {
                    Task { await appState.loadRefractModules(force: true) }
                }
                .foregroundStyle(ZineTheme.cobalt)
                Button("Disconnect & Use Local Library", role: .destructive) {
                    appState.disconnectRefract()
                }
            } else {
                SecureField("Refract Personal Key (rfk_...)", text: $refractApiKeyText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                if let refractFormError {
                    Text(refractFormError)
                        .font(.footnote)
                        .foregroundStyle(ZineTheme.coral)
                }

                if let notice = appState.refractStatusMessage {
                    inlineSuccessBanner(notice)
                }

                Button {
                    Task { await connectRefract() }
                } label: {
                    HStack {
                        if isConnectingRefract {
                            ProgressView()
                        } else {
                            Image(systemName: "link")
                        }
                        Text("Test & Connect Refract")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                }
                .disabled(isConnectingRefract || refractApiKeyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        } header: {
            Text("Connect to Refract (Movies & Games)")
        } footer: {
            Text("Create a personal key in Refract under Integrations -> Access and connected apps with library:read, history:read, ratings:read, and ratings:write. Stored in iOS Keychain.")
        }
    }

    private func connectRefract() async {
        isConnectingRefract = true
        refractFormError = nil
        appState.refractStatusMessage = nil
        defer { isConnectingRefract = false }

        do {
            try await appState.connectRefract(apiKey: refractApiKeyText)
            refractApiKeyText = ""
        } catch {
            refractFormError = error.localizedDescription
        }
    }

    private func connect() async {
        isConnecting = true
        errorMessage = nil
        appState.bookOrbitStatusMessage = nil
        defer { isConnecting = false }

        do {
            switch authInputMode {
            case .apiKey:
                try await appState.connectWithAPIKey(rawURL: serverURLText, apiKey: apiKeyText)
                apiKeyText = ""
            case .login:
                try await appState.connectWithLogin(rawURL: serverURLText, username: usernameText, password: passwordText)
                passwordText = ""
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
