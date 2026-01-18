// ============================================================================
// OpenAIProvider.swift - OpenAI API LLM Provider
// ============================================================================
//
// TECHNICAL: Implements LLMProvider protocol using OpenAI's Chat Completions API.
// Supports GPT-4, GPT-4o, GPT-3.5-turbo, and structured output via json_schema.
//
// PRODUCT CONTEXT: OpenAI is the most popular cloud LLM provider. Users expect:
// - Fast responses (GPT-4o is very fast)
// - High quality (GPT-4 is state-of-the-art)
// - Reliable structured output (json_schema mode)
// - Streaming for real-time feel
//
// WHY OPENAI: Industry standard, excellent docs, reliable API, good pricing.
//
// BECAUSE: We evaluated alternatives but OpenAI has:
// - Best structured output support (native json_schema)
// - Fastest models (GPT-4o)
// - Most reliable uptime
// - Clearest pricing
//
// API REFERENCE: https://platform.openai.com/docs/api-reference/chat
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.3.2
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 3.2
// - Using OpenAI Chat Completions API v1
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - OpenAIProvider
// ============================================================================
/// OpenAI API implementation of LLMProvider.
///
/// TECHNICAL: Uses URLSession for HTTP requests, supports streaming via
/// Server-Sent Events (SSE), implements exponential backoff for retries.
///
/// PRODUCT: Provides fast, high-quality AI responses via OpenAI's cloud API.
///
/// DATE: 2026-01-18
public actor OpenAIProvider: LLMProvider {
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// OpenAI API base URL.
    private let baseURL = "https://api.openai.com/v1"
    
    /// Default model to use.
    ///
    /// TECHNICAL: GPT-5.2 is latest flagship (Dec 2025).
    /// GPT-4o deprecated Feb 16, 2026.
    /// Can be overridden per request.
    ///
    /// PRODUCT: GPT-5.2 provides best balance of speed and quality.
    private let defaultModel = "gpt-5.2"
    
    /// Request timeout (30 seconds).
    ///
    /// TECHNICAL: OpenAI typically responds in 1-5s, 30s allows for retries.
    private let timeout: TimeInterval = 30.0
    
    /// Maximum retry attempts for failed requests.
    private let maxRetries = 3
    
    // ========================================================================
    // MARK: - State
    // ========================================================================
    
    /// API key for authentication.
    ///
    /// TECHNICAL: Stored in memory, should be loaded from Keychain.
    /// TODO: Implement Keychain storage in Phase 3.2
    private var apiKey: String?
    
    /// URLSession for API requests.
    private let urlSession: URLSession
    
    // ========================================================================
    // MARK: - LLMProvider Protocol
    // ========================================================================
    
    public let id = "openai"
    public let name = "OpenAI GPT-4"
    
    public var isAvailable: Bool {
        get async {
            return apiKey != nil && !apiKey!.isEmpty
        }
    }
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize OpenAI provider.
    ///
    /// TECHNICAL: Creates URLSession with custom configuration for streaming.
    ///
    /// - Parameter apiKey: OpenAI API key (optional, can be set later)
    public init(apiKey: String? = nil) {
        self.apiKey = apiKey
        
        // Configure URLSession for streaming
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout * 2
        self.urlSession = URLSession(configuration: config)
        
        Log.app("[OpenAIProvider] Initialized")
    }
    
    /// Set API key.
    ///
    /// TECHNICAL: Allows setting key after initialization.
    /// TODO: Load from Keychain instead of manual setting.
    ///
    /// - Parameter key: OpenAI API key
    public func setAPIKey(_ key: String) {
        self.apiKey = key
        Log.app("[OpenAIProvider] API key set")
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
        Log.app("[OpenAIProvider] Generating completion...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        // Build request
        let request = try buildChatRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            temperature: temperature,
            maxTokens: maxTokens,
            stream: false
        )
        
        // Execute with retries
        let response = try await executeWithRetry(request: request)
        
        // Parse response
        guard let choice = response.choices.first,
              let content = choice.message.content else {
            throw LLMError.parsingError(
                provider: id,
                reason: "No content in response"
            )
        }
        
        Log.app("[OpenAIProvider] Generated \(content.count) characters")
        return content
    }
    
    public func generateStream(
        prompt: String,
        systemPrompt: String? = nil,
        temperature: Double = 0.7,
        maxTokens: Int? = nil
    ) async throws -> AsyncStream<String> {
        Log.app("[OpenAIProvider] Starting streaming completion...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        // Build streaming request
        let request = try buildChatRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            temperature: temperature,
            maxTokens: maxTokens,
            stream: true
        )
        
        // Create stream
        return AsyncStream { continuation in
            Task {
                do {
                    // Execute request
                    let (bytes, response) = try await urlSession.bytes(for: request)
                    
                    // Check HTTP status
                    guard let httpResponse = response as? HTTPURLResponse else {
                        continuation.finish()
                        return
                    }
                    
                    guard httpResponse.statusCode == 200 else {
                        Log.app("[OpenAIProvider] ❌ HTTP \(httpResponse.statusCode)")
                        continuation.finish()
                        return
                    }
                    
                    // Parse SSE stream
                    for try await line in bytes.lines {
                        // Skip empty lines and comments
                        guard !line.isEmpty, !line.hasPrefix(":") else { continue }
                        
                        // Parse SSE format: "data: {...}"
                        guard line.hasPrefix("data: ") else { continue }
                        let jsonString = String(line.dropFirst(6))
                        
                        // Check for [DONE] marker
                        guard jsonString != "[DONE]" else {
                            continuation.finish()
                            return
                        }
                        
                        // Parse JSON chunk
                        guard let data = jsonString.data(using: .utf8),
                              let chunk = try? JSONDecoder().decode(
                                OpenAIStreamChunk.self,
                                from: data
                              ),
                              let delta = chunk.choices.first?.delta.content else {
                            continue
                        }
                        
                        // Yield token
                        continuation.yield(delta)
                    }
                    
                    continuation.finish()
                } catch {
                    Log.app("[OpenAIProvider] ❌ Stream error: \(error)")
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
        Log.app("[OpenAIProvider] Generating structured output...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        // Build request with json_schema response format
        let request = try buildStructuredRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            schema: schema,
            temperature: temperature
        )
        
        // Execute with retries
        let response = try await executeWithRetry(request: request)
        
        // Parse response
        guard let choice = response.choices.first,
              let content = choice.message.content else {
            throw LLMError.parsingError(
                provider: id,
                reason: "No content in response"
            )
        }
        
        // Parse JSON
        guard let data = content.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw LLMError.parsingError(
                provider: id,
                reason: "Invalid JSON in response"
            )
        }
        
        Log.app("[OpenAIProvider] Generated structured output")
        return json
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Build chat completion request.
    private func buildChatRequest(
        prompt: String,
        systemPrompt: String?,
        temperature: Double,
        maxTokens: Int?,
        stream: Bool
    ) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw LLMError.invalidRequest(reason: "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Build messages
        var messages: [[String: String]] = []
        if let system = systemPrompt {
            messages.append(["role": "system", "content": system])
        }
        messages.append(["role": "user", "content": prompt])
        
        // Build body
        var body: [String: Any] = [
            "model": defaultModel,
            "messages": messages,
            "temperature": temperature,
            "stream": stream
        ]
        
        if let maxTokens = maxTokens {
            body["max_tokens"] = maxTokens
        }
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }
    
    /// Build structured output request.
    private func buildStructuredRequest(
        prompt: String,
        systemPrompt: String?,
        schema: JSONSchema,
        temperature: Double
    ) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw LLMError.invalidRequest(reason: "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Build messages
        var messages: [[String: String]] = []
        if let system = systemPrompt {
            messages.append(["role": "system", "content": system])
        }
        messages.append(["role": "user", "content": prompt])
        
        // Build json_schema response format
        let responseFormat: [String: Any] = [
            "type": "json_schema",
            "json_schema": [
                "name": schema.name,
                "description": schema.description,
                "schema": [
                    "type": "object",
                    "properties": schema.properties,
                    "required": schema.required,
                    "additionalProperties": false
                ],
                "strict": true
            ]
        ]
        
        // Build body
        let body: [String: Any] = [
            "model": defaultModel,
            "messages": messages,
            "temperature": temperature,
            "response_format": responseFormat
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }
    
    /// Execute request with exponential backoff retry.
    private func executeWithRetry(request: URLRequest) async throws -> OpenAIChatResponse {
        var lastError: Error?
        
        for attempt in 0..<maxRetries {
            do {
                let (data, response) = try await urlSession.data(for: request)
                
                // Check HTTP status
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw LLMError.networkError(provider: id, underlying: URLError(.badServerResponse))
                }
                
                // Handle different status codes
                switch httpResponse.statusCode {
                case 200:
                    // Success - parse response
                    let chatResponse = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
                    return chatResponse
                    
                case 401:
                    throw LLMError.authenticationFailed(provider: id)
                    
                case 429:
                    // Rate limit - check retry-after header
                    let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After")
                        .flatMap { TimeInterval($0) }
                    throw LLMError.rateLimitExceeded(provider: id, retryAfter: retryAfter)
                    
                case 400..<500:
                    // Client error - don't retry
                    let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
                    throw LLMError.apiError(provider: id, statusCode: httpResponse.statusCode, message: errorMessage)
                    
                case 500..<600:
                    // Server error - retry with backoff
                    let errorMessage = String(data: data, encoding: .utf8) ?? "Server error"
                    lastError = LLMError.apiError(provider: id, statusCode: httpResponse.statusCode, message: errorMessage)
                    
                default:
                    let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
                    throw LLMError.apiError(provider: id, statusCode: httpResponse.statusCode, message: errorMessage)
                }
                
            } catch let error as LLMError {
                // Don't retry on non-retryable errors
                throw error
            } catch {
                lastError = error
            }
            
            // Exponential backoff: 1s, 2s, 4s
            if attempt < maxRetries - 1 {
                let delay = pow(2.0, Double(attempt))
                Log.app("[OpenAIProvider] Retry attempt \(attempt + 1) after \(delay)s")
                try await Task.sleep(for: .seconds(delay))
            }
        }
        
        // All retries failed
        throw LLMError.unknown(provider: id, underlying: lastError ?? URLError(.unknown))
    }
}

// ============================================================================
// MARK: - Response Models
// ============================================================================

/// OpenAI chat completion response.
private struct OpenAIChatResponse: Codable {
    let id: String
    let object: String
    let created: Int
    let model: String
    let choices: [Choice]
    
    struct Choice: Codable {
        let index: Int
        let message: Message
        let finishReason: String?
        
        enum CodingKeys: String, CodingKey {
            case index, message
            case finishReason = "finish_reason"
        }
    }
    
    struct Message: Codable {
        let role: String
        let content: String?
    }
}

/// OpenAI streaming chunk.
private struct OpenAIStreamChunk: Codable {
    let id: String
    let object: String
    let created: Int
    let model: String
    let choices: [StreamChoice]
    
    struct StreamChoice: Codable {
        let index: Int
        let delta: Delta
        let finishReason: String?
        
        enum CodingKeys: String, CodingKey {
            case index, delta
            case finishReason = "finish_reason"
        }
    }
    
    struct Delta: Codable {
        let role: String?
        let content: String?
    }
}
