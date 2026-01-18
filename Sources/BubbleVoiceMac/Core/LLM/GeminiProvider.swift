// ============================================================================
// GeminiProvider.swift - Google Gemini API LLM Provider
// ============================================================================
//
// TECHNICAL: Implements LLMProvider protocol using Google's Gemini API.
// Supports Gemini 1.5 Pro, Gemini 1.5 Flash, and structured output via responseSchema.
//
// PRODUCT CONTEXT: Google Gemini offers:
// - Very long context windows (1M+ tokens)
// - Multimodal capabilities (text, images, video)
// - Fast inference (Flash model)
// - Competitive pricing
//
// WHY GEMINI: Third cloud option, good for users in Google ecosystem.
// Excellent for long-context tasks.
//
// API REFERENCE: https://ai.google.dev/api/rest/v1/models/generateContent
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.3.4
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 3.3
// - Using Gemini API v1
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - GeminiProvider
// ============================================================================
/// Google Gemini API implementation of LLMProvider.
///
/// TECHNICAL: Uses URLSession for HTTP requests, supports streaming,
/// uses responseSchema for structured output.
///
/// PRODUCT: Provides AI responses via Google's Gemini API.
///
/// DATE: 2026-01-18
public actor GeminiProvider: LLMProvider {
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    private let baseURL = "https://generativelanguage.googleapis.com/v1"
    
    /// Default model to use.
    ///
    /// TECHNICAL: Gemini 2.5 Flash-Lite is latest, fastest, most cost-effective.
    /// Released Jan 2026. Optimized for speed and efficiency.
    ///
    /// PRODUCT: Best for real-time voice AI - low latency, low cost.
    private let defaultModel = "gemini-2.5-flash-lite"
    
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
    
    public let id = "gemini"
    public let name = "Google Gemini"
    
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
        
        Log.app("[GeminiProvider] Initialized")
    }
    
    public func setAPIKey(_ key: String) {
        self.apiKey = key
        Log.app("[GeminiProvider] API key set")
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
        Log.app("[GeminiProvider] Generating completion...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        let request = try buildGenerateRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            temperature: temperature,
            maxTokens: maxTokens,
            stream: false
        )
        
        let response = try await executeWithRetry(request: request)
        
        guard let candidate = response.candidates.first,
              let part = candidate.content.parts.first,
              let text = part.text else {
            throw LLMError.parsingError(
                provider: id,
                reason: "No text in response"
            )
        }
        
        Log.app("[GeminiProvider] Generated \(text.count) characters")
        return text
    }
    
    public func generateStream(
        prompt: String,
        systemPrompt: String? = nil,
        temperature: Double = 0.7,
        maxTokens: Int? = nil
    ) async throws -> AsyncStream<String> {
        Log.app("[GeminiProvider] Starting streaming completion...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        let request = try buildGenerateRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            temperature: temperature,
            maxTokens: maxTokens,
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
                        guard !line.isEmpty else { continue }
                        
                        guard let data = line.data(using: .utf8),
                              let chunk = try? JSONDecoder().decode(
                                GeminiGenerateResponse.self,
                                from: data
                              ),
                              let candidate = chunk.candidates.first,
                              let part = candidate.content.parts.first,
                              let text = part.text else {
                            continue
                        }
                        
                        continuation.yield(text)
                    }
                    
                    continuation.finish()
                } catch {
                    Log.app("[GeminiProvider] ❌ Stream error: \(error)")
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
        Log.app("[GeminiProvider] Generating structured output...")
        
        guard await isAvailable else {
            throw LLMError.providerUnavailable(
                provider: id,
                reason: "API key not set"
            )
        }
        
        let request = try buildStructuredRequest(
            prompt: prompt,
            systemPrompt: systemPrompt,
            schema: schema,
            temperature: temperature
        )
        
        let response = try await executeWithRetry(request: request)
        
        guard let candidate = response.candidates.first,
              let part = candidate.content.parts.first,
              let text = part.text else {
            throw LLMError.parsingError(
                provider: id,
                reason: "No text in response"
            )
        }
        
        // Parse JSON
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw LLMError.parsingError(
                provider: id,
                reason: "Invalid JSON in response"
            )
        }
        
        Log.app("[GeminiProvider] Generated structured output")
        return json
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    private func buildGenerateRequest(
        prompt: String,
        systemPrompt: String?,
        temperature: Double,
        maxTokens: Int?,
        stream: Bool
    ) throws -> URLRequest {
        let endpoint = stream ? "streamGenerateContent" : "generateContent"
        guard let url = URL(string: "\(baseURL)/models/\(defaultModel):\(endpoint)?key=\(apiKey ?? "")") else {
            throw LLMError.invalidRequest(reason: "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var contents: [[String: Any]] = []
        
        // Add system instruction if provided
        if let system = systemPrompt {
            contents.append([
                "role": "model",
                "parts": [["text": system]]
            ])
        }
        
        // Add user prompt
        contents.append([
            "role": "user",
            "parts": [["text": prompt]]
        ])
        
        var body: [String: Any] = [
            "contents": contents,
            "generationConfig": [
                "temperature": temperature
            ]
        ]
        
        if let maxTokens = maxTokens {
            var config = body["generationConfig"] as! [String: Any]
            config["maxOutputTokens"] = maxTokens
            body["generationConfig"] = config
        }
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }
    
    private func buildStructuredRequest(
        prompt: String,
        systemPrompt: String?,
        schema: JSONSchema,
        temperature: Double
    ) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)/models/\(defaultModel):generateContent?key=\(apiKey ?? "")") else {
            throw LLMError.invalidRequest(reason: "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var contents: [[String: Any]] = []
        
        if let system = systemPrompt {
            contents.append([
                "role": "model",
                "parts": [["text": system]]
            ])
        }
        
        contents.append([
            "role": "user",
            "parts": [["text": prompt]]
        ])
        
        // Build responseSchema
        let responseSchema: [String: Any] = [
            "type": "object",
            "properties": schema.properties,
            "required": schema.required
        ]
        
        let body: [String: Any] = [
            "contents": contents,
            "generationConfig": [
                "temperature": temperature,
                "responseMimeType": "application/json",
                "responseSchema": responseSchema
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }
    
    private func executeWithRetry(request: URLRequest) async throws -> GeminiGenerateResponse {
        var lastError: Error?
        
        for attempt in 0..<maxRetries {
            do {
                let (data, response) = try await urlSession.data(for: request)
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw LLMError.networkError(provider: id, underlying: URLError(.badServerResponse))
                }
                
                switch httpResponse.statusCode {
                case 200:
                    let generateResponse = try JSONDecoder().decode(GeminiGenerateResponse.self, from: data)
                    return generateResponse
                    
                case 401, 403:
                    throw LLMError.authenticationFailed(provider: id)
                    
                case 429:
                    throw LLMError.rateLimitExceeded(provider: id, retryAfter: nil)
                    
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
                Log.app("[GeminiProvider] Retry attempt \(attempt + 1) after \(delay)s")
                try await Task.sleep(for: .seconds(delay))
            }
        }
        
        throw LLMError.unknown(provider: id, underlying: lastError ?? URLError(.unknown))
    }
}

// ============================================================================
// MARK: - Response Models
// ============================================================================

private struct GeminiGenerateResponse: Codable {
    let candidates: [Candidate]
    
    struct Candidate: Codable {
        let content: Content
        let finishReason: String?
        
        enum CodingKeys: String, CodingKey {
            case content
            case finishReason = "finishReason"
        }
    }
    
    struct Content: Codable {
        let parts: [Part]
        let role: String?
    }
    
    struct Part: Codable {
        let text: String?
    }
}
