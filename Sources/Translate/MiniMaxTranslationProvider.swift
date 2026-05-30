import Foundation

struct MiniMaxTranslationProvider {
    let apiKey: String
    let baseURL: String
    let model: String

    func translate(_ text: String, targetLanguage: String, domain: PromptDomain) async throws -> String {
        guard let url = URL(string: baseURL) else {
            throw TranslationError.invalidBaseURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = ChatCompletionRequest(
            model: model,
            messages: [
                .init(role: "system", content: PromptBuilder.systemInstruction(domain: domain)),
                .init(role: "user", content: PromptBuilder.userInstruction(text: text, targetLanguage: targetLanguage))
            ],
            temperature: 0.2,
            stream: false
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw TranslationError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "HTTP \(httpResponse.statusCode)"
            throw TranslationError.apiFailure(message)
        }

        let completion = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        guard let content = completion.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty else {
            throw TranslationError.emptyTranslation
        }
        return content
    }
}

private struct ChatCompletionRequest: Encodable {
    let model: String
    let messages: [Message]
    let temperature: Double
    let stream: Bool

    struct Message: Encodable {
        let role: String
        let content: String
    }
}

private struct ChatCompletionResponse: Decodable {
    let choices: [Choice]

    struct Choice: Decodable {
        let message: Message
    }

    struct Message: Decodable {
        let content: String
    }
}

enum TranslationError: LocalizedError {
    case invalidBaseURL
    case invalidResponse
    case apiFailure(String)
    case emptyTranslation

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "Base URL 无效。"
        case .invalidResponse:
            return "翻译服务返回了无效响应。"
        case .apiFailure(let message):
            return "翻译请求失败：\(message)"
        case .emptyTranslation:
            return "翻译服务返回了空结果。"
        }
    }
}
