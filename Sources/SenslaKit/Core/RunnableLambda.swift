//
//  RunnableLambda.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 28/11/2026.
//

import Foundation

public struct RunnableLambda<Input, Output>: Runnable {
    private let function: @Sendable (Input) async throws -> Output
    
    public init(_ function: @Sendable @escaping (Input) async throws -> Output) {
        self.function = function
    }
    
    public func invoke(_ input: Input) async throws -> Output {
        try await function(input)
    }
}
