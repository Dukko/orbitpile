import SwiftUI

enum ServerAuthInputMode: String, CaseIterable, Identifiable {
    case apiKey = "API Key"
    case login = "Username & Password"

    var id: String { rawValue }
}

struct ServerSettingsView: View {
    @Bindable var appState: AppState

    @State private var serverURLText = ""
    @State private var authInputMode: ServerAuthInputMode = .apiKey
    @State private var apiKeyText = ""
    @State private var usernameText = ""
    @State private var passwordText = ""
    @State private var isConnecting = false
    @State private var errorMessage: String?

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

                Section("Current Library") {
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

                Section {
                    Toggle("Haptic Detents", isOn: $appState.hapticsEnabled)
                    Toggle("Show “Narrow it down” helper first", isOn: $appState.showVibeHelperByDefault)
                } header: {
                    Text("Comfort & Pacing")
                } footer: {
                    Text("OrbitPILE follows iOS Dynamic Type and Reduce Motion settings automatically.")
                }

                Section("About CAWPILE") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Each book is scored from 1 to 10 across seven categories. Fiction uses Characters, Atmosphere, Writing, Plot, Intrigue, Logic, and Enjoyment. Non-fiction uses Credibility, Authenticity, Writing, Personal impact, Intrigue, Logic, and Enjoyment.")
                            .font(.footnote)
                            .foregroundStyle(ZineTheme.secondaryInk)
                        Text("Matches BookOrbit's exact native formula: score = mean rounded to 1 decimal; stars = rounded score halved (0.5–5.0).")
                            .font(.footnote)
                            .foregroundStyle(ZineTheme.secondaryInk)
                    }
                    .padding(.vertical, 2)
                }
            }
            .scrollContentBackground(.hidden)
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("Server")
            .onAppear {
                if serverURLText.isEmpty, case .live(let info) = appState.connectionMode {
                    serverURLText = info.baseURLString
                }
            }
        }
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

    private func connect() async {
        isConnecting = true
        errorMessage = nil
        defer { isConnecting = false }

        do {
            switch authInputMode {
            case .apiKey:
                try await appState.connectWithAPIKey(rawURL: serverURLText, apiKey: apiKeyText)
                apiKeyText = ""
            case .login:
                try await appState.connectWithLogin(
                    rawURL: serverURLText,
                    username: usernameText,
                    password: passwordText
                )
                passwordText = ""
            }
            HapticEngine.savedSuccess(enabled: appState.hapticsEnabled)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
