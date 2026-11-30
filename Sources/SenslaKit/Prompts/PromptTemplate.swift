//
//  PromptTemplate.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 28/11/2026.
//

import Foundation

public enum PromptTemplateError: Error, Equatable {
    case missingVariable(String)
}

public struct PromptTemplate: Runnable {
    public let template: String
    public let variable: [String]
    
    public init(_ template: String) {
        self.template = template
        self.variable = PromptTemplate.findVariables(in: template)
    }
    
    public func invoke(_ input: [String: String]) async throws -> String {
        try format(input)
    }
    
    public func format(_ values: [String: String]) throws -> String {
        var result = template
        for name in variable {
            guard let value = values[name] else {
                throw PromptTemplateError.missingVariable(name)
            }
            result = result.replacingOccurrences(of: "{\(name)}", with: value)
        }
        return result
    }
    
    private static func findVariables(in template: String) -> [String] {
        let regex = try! Regex(#"\{(\w+)\}"#)
        var names: [String] = []
        for match in template.matches(of: regex) {
            if let name = match.output[1].substring.map(String.init), !names.contains(name) {
                names.append(name)
            }
        }
        return names
    }
}
