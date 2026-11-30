//
//  Agent.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 29/11/2026.
//

import Foundation

public enum AgentError: Error, Equatable {
    case tooManySteps
}

private struct AgentDecision: Decodable, Sendable {
    let tool: String?
    let input: String?
    let answer: String?
}

public struct Agent<Model: ChatModel>: Runnable {
    public let model: Model
    public let tools: [any Tool]
    public let maxSteps: Int

    public init(model: Model, tools: [any Tool], maxSteps: Int = 5) {
        self.model = model
        self.tools = tools
        self.maxSteps = maxSteps
    }

    public func invoke(_ question: String) async throws -> String {
        var messages: [ChatMessage] = [.system(systemPrompt), .user(question)]

        for _ in 0..<maxSteps {
            let reply = try await model.chat(messages)
            messages.append(reply)

            let decision: AgentDecision
            do {
                decision = try JSONParser(AgentDecision.self).parse(reply.content)
            } catch {
                messages.append(.user("Invalid format. Respond ONLY with JSON as described."))
                continue
            }

            if let answer = decision.answer {
                return answer
            }

            guard let toolName = decision.tool,
                  let tool = tools.first(where: { $0.name == toolName }) else {
                let names = tools.map(\.name).joined(separator: ", ")
                messages.append(.user("Unknown tool '\(decision.tool ?? "")'. Available tools: \(names)."))
                continue
            }

            let result = try await tool.run(decision.input ?? "")
            messages.append(.user("Result of \(toolName): \(result)"))
        }

        throw AgentError.tooManySteps
    }

    private var systemPrompt: String {
        let toolList = tools
            .map { "- \($0.name): \($0.description)" }
            .joined(separator: "\n")

        return """
        You answer the user's question. You can use these tools:
        \(toolList)

        To use a tool, respond ONLY with JSON:
        {"tool": "tool_name", "input": "the input"}

        When you know the final answer, respond ONLY with JSON:
        {"answer": "your final answer"}

        Use one tool at a time. Never invent tool results.
        """
    }
}
