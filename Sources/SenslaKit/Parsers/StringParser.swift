//
//  StringParser.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

public struct StringParser: Runnable {
    public init() {}
    
    public func invoke(_ input: String) async throws -> String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
    
