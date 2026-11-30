//
//  Embeddings.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 30/11/2026.
//

import Foundation

public protocol Embeddings: Sendable {
    func embed(_ texts: [String]) async throws -> [[Float]]
}

public struct OllamaEmbeddings: Embeddings {
    public let model: String
    public let baseURL: URL
    
    public init(model: String = "nomic-embed-text",
                baseURL: URL = URL(string: "http://localhost:11434")!) {
        self.model = model
        self.baseURL = baseURL
    }
    
    public func embed(_ texts: [String]) async throws -> [[Float]] {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/embed"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 120
        request.httpBody = try JSONEncoder().encode(EmbedRequest(model: model, input: texts))
        
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        guard status == 200 else { throw OllamaError.badStatus(status)}
        
        return try JSONDecoder().decode(EmbedResponse.self, from: data).embeddings
    }
}

private struct EmbedRequest: Encodable {
    let model: String
    let input: [String]
}

private struct EmbedResponse: Decodable {
    let embeddings: [[Float]]
}
