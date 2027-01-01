import XCTest

final class ClaudeRequestTests: XCTestCase {
    private let suiteName = "ClipAITests.ClaudeRequest"

    func testBodyWithoutSystemPrompt() {
        let body = ClaudeRequest.body(prompt: "hi", model: "m", systemPrompt: nil)
        XCTAssertEqual(body["model"] as? String, "m")
        XCTAssertEqual(body["stream"] as? Bool, true)
        XCTAssertNil(body["system"])
        let messages = body["messages"] as? [[String: String]]
        XCTAssertEqual(messages?.first?["content"], "hi")
    }

    func testBodyIncludesTrimmedSystemPrompt() {
        let body = ClaudeRequest.body(prompt: "hi", model: "m", systemPrompt: "  要約して\n")
        XCTAssertEqual(body["system"] as? String, "要約して")
    }

    func testBlankSystemPromptIsOmitted() {
        let body = ClaudeRequest.body(prompt: "hi", model: "m", systemPrompt: "   ")
        XCTAssertNil(body["system"])
    }

    func testSystemPromptSettingRespectsToggle() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set("翻訳して", forKey: SystemPromptSettings.textKey)
        defaults.set(false, forKey: SystemPromptSettings.enabledKey)
        XCTAssertNil(ClaudeRequest.systemPrompt(from: defaults))

        defaults.set(true, forKey: SystemPromptSettings.enabledKey)
        XCTAssertEqual(ClaudeRequest.systemPrompt(from: defaults), "翻訳して")

        defaults.set(" ", forKey: SystemPromptSettings.textKey)
        XCTAssertNil(ClaudeRequest.systemPrompt(from: defaults))
    }

    func testPresetsAreNonEmpty() {
        XCTAssertFalse(SystemPromptSettings.presets.isEmpty)
        XCTAssertTrue(SystemPromptSettings.presets.allSatisfy { !$0.text.isEmpty })
    }
}

final class ChatProviderTests: XCTestCase {
    private func settings() throws -> UserDefaults {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        addTeardownBlock { defaults.removePersistentDomain(forName: suite) }
        defaults.set("legacy", forKey: "claude_api_key")
        return defaults
    }

    func testNoSelectionKeepsClaudeSettings() throws {
        let defaults = try settings()
        defaults.set("existing-model", forKey: "claude_model")
        let request = try ChatProvider.anthropic.request(prompt: "質問", defaults: defaults)
        XCTAssertEqual(request.url?.absoluteString, "https://api.anthropic.com/v1/messages")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-api-key"), "legacy")
        XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
        let body = try JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any]
        XCTAssertEqual(body?["model"] as? String, "existing-model")
    }

    func testChatRoutesKeepKeysModelsAndPromptsSeparate() throws {
        let defaults = try settings()
        let prompt = String(repeating: "  日本語👋\n한글 応答 ", count: 200)
        defaults.set(true, forKey: SystemPromptSettings.enabledKey)
        defaults.set("要約して", forKey: SystemPromptSettings.textKey)
        let cases: [(ChatProvider, String, String)] = [
            (.openAI, "api.openai.com/v1/chat/completions", "gpt-5.4-nano"),
            (.gemini, "generativelanguage.googleapis.com/v1beta/openai/chat/completions", "gemini-4-neon"),
            (.deftrouter, "api.deftrouter.com/v1/chat/completions", "google-gemini-4-neon")
        ]
        for (provider, _, model) in cases {
            defaults.set(provider.rawValue, forKey: provider.keySetting)
            defaults.set(model, forKey: provider.modelSetting)
        }
        for (provider, path, model) in cases {
            defaults.set(provider.rawValue, forKey: ChatProvider.selectionKey)
            let request = try provider.request(prompt: prompt, defaults: defaults)
            XCTAssertEqual(request.url?.absoluteString, "https://" + path)
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer " + provider.rawValue)
            XCTAssertNil(request.value(forHTTPHeaderField: "x-api-key"))
            XCTAssertTrue(provider.models.contains(model))
            let body = try JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any]
            XCTAssertEqual(body?["model"] as? String, model)
            XCTAssertEqual(body?["stream"] as? Bool, true)
            XCTAssertEqual(body?["messages"] as? [[String: String]], [
                ["role": "system", "content": "要約して"], ["role": "user", "content": prompt]
            ])
        }
    }

    func testNoFallbackForMissingKeyOrChangedDestination() throws {
        let defaults = try settings()
        defaults.set(ChatProvider.gemini.rawValue, forKey: ChatProvider.selectionKey)
        XCTAssertThrowsError(try ChatProvider.anthropic.request(prompt: "質問", defaults: defaults))
        XCTAssertThrowsError(try ChatProvider.gemini.request(prompt: "質問", defaults: defaults))
        defaults.set("unknown", forKey: ChatProvider.selectionKey)
        XCTAssertThrowsError(try ChatProvider.anthropic.request(prompt: "質問", defaults: defaults))
    }

    func testStreamingEvents() throws {
        let claude = #"data: {"type":"content_block_delta","delta":{"text":"あ"}}"#
        XCTAssertEqual(try ChatProvider.anthropic.event(claude), .text("あ"))
        XCTAssertEqual(try ChatProvider.anthropic.event(#"data: {"type":"message_stop"}"#), .done)
        for provider in [ChatProvider.openAI, .gemini, .deftrouter] {
            XCTAssertNil(try provider.event("event: message"))
            XCTAssertNil(try provider.event(#"data: {"choices":[{"delta":{"role":"assistant"}}]}"#))
            XCTAssertEqual(try provider.event(#"data:{"choices":[{"delta":{"content":"い"}}]}"#), .text("い"))
            XCTAssertEqual(try provider.event("data: [DONE]"), .done)
            XCTAssertThrowsError(try provider.event(#"data: {"error":{"message":"failed"}}"#))
            XCTAssertThrowsError(try provider.event("data: {"))
        }
    }
}
