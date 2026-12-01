#  SenslaKit

A LangChain-inspired framework for building LLM-powered apps in Swift.

*"Sensla" means "chain" in Moroccan Darija.*

SenslaKit lets you connect prompts, models, parsers, memory, tools and retrieval into pipelines with a simple `|` operator, the same way LangChain does in Python, but written in pure Swift with zero dependencies.

## Features

- **Runnables & chaining**: connect any steps with `|`, checked at compile time
- **Prompt templates**: automatic `{variable}` detection, clear errors for missing values
- **Chat models**: a `ChatModel` protocol with an Ollama provider
- **Output parsers**: plain text, or JSON decoded straight into your `Codable` structs
- **Streaming**: answers arrive word by word with `AsyncThrowingStream`
- **Parallel steps**: run several chains at the same time
- **Memory**: chat history with an optional sliding window
- **Tools & agents**: let the model call your Swift functions
- **RAG**: text splitting, embeddings, an in-memory vector store and retrievers
- **Swift 6 ready**: `async/await`, `Sendable`, actors, no dependencies

## Requirements

- iOS 16+ / macOS 13+
- Swift 6.0+

To use the Ollama providers, install [Ollama](https://ollama.com) and pull the models you need:

```bash
ollama pull llama3
ollama pull nomic-embed-text   # only needed for RAG
```

## Installation

In Xcode: **File → Add Package Dependencies…** and enter:

```
https://github.com/Amine-mdidech/SenslaKit.git
```

Or in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/Amine-mdidech/SenslaKit.git", from: "0.1.2")
]
```

## Quick start

```swift
import SenslaKit

let chain = PromptTemplate("Tell me a {adjective} joke about {content}.") | Ollama()

let joke = try await chain.invoke(["adjective": "funny", "content": "chickens"])
print(joke)
```

## Examples

### Structured output

```swift
struct Joke: Decodable, Sendable {
    let text: String
}

let chain = PromptTemplate("""
    Tell me a joke about {topic}.
    Respond only with JSON: {"text": "the joke"}
    """)
    | Ollama()
    | JSONParser(Joke.self)

let joke = try await chain.invoke(["topic": "cats"])
print(joke.text)
```

### Streaming

```swift
for try await chunk in chain.stream(["topic": "a robot in Casablanca"]) {
    print(chunk, terminator: "")
}
```

### Chatbot with memory

```swift
let session = ChatSession(
    model: Ollama(),
    memory: ChatMemory(system: "You are a friendly assistant.", maxMessages: 20)
)

_ = try await session.send("Hi, my name is Amine.")
let answer = try await session.send("What's my name?")
```

### Agent with tools

```swift
let weather = FunctionTool(
    name: "get_weather",
    description: "Returns the current weather for a city. Input: a city name."
) { city in
    "Sunny, 22°C"
}

let agent = Agent(model: Ollama(), tools: [weather])
let answer = try await agent.invoke("Do I need a jacket in Casablanca today?")
```

### RAG: chat with your documents

```swift
let chunks = TextSplitter(chunkSize: 200, overlap: 40).split(Document(myText))

let store = InMemoryVectorStore(embeddings: OllamaEmbeddings())
try await store.add(chunks)

let rag = RunnableParallel<String, String>([
    "context": store.asRetriever(k: 3) | RunnableLambda { (docs: [Document]) in
        docs.map(\.content).joined(separator: "\n\n")
    },
    "question": RunnablePassthrough<String>()
])
| PromptTemplate("""
    Answer using only this context:
    {context}

    Question: {question}
    """)
| Ollama()

let answer = try await rag.invoke("What does the document say about pricing?")
```

## Coming from LangChain?

| LangChain (Python) | SenslaKit |
|---|---|
| `prompt \| llm \| parser` | `prompt \| model \| parser` |
| `chain.invoke({...})` | `try await chain.invoke([...])` |
| `chain.stream(...)` | `for try await chunk in chain.stream(...)` |
| `RunnableLambda`, `RunnableParallel`, `RunnablePassthrough` | `RunnableLambda`, `RunnableParallel`, `RunnablePassthrough` |
| `ChatOllama` | `Ollama` |
| `vectorstore.as_retriever()` | `store.asRetriever()` |

## Roadmap

- [ ] Apple Foundation Models provider (on-device, no server)
- [ ] OpenAI and Anthropic providers
- [ ] Native tool calling
- [ ] Streaming through parsers
- [ ] Persistent memory and vector store

## License

SenslaKit is available under the MIT license. See [LICENSE](LICENSE).

## Author

Built by **Amine Benchekroun** in Casablanca 🇲🇦
[LinkedIn](https://www.linkedin.com/in/amine-benchekroun-) · [GitHub](https://github.com/Amine-mdidech)
