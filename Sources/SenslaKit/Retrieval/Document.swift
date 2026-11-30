//
//  Document.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 30/11/2026.
//

import Foundation

public struct Document: Sendable, Equatable {
    public let content: String
    public let metaData: [String: String]
    
    public init(_ content: String,
                metaData: [String : String] = [:]) {
        self.content = content
        self.metaData = metaData
    }
}
