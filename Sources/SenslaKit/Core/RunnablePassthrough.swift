//
//  RunnablePassthrough.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 30/11/2026.
//

import Foundation

public struct RunnablePassthrough<Value: Sendable>: Runnable {
    public init() {}

    public func invoke(_ input: Value) async throws -> Value {
        input
    }
}
