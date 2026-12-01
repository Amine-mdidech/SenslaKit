//
//  OllamaOptions.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 1/12/2026.
//

import Foundation

public struct OllamaOptions: Encodable, Sendable {
    public var maxTokens: Int?
    public var temperature: Double?
    public var topP: Double?
    public var topK: Int?
    
    public init(maxTokens: Int? = nil,
                temperature: Double? = nil,
                topP: Double? = nil,
                topK: Int? = nil) {
        self.maxTokens = maxTokens
        self.temperature = temperature
        self.topP = topP
        self.topK = topK
    }
    
    enum CodingKeys: String, CodingKey {
        case maxTokens = "num_predict"
        case temperature
        case topP = "top_p"
        case topK = "top_k"
    }
}
