//
//  RunnableSequence.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 27/11/2026.
//

import Foundation

public struct RunnableSequence<First: Runnable, Second: Runnable>: Runnable where First.Output == Second.Input {
    public let first: First
    public let second: Second
    
    public init(_ first: First, _ second: Second) {
        self.first = first
        self.second = second
    }
    
    public func invoke(_ input: First.Input) async throws -> Second.Output {
        let middle = try await first.invoke(input)
        return try await second.invoke(middle)
    }
    
    public func stream(_ input: First.Input) -> AsyncThrowingStream<Second.Output, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let middle = try await self.first.invoke(input)
                    for try await chunk in second.stream(middle) {
                        continuation.yield(chunk)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
}
