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

    /// 流式翻译：边生成边把可见译文逐段吐出（不含思考内容）。
    func translateStream(_ text: String, targetLanguage: String, domain: PromptDomain) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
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
                        stream: true
                    )
                    request.httpBody = try JSONEncoder().encode(body)

                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    guard let httpResponse = response as? HTTPURLResponse else {
                        throw TranslationError.invalidResponse
                    }
                    guard (200..<300).contains(httpResponse.statusCode) else {
                        var data = Data()
                        for try await byte in bytes { data.append(byte) }
                        let message = String(data: data, encoding: .utf8) ?? "HTTP \(httpResponse.statusCode)"
                        throw TranslationError.apiFailure(message)
                    }

                    var filter = ThinkTagFilter()
                    var emittedAny = false
                    for try await line in bytes.lines {
                        guard line.hasPrefix("data:") else { continue }
                        let payload = line.dropFirst("data:".count).trimmingCharacters(in: .whitespaces)
                        if payload == "[DONE]" { break }
                        guard let data = payload.data(using: .utf8),
                              let chunk = try? JSONDecoder().decode(ChatCompletionStreamChunk.self, from: data),
                              let content = chunk.choices.first?.delta.content,
                              !content.isEmpty else {
                            continue
                        }
                        let visible = filter.feed(content)
                        if !visible.isEmpty {
                            emittedAny = true
                            continuation.yield(visible)
                        }
                    }
                    let tail = filter.flush()
                    if !tail.isEmpty {
                        emittedAny = true
                        continuation.yield(tail)
                    }
                    if !emittedAny {
                        throw TranslationError.emptyTranslation
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

/// 增量剥离 <think>...</think> 思考块，保证逐字流式输出时不会漏标签也不会泄思考。
private struct ThinkTagFilter {
    private var insideThink = false
    private var buffer = ""

    private let openTag = "<think>"
    private let closeTag = "</think>"

    mutating func feed(_ chunk: String) -> String {
        buffer += chunk
        var output = ""

        while !buffer.isEmpty {
            if insideThink {
                if let range = buffer.range(of: closeTag) {
                    buffer.removeSubrange(buffer.startIndex..<range.upperBound)
                    insideThink = false
                } else {
                    // 留住可能是半个闭合标签的尾部
                    buffer = String(buffer.suffix(max(0, closeTag.count - 1)))
                    break
                }
            } else {
                if let range = buffer.range(of: openTag) {
                    output += buffer[buffer.startIndex..<range.lowerBound]
                    buffer.removeSubrange(buffer.startIndex..<range.upperBound)
                    insideThink = true
                } else {
                    // 可能是半个开启标签，留住尾部，其余可安全输出
                    let keep = min(buffer.count, openTag.count - 1)
                    output += buffer.dropLast(keep)
                    buffer = String(buffer.suffix(keep))
                    break
                }
            }
        }

        return output
    }

    mutating func flush() -> String {
        defer { buffer = "" }
        return insideThink ? "" : buffer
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

private struct ChatCompletionStreamChunk: Decodable {
    let choices: [Choice]

    struct Choice: Decodable {
        let delta: Delta
    }

    struct Delta: Decodable {
        // 只解码 content；reasoning_content（思考）不取，自然丢弃。
        let content: String?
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
