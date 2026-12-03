//
//  ChatPromptTemplate.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 3/12/2026.
//

import Foundation

public struct ChatPromptTemplate: Runnable {
    
    public struct Entry: Sendable {
        public let role: ChatMessage.Role
        public let template: PromptTemplate
    }
    
    public let entries: [Entry]
    
    public init(_ message: [(ChatMessage.Role, String)]) {
        self.entries = message.map { Entry(role: $0.0, template: PromptTemplate($0.1)) }
    }
    
    public static func fromMessages(_ messages: [(ChatMessage.Role, String)]) -> ChatPromptTemplate {
        ChatPromptTemplate(messages)
    }
    
    public var variables: [String] {
        var names: [String] = []
        for entry in entries {
            for name in entry.template.variable where !names.contains(name) {
                names.append(name)
            }
        }
        return names
    }
    
    public func format(_ values: [String: String]) throws -> [ChatMessage] {
        try entries.map { entry in
            ChatMessage(role: entry.role, content: try entry.template.format(values))
        }
    }
    
    public func invoke(_ input: [String: String]) async throws -> [ChatMessage] {
        try format(input)
    }
}
