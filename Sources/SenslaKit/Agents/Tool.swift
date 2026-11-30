//
//  Tool.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

public protocol Tool: Sendable {
    var name: String { get }
    var description: String { get }
    func run(_ input: String) async throws -> String
}

public struct FunctionTool: Tool {
    public let name: String
    public let description: String
    private let function: @Sendable (String) async throws -> String

    public init(
        name: String,
        description: String,
        _ function: @escaping @Sendable (String) async throws -> String
    ) {
        self.name = name
        self.description = description
        self.function = function
    }

    public func run(_ input: String) async throws -> String {
        try await function(input)
    }
}
