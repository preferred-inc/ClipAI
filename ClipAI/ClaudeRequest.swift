import Foundation

/// Messages API に送るリクエストを組み立てる（ネットワークに触れない純粋な処理）。
enum ClaudeRequest {
    static let defaultModel = "claude-sonnet-4-20250514"
    static let maxTokens = 4096

    static func body(prompt: String, model: String, systemPrompt: String?) -> [String: Any] {
        var body: [String: Any] = [
            "model": model,
            "max_tokens": maxTokens,
            "stream": true,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]
        if let system = systemPrompt?.trimmingCharacters(in: .whitespacesAndNewlines), !system.isEmpty {
            body["system"] = system
        }
        return body
    }

    /// 設定（UserDefaults）から有効なシステムプロンプトを返す。無効・空なら nil。
    static func systemPrompt(from defaults: UserDefaults = .standard) -> String? {
        guard defaults.bool(forKey: SystemPromptSettings.enabledKey) else { return nil }
        let text = defaults.string(forKey: SystemPromptSettings.textKey) ?? ""
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
    }
}

enum SystemPromptSettings {
    static let enabledKey = "system_prompt_enabled"
    static let textKey = "system_prompt"

    struct Preset: Identifiable {
        let id: String
        let label: String
        let text: String
    }

    static let presets: [Preset] = [
        Preset(id: "translate", label: "翻訳",
               text: "入力されたテキストを翻訳してください。日本語なら英語に、それ以外なら日本語に訳し、訳文だけを返してください。"),
        Preset(id: "code", label: "コード解説",
               text: "入力されたコードが何をしているかを、要点から順に日本語で簡潔に説明してください。問題点があれば最後に挙げてください。"),
        Preset(id: "summary", label: "要約",
               text: "入力されたテキストを日本語で3行以内に要約してください。"),
    ]
}

enum ChatProvider: String, CaseIterable {
    case anthropic = "Anthropic"
    case openAI = "OpenAI"
    case gemini = "Google Gemini"
    case deftrouter = "Deftrouter"

    static let selectionKey = "chat_provider"

    var endpoint: URL {
        switch self {
        case .anthropic: return URL(string: "https://api.anthropic.com/v1/messages")!
        case .openAI: return URL(string: "https://api.openai.com/v1/chat/completions")!
        case .gemini: return URL(string: "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions")!
        case .deftrouter: return URL(string: "https://api.deftrouter.com/v1/chat/completions")!
        }
    }

    private var prefix: String {
        switch self {
        case .anthropic: return "claude"
        case .openAI: return "openai"
        case .gemini: return "gemini"
        case .deftrouter: return "deftrouter"
        }
    }

    var keySetting: String { "\(prefix)_api_key" }
    var modelSetting: String { "\(prefix)_model" }

    var models: [String] {
        switch self {
        case .anthropic: return [ClaudeRequest.defaultModel, "claude-opus-4-20250514", "claude-haiku-4-5-20251001"]
        case .openAI: return ["gpt-5.4-mini", "gpt-5.4-nano"]
        case .gemini: return ["gemini-4-neon", "gemini-3.5-flash-lite"]
        case .deftrouter: return ["openai-gpt-5-4-mini", "google-gemini-4-neon"]
        }
    }

    func request(prompt: String, defaults: UserDefaults = .standard) throws -> URLRequest {
        // パネルを開いた後で送信先を変更した場合、古いパネルからは送信しない。
        let selected = defaults.string(forKey: Self.selectionKey) ?? Self.anthropic.rawValue
        guard selected == rawValue else { throw ChatError.changedProvider }
        let key = defaults.string(forKey: keySetting)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !key.isEmpty else { throw ChatError.missingKey(rawValue) }
        let model = defaults.string(forKey: modelSetting) ?? models[0]
        let system = ClaudeRequest.systemPrompt(from: defaults)
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any]
        if self == .anthropic {
            request.setValue(key, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
            body = ClaudeRequest.body(prompt: prompt, model: model, systemPrompt: system)
        } else {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            var messages = [[String: String]]()
            if let system { messages.append(["role": "system", "content": system]) }
            messages.append(["role": "user", "content": prompt])
            let limit = self == .gemini ? "max_tokens" : "max_completion_tokens"
            body = ["model": model, "stream": true, "messages": messages, limit: ClaudeRequest.maxTokens]
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    enum Event: Equatable {
        case text(String)
        case done
    }

    func event(_ line: String) throws -> Event? {
        guard line.hasPrefix("data:") else { return nil }
        let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
        if payload == "[DONE]" { return .done }
        guard let json = try JSONSerialization.jsonObject(with: Data(payload.utf8)) as? [String: Any],
              json["error"] == nil else { throw ChatError.invalidResponse }
        if self == .anthropic {
            let type = json["type"] as? String
            if type == "message_stop" { return .done }
            guard type == "content_block_delta", let delta = json["delta"] as? [String: Any],
                  let value = delta["text"] as? String else { return nil }
            return .text(value)
        }
        guard let choices = json["choices"] as? [[String: Any]], let choice = choices.first,
              let delta = choice["delta"] as? [String: Any],
              let value = delta["content"] as? String else { return nil }
        return .text(value)
    }
}

enum ChatError: LocalizedError {
    case missingKey(String)
    case changedProvider
    case invalidResponse
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .missingKey(let name): return "\(name) の API Key 未設定 → メニューバー ✦ → Settings"
        case .changedProvider: return "送信先が変わりました。設定を確認し、パネルを開き直してください。"
        case .invalidResponse: return "回答を最後まで取得できませんでした。"
        case .http(let status): return "API エラー (HTTP \(status))"
        }
    }
}
