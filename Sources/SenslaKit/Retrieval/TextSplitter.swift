//
//  TextSplitter.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 30/11/2026.
//

import Foundation

public struct TextSplitter: Sendable {
    public let chunkSize: Int
    public let overlap: Int
    
    public init(chunkSize: Int = 200,
                overlap: Int = 40) {
        precondition(overlap < chunkSize, "overlap must be smaller than chunkSize")
        self.chunkSize = chunkSize
        self.overlap = overlap
    }
    
    public func split(_ text: String) -> [String] {
        let words = text.split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { return [] }
        
        var chunks: [String] = []
        var start = 0
        
        while start < words.count {
            let end = min(start + chunkSize, words.count)
            chunks.append(words[start..<end].joined(separator: " "))
            if end == words.count {
                break
            }
            start += chunkSize - overlap
        }
        return chunks
    }
    
    public func split(_ document: Document) -> [Document] {
        split(document.content).map {
            Document($0, metaData: document.metaData)
        }
    }
}
