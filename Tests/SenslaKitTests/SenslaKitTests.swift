//
//  SenslaKitTests.swift
//  SenslaKit
//
//  Created by Amine Benchekroun on 27/11/2026.
//

import Testing
import Foundation
@testable import SenslaKit

struct Doubler: Runnable {
    func invoke(_ input: Int) async throws -> Int {
        input * 2
    }
}

struct EchoModel: ChatModel {
    func chat(_ messages: [ChatMessage]) async throws -> ChatMessage {
        .assistant("Echo: " + (messages.last?.content ?? ""))
    }
}

struct FixedModel: ChatModel {
    let reply: String
    func chat(_ message: [ChatMessage]) async throws -> ChatMessage {
        .assistant(reply)
    }
}

struct Joke: Decodable, Equatable {
    let text: String
}

struct CountingModel: ChatModel {
    func chat(_ messages: [ChatMessage]) async throws -> ChatMessage {
        .assistant("I see \(messages.count) messages")
    }
}

actor ReplyQueue {
    private var replies: [String]
    init(_ replies: [String]) { self.replies = replies }
    func next() -> String { replies.isEmpty ? "" : replies.removeFirst() }
}

struct ScriptedModel: ChatModel {
    let queue: ReplyQueue
    init(_ replies: [String]) { queue = ReplyQueue(replies) }

    func chat(_ messages: [ChatMessage]) async throws -> ChatMessage {
        .assistant(await queue.next())
    }
}

let addTool = FunctionTool(name: "add", description: "Adds two numbers. Input: 'a,b'") { input in
    let numbers = input.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
    return String(numbers.reduce(0, +))
}

struct KeywordEmbeddings: Embeddings {
    let vocabulary = ["cat", "dog", "swift", "pizza"]

    func embed(_ texts: [String]) async throws -> [[Float]] {
        texts.map { text in
            let lower = text.lowercased()
            return vocabulary.map { Float(lower.components(separatedBy: $0).count - 1) }
        }
    }
}

func encodeToDictionary(_ options: OllamaOptions) throws -> [String: Any] {
    let data = try JSONEncoder().encode(options)
    return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
}

@Test func doublerDoubles() async throws {
    let step = Doubler()
    let result = try await step.invoke(3)
    #expect(result == 6)
}

@Test func pipeConnectsTwoSteps() async throws {
    let chain = Doubler() | Doubler()
    let result = try await chain.invoke(3)
    #expect(result == 12)
}

@Test func lambdaWorks() async throws {
    let shout = RunnableLambda { (text: String) in text.uppercased() + "!" }
    let result = try await shout.invoke("hello")
    #expect(result == "HELLO!")
}

@Test func lambdaChainWithStructs() async throws {
    let toText = RunnableLambda { (number: Int) in "Result: \(number)" }
    let chain = Doubler() | toText
    let result = try await chain.invoke(3)
    #expect(result == "Result: 6")
}

@Test func templateFindsVariables() {
    let prompt = PromptTemplate("Tell me a {adjective} joke about {content}.")
    #expect(prompt.variable == ["adjective", "content"])
}

@Test func templateFormats() throws {
    let prompt = PromptTemplate("Tell me a {adjective} joke about {content}.")
    let text = try prompt.format(["adjective": "funny", "content": "chickens"])
    #expect(text == "Tell me a funny joke about chickens.")
}

@Test func templateThrowsOnMissingVariable() {
    let prompt = PromptTemplate("Tell me a joke about {content}.")
    #expect(throws: PromptTemplateError.missingVariable("content")) {
        try prompt.format([:])
    }
}

@Test func templateChainsWithPipe() async throws {
    let prompt = PromptTemplate("Hello {name}")
    let shout = RunnableLambda { (text: String) in text.uppercased() }
    let chain = prompt | shout
    let result = try await chain.invoke(["name": "Amine"])
    #expect(result == "HELLO AMINE")
}

@Test func promptPipesIntoModel() async throws {
    let chain = PromptTemplate("Tell me about {topic}") | EchoModel()
    let result = try await chain.invoke(["topic": "Swift"])
    #expect(result == "Echo: Tell me about Swift")
}

@Test func stringParserTrims() async throws {
    let result = try await StringParser().invoke("  hello \n")
    #expect(result == "hello")
}

@Test func jsonParserDecodesPlainJSON() throws {
    let joke = try JSONParser(Joke.self).parse(#"{"text": "Why did the chicken..."}"#)
    #expect(joke == Joke(text: "Why did the chicken..."))
}

@Test func jsonParserIgnoresExtraText() throws {
    let messy = """
    Sure! Here's your joke:
    ```json
    {"text": "Ha ha"}
    ```
    Hope you like it!
    """
    let joke = try JSONParser(Joke.self).parse(messy)
    #expect(joke.text == "Ha ha")
}

@Test func jsonParserThrowsWithoutJSON() {
    #expect(throws: ParserError.noJSONFound) {
        try JSONParser(Joke.self).parse("No JSON here")
    }
}

@Test func fullChainWithFakeModel() async throws {
    let chain = PromptTemplate("Joke about {topic}")
        | FixedModel(reply: #"{"text": "Funny!"}"#)
        | JSONParser(Joke.self)

    let joke = try await chain.invoke(["topic": "cats"])
    #expect(joke.text == "Funny!")
}

@Test func defaultStreamSendsOneChunk() async throws {
    var chunks: [Int] = []
    for try await chunk in Doubler().stream(4) {
        chunks.append(chunk)
    }
    #expect(chunks == [8])
}

@Test func ollamaAnswers() async throws {
    let chain = PromptTemplate("Tell me a {adjective} joke about {content}. One sentence.") | Ollama()
    let joke = try await chain.invoke(["adjective": "funny", "content": "chickens"])
    print("chicken", joke)
    #expect(!joke.isEmpty)
}

@Test func ollamaReturnsAJoke() async throws {
    let prompt = PromptTemplate("""
    Tell me a {adjective} joke about {content}.
    Respond only with JSON: {"text": "the joke"}
    """)
    let chain = prompt | Ollama() | JSONParser(Joke.self)
    let joke = try await chain.invoke(["adjective": "funny", "content": "chickens"])
    print("chicken", joke.text)
    #expect(!joke.text.isEmpty)
}

@Test func ollamaStreams() async throws {
    let chain = PromptTemplate("Tell me a short story about {topic}. Three sentences.") | Ollama()
    var chunks: [String] = []
    for try await chunk in chain.stream(["topic": "a robot in Casablanca"]) {
        print(chunk, terminator: "")
        chunks.append(chunk)
    }
    #expect(chunks.count > 1)
}

@Test func parallelRunsAllSteps() async throws {
    let parallel = RunnableParallel<Int, Int>([
        "double": Doubler(),
        "triple": RunnableLambda { (x: Int) in x * 3 }
    ])
    let result = try await parallel.invoke(5)
    #expect(result == ["double": 10, "triple": 15])
}

@Test func parallelIsActuallyParallel() async throws {
    let slow = RunnableLambda { (x: Int) async throws -> Int in
        try await Task.sleep(for: .milliseconds(500))
        return x
    }
    let parallel = RunnableParallel<Int, Int>(["a": slow, "b": slow, "c": slow])

    let time = try await ContinuousClock().measure {
        _ = try await parallel.invoke(1)
    }
    #expect(time < .milliseconds(900))
}

@Test func memoryGrowsWithConversation() async throws {
    let session = ChatSession(model: CountingModel())

    let first = try await session.send("Hi")
    let second = try await session.send("Hello again")

    #expect(first == "I see 1 messages")
    #expect(second == "I see 3 messages")
}

@Test func systemMessageStaysFirst() async throws {
    let memory = ChatMemory(system: "You are a pirate")
    let session = ChatSession(model: CountingModel(), memory: memory)

    _ = try await session.send("Hi")

    let messages = await memory.messages
    #expect(messages.first == .system("You are a pirate"))
    #expect(messages.count == 3)
}

@Test func memoryKeepsOnlyLastMessages() async throws {
    let memory = ChatMemory(system: "Be nice", maxMessages: 2)
    let session = ChatSession(model: CountingModel(), memory: memory)

    _ = try await session.send("One")
    _ = try await session.send("Two")
    _ = try await session.send("Three")

    let messages = await memory.messages
    #expect(messages.count == 3)
    #expect(messages.first?.role == .system)
    #expect(messages.last?.role == .assistant)
}

@Test func clearKeepsSystemMessage() async throws {
    let memory = ChatMemory(system: "Be nice")
    let session = ChatSession(model: CountingModel(), memory: memory)

    _ = try await session.send("Hi")
    await memory.clear()

    let messages = await memory.messages
    #expect(messages == [.system("Be nice")])
}

@Test func agentUsesToolThenAnswers() async throws {
    let model = ScriptedModel([
        #"{"tool": "add", "input": "2, 3"}"#,
        #"{"answer": "The sum is 5"}"#
    ])
    let agent = Agent(model: model, tools: [addTool])

    let answer = try await agent.invoke("What is 2 + 3?")
    #expect(answer == "The sum is 5")
}

@Test func agentRecoversFromUnknownTool() async throws {
    let model = ScriptedModel([
        #"{"tool": "multiply", "input": "2, 3"}"#,
        #"{"tool": "add", "input": "2, 3"}"#,
        #"{"answer": "5"}"#
    ])
    let agent = Agent(model: model, tools: [addTool])

    let answer = try await agent.invoke("What is 2 + 3?")
    #expect(answer == "5")
}

@Test func agentStopsAfterMaxSteps() async {
    let model = ScriptedModel(Array(repeating: #"{"tool": "add", "input": "1,1"}"#, count: 10))
    let agent = Agent(model: model, tools: [addTool], maxSteps: 3)

    await #expect(throws: AgentError.tooManySteps) {
        try await agent.invoke("Loop forever")
    }
}

@Test func splitterCreatesOverlappingChunks() {
    let text = (1...10).map(String.init).joined(separator: " ")
    let chunks = TextSplitter(chunkSize: 4, overlap: 1).split(text)
    #expect(chunks == ["1 2 3 4", "4 5 6 7", "7 8 9 10"])
}

@Test func cosineOfSameVectorIsOne() {
    #expect(cosineSimilarity([1, 2, 3], [1, 2, 3]) > 0.999)
    #expect(cosineSimilarity([1, 0], [0, 1]) == 0)
}

@Test func vectorStoreFindsClosestDocument() async throws {
    let store = InMemoryVectorStore(embeddings: KeywordEmbeddings())
    try await store.add([
        Document("My cat sleeps all day. The cat loves the sun."),
        Document("Swift is a programming language by Apple."),
        Document("Pizza from Naples is the best pizza.")
    ])

    let results = try await store.search("Tell me about Swift code", k: 1)
    #expect(results.first?.content.contains("Swift") == true)
}

@Test func ragChainWithFakes() async throws {
    let store = InMemoryVectorStore(embeddings: KeywordEmbeddings())
    try await store.add([Document("The dog's name is Rex.")])

    let rag = RunnableParallel<String, String>([
        "context": store.asRetriever(k: 1) | RunnableLambda { (docs: [Document]) in docs.map(\.content).joined() },
        "question": RunnablePassthrough<String>()
    ]) | PromptTemplate("Context: {context} | Question: {question}") | EchoModel()

    let result = try await rag.invoke("What is the dog called?")
    #expect(result == "Echo: Context: The dog's name is Rex. | Question: What is the dog called?")
}

@Test func optionsUseOllamaKeyNames() throws {
    let options = OllamaOptions(maxTokens: 128, temperature: 0.5, topP: 0.2, topK: 1)
    let json = try encodeToDictionary(options)

    #expect(json["num_predict"] as? Int == 128)
    #expect(json["temperature"] as? Double == 0.5)
    #expect(json["top_p"] as? Double == 0.2)
    #expect(json["top_k"] as? Int == 1)
}

@Test func optionsDoNotUseSwiftNames() throws {
    let options = OllamaOptions(maxTokens: 128, topP: 0.2, topK: 1)
    let json = try encodeToDictionary(options)

    #expect(json["maxTokens"] == nil)
    #expect(json["topP"] == nil)
    #expect(json["topK"] == nil)
}

@Test func unsetOptionsAreLeftOut() throws {
    let options = OllamaOptions(temperature: 0.7)
    let json = try encodeToDictionary(options)

    #expect(json.count == 1)
    #expect(json["temperature"] as? Double == 0.7)
}

@Test func emptyOptionsEncodeToEmptyJSON() throws {
    let json = try encodeToDictionary(OllamaOptions())
    #expect(json.isEmpty)
}

@Test func ollamaStoresItsOptions() {
    let llm = Ollama(model: "llama3.2", options: OllamaOptions(temperature: 0.9))
    #expect(llm.options?.temperature == 0.9)
    #expect(Ollama().options == nil)
}

@Test func chatTemplateFormatsMessages() throws {
    let prompt = ChatPromptTemplate.fromMessages([
        (.system, "You are a helpful assistant"),
        (.user, "Tell me a joke about {topic}")
    ])

    let messages = try prompt.format(["topic": "cats"])

    #expect(messages == [
        .system("You are a helpful assistant"),
        .user("Tell me a joke about cats")
    ])
}

@Test func chatTemplateCollectsVariables() {
    let prompt = ChatPromptTemplate.fromMessages([
        (.system, "You are a {style} assistant"),
        (.user, "Tell me about {topic} in a {style} way")
    ])
    #expect(prompt.variables == ["style", "topic"])
}

@Test func chatTemplateThrowsOnMissingVariable() {
    let prompt = ChatPromptTemplate.fromMessages([(.user, "Joke about {topic}")])
    #expect(throws: PromptTemplateError.missingVariable("topic")) {
        try prompt.format([:])
    }
}

@Test func chatTemplatePipesIntoModel() async throws {
    let chain = ChatPromptTemplate.fromMessages([
        (.system, "Be brief"),
        (.user, "Hello {name}")
    ]) | CountingModel().asChat

    let result = try await chain.invoke(["name": "Amine"])
    #expect(result == "I see 2 messages")
}

@Test func loadsLangChainPaper() async throws {
    let url = URL(string: "https://cf-courses-data.s3.us.cloud-object-storage.appdomain.cloud/96-FDF8f7coh0ooim7NyEQ/langchain-paper.pdf")!
    let docs = try await PDFLoader(url).load()

    print("Pages:", docs.count)
    print(docs[0].metadata)
    print(docs[0].content.prefix(300))

    #expect(!docs.isEmpty)
}
