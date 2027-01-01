import Foundation

// 別の送信先にはキーや入力を転送しない。
private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

@MainActor
class ClaudeService: ObservableObject {
    @Published var response: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private var currentTask: Task<Void, Never>?

    func cancel() {
        currentTask?.cancel()
        isLoading = false
    }

    func send(prompt: String, provider: ChatProvider) {
        currentTask?.cancel()
        response = ""
        errorMessage = nil
        let request: URLRequest
        do {
            request = try provider.request(prompt: prompt)
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        isLoading = true
        currentTask = Task {
            do {
                try Task.checkCancellation()
                let (bytes, result) = try await URLSession.shared.bytes(for: request, delegate: NoRedirect())
                guard let http = result as? HTTPURLResponse else { throw ChatError.invalidResponse }
                guard http.statusCode == 200 else { throw ChatError.http(http.statusCode) }
                var finished = false
                for try await line in bytes.lines {
                    try Task.checkCancellation()
                    switch try provider.event(line) {
                    case .text(let text): response += text
                    case .done: finished = true
                    case nil: continue
                    }
                    if finished { break }
                }
                guard finished, !response.isEmpty else { throw ChatError.invalidResponse }
            } catch {
                guard !Task.isCancelled else { return }
                errorMessage = error.localizedDescription
            }
            if !Task.isCancelled { isLoading = false }
        }
    }
}
