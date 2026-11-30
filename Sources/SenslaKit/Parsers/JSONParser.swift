//
//  JSONParser.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

public enum ParserError: Error, Equatable {
    case noJSONFound
    case invalidJSON(String)
}

public struct JSONParser<T: Decodable>: Runnable {
    public init(_ type: T.Type = T.self) {}
    
    public func invoke(_ input: String) async throws -> T {
        try parse(input)
    }
    
    public func parse(_ text: String) throws -> T {
        guard let start = text.firstIndex(where: { $0 == "{" || $0 == "[" }),
              let end = text.lastIndex(where: { $0 == "}" || $0 == "]" }),
              start <= end else {
            throw ParserError.noJSONFound
        }
        
        let json = String(text[start...end])
        
        do {
            return try JSONDecoder().decode(T.self, from: Data(json.utf8))
        } catch {
            throw ParserError.invalidJSON(json)
        }
    }
}
