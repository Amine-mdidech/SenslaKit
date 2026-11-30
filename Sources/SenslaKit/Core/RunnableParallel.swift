//
//  RunnableParallel.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

public struct RunnableParallel<Input: Sendable, StepOutput: Sendable>: Runnable {
    public let steps: [String: any Runnable<Input, StepOutput>]
    
    public init(_ steps: [String: any Runnable<Input, StepOutput>]) {
        self.steps = steps
    }
    
    public func invoke(_ input: Input) async throws -> [String: StepOutput] {
        try await withThrowingTaskGroup(of: (String, StepOutput).self) { group in
            for (key, step) in steps {
                group.addTask {
                    (key, try await step.invoke(input))
                }
            }
            
            var results: [String: StepOutput] = [:]
            for try await (key, output) in group {
                results[key] = output
            }
            return results
        }
    }
}
