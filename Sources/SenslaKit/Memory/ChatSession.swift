//
//  ChatSession.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

public struct ChatSession<Model: ChatModel>: Runnable {
    public let model: Model
    public let memory: ChatMemory
    
    public init(model: Model, memory: ChatMemory = ChatMemory()) {
        self.model = model
        self.memory = memory
    }
    
    public func send(_ text: String) async throws -> String {
        await memory.add(.user(text))
        let history = await memory.messages
        let reply = try await model.chat(history)
        await memory.add(reply)
        return reply.content
    }
    
    public func invoke(_ input: String) async throws -> String {
        try await send(input)
    }
}
