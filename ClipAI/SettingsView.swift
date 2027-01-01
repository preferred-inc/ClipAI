import SwiftUI

struct SettingsView: View {
    @AppStorage(ChatProvider.selectionKey) private var provider = ChatProvider.anthropic
    @AppStorage(SystemPromptSettings.enabledKey) private var systemPromptEnabled = false
    @AppStorage(SystemPromptSettings.textKey) private var systemPrompt = ""
    @AppStorage(HistorySettings.retentionDaysKey) private var retentionDays = 0

    var body: some View {
        Form {
            Section {
                Picker("送信先", selection: $provider) {
                    ForEach(ChatProvider.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                ProviderSettings(provider: provider)
                    .id(provider)
            } footer: {
                Text("送信時に入力内容と有効なシステムプロンプトを \(provider.endpoint.host ?? "") に送ります。")
                    .font(.caption)
            }

            Section {
                Toggle("システムプロンプトを使う", isOn: $systemPromptEnabled)
                TextEditor(text: $systemPrompt)
                    .font(.system(size: 12))
                    .frame(height: 70)
                    .disabled(!systemPromptEnabled)
                    .opacity(systemPromptEnabled ? 1 : 0.5)
                HStack {
                    Text("プリセット")
                        .foregroundStyle(.secondary)
                    ForEach(SystemPromptSettings.presets) { preset in
                        Button(preset.label) {
                            systemPrompt = preset.text
                            systemPromptEnabled = true
                        }
                    }
                }
            } header: {
                Text("System Prompt")
            }

            Section("History") {
                Picker("保存期間", selection: $retentionDays) {
                    ForEach(HistorySettings.retentionOptions, id: \.days) { option in
                        Text(option.label).tag(option.days)
                    }
                }
                .onChange(of: retentionDays) { _ in
                    HistoryStore.shared.applyRetention()
                }
            }

            Section {
                HStack {
                    Text("Global Shortcut")
                    Spacer()
                    HStack(spacing: 4) {
                        KeyCap("⌘")
                        KeyCap("⌥")
                        KeyCap(".")
                    }
                }

                LabeledContent("Version") {
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("About")
            }
        }
        .formStyle(.grouped)
        .frame(width: 440, height: 560)
    }
}

private struct ProviderSettings: View {
    let provider: ChatProvider
    @AppStorage private var apiKey: String
    @AppStorage private var model: String

    init(provider: ChatProvider) {
        self.provider = provider
        _apiKey = AppStorage(wrappedValue: "", provider.keySetting)
        _model = AppStorage(wrappedValue: provider.models[0], provider.modelSetting)
    }

    private func modelLabel(_ id: String) -> String {
        switch id {
        case ClaudeRequest.defaultModel: return "Sonnet 4 — fast & balanced"
        case "claude-opus-4-20250514": return "Opus 4 — most capable"
        case "claude-haiku-4-5-20251001": return "Haiku 4.5 — fastest"
        default: return id
        }
    }

    var body: some View {
        SecureField("\(provider.rawValue) API Key", text: $apiKey)
            .textFieldStyle(.roundedBorder)
        Picker("Model", selection: $model) {
            ForEach(provider.models, id: \.self) { id in
                Text(modelLabel(id)).tag(id)
            }
        }
        if provider == .anthropic {
            Link("console.anthropic.com でキーを取得",
                 destination: URL(string: "https://console.anthropic.com/settings/keys")!)
                .font(.caption)
        }
    }
}

private struct KeyCap: View {
    let label: String
    init(_ label: String) { self.label = label }

    var body: some View {
        Text(label)
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(.quaternary)
            .clipShape(RoundedRectangle(cornerRadius: 5))
    }
}
