//
//  Retriever.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 30/11/2026.
//

import Foundation

public struct Retriever: Runnable {
    public let store: InMemoryVectorStore
    public let k: Int
    
    public init(store: InMemoryVectorStore,
                k: Int = 3) {
        self.store = store
        self.k = k
    }
    
    public func invoke(_ query: String) async throws -> [Document] {
        try await store.search(query, k: k)
    }
}
