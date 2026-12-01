//
//  File.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

private struct OllamaRequest: Encodable {
    let model: String
    let messages: [ChatMessage]
    let stream: Bool
    let options: OllamaOptions?
}

private struct OllamaResponse: Decodable {
    let message: ChatMessage
}

public enum OllamaError: Error {
    case badStatus(Int)
}

private struct OllamaStreamChunk: Decodable {
    let message: ChatMessage?
    let done: Bool
}

public struct Ollama: ChatModel {
    public let model: String
    public let baseURL: URL
    public let options: OllamaOptions?
    
    public init(model: String = "llama3",
                baseURL: URL = URL(string: "http://localhost:11434")!,
                options: OllamaOptions? = nil) {
        self.model = model
        self.baseURL = baseURL
        self.options = options
    }
    
    public func chat(_ messages: [ChatMessage]) async throws -> ChatMessage {
        let request = try makeRequest(messages: messages, stream: false)
        let (data, response) = try await URLSession.shared.data(for: request)
        try checkStatus(response)
        return try JSONDecoder().decode(OllamaResponse.self, from: data).message
    }
    
    public func stream(_ input: String) -> AsyncThrowingStream<String, any Error> {
        streamChat([.user(input)])
    }
    
    public func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let request = try self.makeRequest(messages: messages, stream: true)
                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    try self.checkStatus(response)
                    
                    for try await line in bytes.lines {
                        let chunk = try JSONDecoder().decode(OllamaStreamChunk.self, from: Data(line.utf8))
                        if let text = chunk.message?.content, !text.isEmpty {
                            continuation.yield(text)
                        }
                        if chunk.done {
                            break
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
    
    private func makeRequest(messages: [ChatMessage], stream: Bool) throws -> URLRequest {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/chat"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 120
        request.httpBody = try JSONEncoder().encode(
            OllamaRequest(model: model,
                          messages: messages,
                          stream: stream,
                          options: options)
        )
        return request
    }
    
    private func checkStatus(_ response: URLResponse) throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        guard status == 200 else { throw OllamaError.badStatus(status) }
    }
}
