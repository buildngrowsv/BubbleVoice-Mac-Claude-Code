// ============================================================================
// AnthropicProvider.swift - Anthropic Claude API LLM Provider
// ============================================================================
//
// TECHNICAL: Implements LLMProvider protocol using Anthropic's Messages API.
// Supports Claude 3.5 Sonnet, Claude 3 Opus, and structured output via tool_use.
//
// PRODUCT CONTEXT: Anthropic Claude is known for:
// - Long context windows (200K tokens)
// - Strong reasoning capabilities
// - Excellent instruction following
// - Good for complex, nuanced tasks
//
// WHY ANTHROPIC: Alternative to OpenAI with different strengths.
// Some users prefer Claude's personality and reasoning style.
//
// API REFERENCE: https://docs.anthropic.com/claude/reference/messages_post
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.3.3
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 3.3
// - Using Anthropic Messages API 2023-06-01
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - AnthropicProvider
// ============================================================================
/// Anthropic Claude API implementation of LLMProvider.
///
/// TECHNICAL: Uses URLSession for HTTP requests, implements streaming via SSE,
/// uses tool_use for structured output (Anthropic's approach).
///
/// PRODUCT: Provides high-quality AI responses via Anthropic's Claude API.
///
/// DATE: 2026-01-18
public actor AnthropicProvider: LLMProvider {
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    private let baseURL = "https://api.anthropic.com/v1"
    
    /// Default model to use.
    ///
    /// TECHNICAL: claude-3-haiku-20240307 is fastest and most available.
    /// Some accounts may not have access to Sonnet models.
    /// Can be overridden per request.
    ///
    /// PRODUCT: Haiku provides fast responses at low cost.
    /// For higher quality, user can upgrade to Sonnet if available.
    private let defaultModel = "claude-3-haiku-20240307"
    private let apiVersion = "2023-06-01"
    private let timeout: TimeInterval = 30.0
    private let maxRetries = 3
    
    // ========================================================================
    // MARK: - State
    // ========================================================================
    
    private var apiKey: String?
    private let urlSession: URLSession
    
    // ========================================================================
    // MARK: - LLMProvider Protocol
    // ========================================================================
    
    public let id = "anthropic"
    public let name = "Anthropic Claude"
    
    public var isAvailable: Bool {
        get async {
            return apiKey != nil && !apiKey!.isEmpty
        }
    }
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    public init(apiKey: String? = nil) {
        self.apiKey = apiKey
        
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout * 2
        self.urlSession = URLSession(configuration: config)
        
        Log.app("[AnthropicProvider] Initialized")
    }
    
    public func setAPIKey(_ key: String) {
        self.apiKey = key
        Log.app("[AnthropicProvider] API key set")
    }
    
    // ========================================================================
    // MARK: - Generation Methods
    // ========================================================================
    
    public func generate(
        prompt: String,
        systemPrompt: String? = nil,
        temperature: Double = 0.7,
        maxTokens: Int? = nil
    ) async throws -> String {
        Log.app("[AnthropicProvider] Generating completion...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        let request = try buildMessagesRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            temperature: temperature,
            maxTokens: maxTokens ?? 4096,
            stream: false
        )
        
        let response = try await executeWithRetry(request: request)
        
        guard let content = response.content.first,
              case .text(let text) = content else {
            throw LLMError.parsingError(
                provider: id,
                reason: "No text content in response"
            )
        }
        
        Log.app("[AnthropicProvider] Generated \(text.count) characters")
        return text
    }
    
    public func generateStream(
        prompt: String,
        systemPrompt: String? = nil,
        temperature: Double = 0.7,
        maxTokens: Int? = nil
    ) async throws -> AsyncStream<String> {
        Log.app("[AnthropicProvider] Starting streaming completion...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        let request = try buildMessagesRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            temperature: temperature,
            maxTokens: maxTokens ?? 4096,
            stream: true
        )
        
        return AsyncStream { continuation in
            Task {
                do {
                    let (bytes, response) = try await urlSession.bytes(for: request)
                    
                    guard let httpResponse = response as? HTTPURLResponse,
                          httpResponse.statusCode == 200 else {
                        continuation.finish()
                        return
                    }
                    
                    for try await line in bytes.lines {
                        guard !line.isEmpty, line.hasPrefix("data: ") else { continue }
                        let jsonString = String(line.dropFirst(6))
                        
                        guard let data = jsonString.data(using: .utf8),
                              let event = try? JSONDecoder().decode(
                                AnthropicStreamEvent.self,
                                from: data
                              ) else {
                            continue
                        }
                        
                        // Handle different event types
                        switch event.type {
                        case "content_block_delta":
                            if let delta = event.delta,
                               case .textDelta(let text) = delta {
                                continuation.yield(text)
                            }
                        case "message_stop":
                            continuation.finish()
                            return
                        default:
                            break
                        }
                    }
                    
                    continuation.finish()
                } catch {
                    Log.app("[AnthropicProvider] ❌ Stream error: \(error)")
                    continuation.finish()
                }
            }
        }
    }
    
    public func generateStructured(
        prompt: String,
        systemPrompt: String? = nil,
        schema: JSONSchema,
        temperature: Double = 0.7
    ) async throws -> [String: Any] {
        Log.app("[AnthropicProvider] Generating structured output...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        // Anthropic uses tool_use for structured output
        let request = try buildToolUseRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            schema: schema,
            temperature: temperature
        )
        
        let response = try await executeWithRetry(request: request)
        
        // Find tool_use content block
        guard let toolUse = response.content.first(where: {
            if case .toolUse = $0 { return true }
            return false
        }),
              case .toolUse(_, _, let input) = toolUse else {
            throw LLMError.parsingError(
                provider: id,
                reason: "No tool_use in response"
            )
        }
        
        Log.app("[AnthropicProvider] Generated structured output")
        return input
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    private func buildMessagesRequest(
        prompt: String,
        systemPrompt: String?,
        temperature: Double,
        maxTokens: Int,
        stream: Bool
    ) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)/messages") else {
            throw LLMError.invalidRequest(reason: "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey ?? "", forHTTPHeaderField: "x-api-key")
        request.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var body: [String: Any] = [
            "model": defaultModel,
            "max_tokens": maxTokens,
            "temperature": temperature,
            "messages": [
                ["role": "user", "content": prompt]
            ],
            "stream": stream
        ]
        
        if let system = systemPrompt {
            body["system"] = system
        }
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }
    
    private func buildToolUseRequest(
        prompt: String,
        systemPrompt: String?,
        schema: JSONSchema,
        temperature: Double
    ) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)/messages") else {
            throw LLMError.invalidRequest(reason: "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey ?? "", forHTTPHeaderField: "x-api-key")
        request.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Build tool definition
        let tool: [String: Any] = [
            "name": schema.name,
            "description": schema.description,
            "input_schema": [
                "type": "object",
                "properties": schema.properties,
                "required": schema.required
            ]
        ]
        
        var body: [String: Any] = [
            "model": defaultModel,
            "max_tokens": 4096,
            "temperature": temperature,
            "messages": [
                ["role": "user", "content": prompt]
            ],
            "tools": [tool],
            "tool_choice": ["type": "tool", "name": schema.name]
        ]
        
        if let system = systemPrompt {
            body["system"] = system
        }
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }
    
    private func executeWithRetry(request: URLRequest) async throws -> AnthropicMessageResponse {
        var lastError: Error?
        
        for attempt in 0..<maxRetries {
            do {
                let (data, response) = try await urlSession.data(for: request)
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw LLMError.networkError(provider: id, underlying: URLError(.badServerResponse))
                }
                
                switch httpResponse.statusCode {
                case 200:
                    let messageResponse = try JSONDecoder().decode(AnthropicMessageResponse.self, from: data)
                    return messageResponse
                    
                case 401:
                    throw LLMError.authenticationFailed(provider: id)
                    
                case 429:
                    let retryAfter = httpResponse.value(forHTTPHeaderField: "retry-after")
                        .flatMap { TimeInterval($0) }
                    throw LLMError.rateLimitExceeded(provider: id, retryAfter: retryAfter)
                    
                case 400..<500:
                    let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
                    throw LLMError.apiError(provider: id, statusCode: httpResponse.statusCode, message: errorMessage)
                    
                case 500..<600:
                    let errorMessage = String(data: data, encoding: .utf8) ?? "Server error"
                    lastError = LLMError.apiError(provider: id, statusCode: httpResponse.statusCode, message: errorMessage)
                    
                default:
                    let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
                    throw LLMError.apiError(provider: id, statusCode: httpResponse.statusCode, message: errorMessage)
                }
                
            } catch let error as LLMError {
                throw error
            } catch {
                lastError = error
            }
            
            if attempt < maxRetries - 1 {
                let delay = pow(2.0, Double(attempt))
                Log.app("[AnthropicProvider] Retry attempt \(attempt + 1) after \(delay)s")
                try await Task.sleep(for: .seconds(delay))
            }
        }
        
        throw LLMError.unknown(provider: id, underlying: lastError ?? URLError(.unknown))
    }
}

// ============================================================================
// MARK: - Response Models
// ============================================================================

private struct AnthropicMessageResponse: Codable {
    let id: String
    let type: String
    let role: String
    let content: [ContentBlock]
    let model: String
    let stopReason: String?
    
    enum CodingKeys: String, CodingKey {
        case id, type, role, content, model
        case stopReason = "stop_reason"
    }
}

private enum ContentBlock: Codable {
    case text(String)
    case toolUse(String, String, [String: Any])
    
    enum CodingKeys: String, CodingKey {
        case type, text, id, name, input
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        
        switch type {
        case "text":
            let text = try container.decode(String.self, forKey: .text)
            self = .text(text)
        case "tool_use":
            let id = try container.decode(String.self, forKey: .id)
            let name = try container.decode(String.self, forKey: .name)
            let inputData = try container.decode(Data.self, forKey: .input)
            let input = try JSONSerialization.jsonObject(with: inputData) as? [String: Any] ?? [:]
            self = .toolUse(id, name, input)
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type,
                in: container,
                debugDescription: "Unknown content block type: \(type)"
            )
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        switch self {
        case .text(let text):
            try container.encode("text", forKey: .type)
            try container.encode(text, forKey: .text)
        case .toolUse(let id, let name, let input):
            try container.encode("tool_use", forKey: .type)
            try container.encode(id, forKey: .id)
            try container.encode(name, forKey: .name)
            let inputData = try JSONSerialization.data(withJSONObject: input)
            try container.encode(inputData, forKey: .input)
        }
    }
}

private struct AnthropicStreamEvent: Codable {
    let type: String
    let delta: Delta?
    
    enum Delta: Codable {
        case textDelta(String)
        
        enum CodingKeys: String, CodingKey {
            case type, text
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let type = try container.decode(String.self, forKey: .type)
            
            switch type {
            case "text_delta":
                let text = try container.decode(String.self, forKey: .text)
                self = .textDelta(text)
            default:
                throw DecodingError.dataCorruptedError(
                    forKey: .type,
                    in: container,
                    debugDescription: "Unknown delta type: \(type)"
                )
            }
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            
            switch self {
            case .textDelta(let text):
                try container.encode("text_delta", forKey: .type)
                try container.encode(text, forKey: .text)
            }
        }
    }
}
