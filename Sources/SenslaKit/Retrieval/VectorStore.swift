//
//  VectorStore.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 30/11/2026.
//

import Foundation

public actor InMemoryVectorStore {
    private let embeddings: any Embeddings
    private var entries: [(document: Document, vector: [Float])] = []

    public init(embeddings: any Embeddings) {
        self.embeddings = embeddings
    }

    public var count: Int { entries.count }

    public func add(_ documents: [Document]) async throws {
        let vectors = try await embeddings.embed(documents.map(\.content))
        for (document, vector) in zip(documents, vectors) {
            entries.append((document, vector))
        }
    }

    public func search(_ query: String, k: Int = 3) async throws -> [Document] {
        guard let queryVector = try await embeddings.embed([query]).first else { return [] }

        return entries
            .map { (document: $0.document, score: cosineSimilarity(queryVector, $0.vector)) }
            .sorted { $0.score > $1.score }
            .prefix(k)
            .map { $0.document }
    }

    public nonisolated func asRetriever(k: Int = 3) -> Retriever {
        Retriever(store: self, k: k)
    }
}

func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
    var dot: Float = 0, normA: Float = 0, normB: Float = 0
    for i in 0..<min(a.count, b.count) {
        dot += a[i] * b[i]
        normA += a[i] * a[i]
        normB += b[i] * b[i]
    }
    guard normA > 0, normB > 0 else { return 0 }
    return dot / (normA.squareRoot() * normB.squareRoot())
}   
