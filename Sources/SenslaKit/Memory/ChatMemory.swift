//
//  ChatMemory.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

public actor ChatMemory {
    public private(set) var messages: [ChatMessage]
    private let maxMessages: Int?
    
    public init(system: String? = nil, maxMessages: Int? = nil) {
        self.messages = system.map { [.system($0)] } ?? []
        self.maxMessages = maxMessages
    }
    
    public func add(_ message: ChatMessage) {
        messages.append(message)
        trim()
    }
    
    public func clear() {
        messages.removeAll { $0.role != .system }
    }
    
    private func trim() {
        guard let maxMessages else { return }
        let system = messages.filter { $0.role == .system }
        var others = messages.filter { $0.role != .system }
        if others.count > maxMessages {
            others.removeFirst(others.count - maxMessages)
        }
        messages = system + others
    }
}
