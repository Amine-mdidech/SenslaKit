//
//  ChatModel.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

public protocol ChatModel: Runnable where Input == String, Output == String {
    func chat(_ message: [ChatMessage]) async throws -> ChatMessage
}

extension ChatModel {
    public func invoke(_ input: String) async throws -> String {
        try await chat([.user(input)]).content
    }
}
