//
//  Runnable.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 27/11/2026.
//

import Foundation

public protocol Runnable<Input, Output>: Sendable {
    associatedtype Input: Sendable
    associatedtype Output: Sendable
    
    func invoke(_ input: Input) async throws -> Output
    func stream(_ input: Input) -> AsyncThrowingStream<Output, Error>
}

extension Runnable {
    public func stream(_ input: Input) -> AsyncThrowingStream<Output, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let output = try await self.invoke(input)
                    continuation.yield(output)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

public func | <A: Runnable, B: Runnable>(lhs: A, rhs: B) -> RunnableSequence<A, B> where A.Output == B.Input {
    RunnableSequence(lhs, rhs)
}
