// ============================================================================
// LLMProviderProtocol.swift - Abstraction for LLM Providers
// ============================================================================
//
// TECHNICAL: Defines a protocol that all LLM providers must implement.
// This allows the app to work with OpenAI, Anthropic, Gemini, local models,
// etc. through a unified interface.
//
// PRODUCT CONTEXT: Users want flexibility in choosing their AI provider:
// - Cost (local is free, cloud has per-token pricing)
// - Privacy (local keeps data on-device)
// - Quality (different models have different strengths)
// - Availability (cloud requires internet, local works offline)
//
// WHY A PROTOCOL: Without abstraction:
// - Hard to switch providers (vendor lock-in)
// - Can't fall back when primary fails
// - Can't compare providers easily
// - Code duplication across implementations
//
// BECAUSE: Protocol-oriented design enables:
// - Swap providers at runtime
// - Automatic fallback chains
// - Easy A/B testing
// - Future-proof (new providers just implement protocol)
//
// ARCHITECTURE:
// ```
// ConversationOrchestrator
//   ↓
// LLMRouter (selects provider)
//   ↓
// LLMProvider (protocol)
//   ↓
// ┌─────────────┬──────────────┬─────────────┬──────────────┐
// │  OpenAI     │  Anthropic   │   Gemini    │  Local MLX   │
// │  Provider   │   Provider   │  Provider   │   Provider   │
// └─────────────┴──────────────┴─────────────┴──────────────┘
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.3.1
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 3.1
// - Protocol design from Accountability app patterns
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - LLMProvider Protocol
// ============================================================================
/// Protocol that all LLM providers must implement.
///
/// TECHNICAL: Defines the contract for generating text completions.
/// Supports both streaming and non-streaming, structured and unstructured output.
///
/// PRODUCT: Allows users to choose their preferred AI provider or let the
/// app automatically select the best available option.
///
/// DATE: 2026-01-18
public protocol LLMProvider: Actor {
    
    // ========================================================================
    // MARK: - Provider Metadata
    // ========================================================================
    
    /// Unique identifier for this provider (e.g., "openai", "anthropic").
    ///
    /// TECHNICAL: Used by LLMRouter to select and track providers.
    var id: String { get }
    
    /// Human-readable name (e.g., "OpenAI GPT-4", "Claude 3.5 Sonnet").
    ///
    /// PRODUCT: Displayed in settings UI for provider selection.
    var name: String { get }
    
    /// Whether this provider is currently available.
    ///
    /// TECHNICAL: Checks if API key is set, model is loaded, etc.
    /// Used by LLMRouter to skip unavailable providers.
    ///
    /// PRODUCT: Prevents errors by not attempting to use unavailable providers.
    var isAvailable: Bool { get async }
    
    // ========================================================================
    // MARK: - Generation Methods
    // ========================================================================
    
    /// Generate a text completion (non-streaming).
    ///
    /// TECHNICAL: Sends prompt, waits for complete response, returns text.
    /// Simpler than streaming but higher perceived latency.
    ///
    /// PRODUCT: Used when we don't need incremental results (e.g., background tasks).
    ///
    /// - Parameters:
    ///   - prompt: User's input text
    ///   - systemPrompt: System instructions (optional)
    ///   - temperature: Randomness (0.0-2.0, default 0.7)
    ///   - maxTokens: Maximum response length (optional)
    /// - Returns: Generated text
    /// - Throws: LLMError if generation fails
    func generate(
        prompt: String,
        systemPrompt: String?,
        temperature: Double,
        maxTokens: Int?
    ) async throws -> String
    
    /// Generate a text completion with streaming tokens.
    ///
    /// TECHNICAL: Sends prompt, yields tokens as they arrive via AsyncStream.
    /// Lower perceived latency, better UX for long responses.
    ///
    /// PRODUCT: Users see the AI "typing" in real-time, feels more responsive.
    ///
    /// - Parameters:
    ///   - prompt: User's input text
    ///   - systemPrompt: System instructions (optional)
    ///   - temperature: Randomness (0.0-2.0, default 0.7)
    ///   - maxTokens: Maximum response length (optional)
    /// - Returns: AsyncStream of token strings
    /// - Throws: LLMError if generation fails
    func generateStream(
        prompt: String,
        systemPrompt: String?,
        temperature: Double,
        maxTokens: Int?
    ) async throws -> AsyncStream<String>
    
    /// Generate structured JSON output.
    ///
    /// TECHNICAL: Uses provider-specific structured output features:
    /// - OpenAI: response_format with json_schema
    /// - Anthropic: tool_use with forced tool call
    /// - Gemini: responseSchema parameter
    /// - Local: JSON mode + prompt engineering
    ///
    /// PRODUCT: Enables reliable artifact generation (charts, cards, etc.)
    /// without parsing errors.
    ///
    /// - Parameters:
    ///   - prompt: User's input text
    ///   - systemPrompt: System instructions (optional)
    ///   - schema: JSON schema defining expected structure
    ///   - temperature: Randomness (0.0-2.0, default 0.7)
    /// - Returns: Parsed JSON dictionary
    /// - Throws: LLMError if generation or parsing fails
    func generateStructured(
        prompt: String,
        systemPrompt: String?,
        schema: JSONSchema,
        temperature: Double
    ) async throws -> [String: Any]
}

// ============================================================================
// MARK: - JSONSchema
// ============================================================================
/// Represents a JSON schema for structured output.
///
/// TECHNICAL: Simplified JSON Schema representation. Providers translate
/// this to their native format (OpenAI's json_schema, Anthropic's tool schema, etc.).
///
/// PRODUCT: Defines the shape of structured data (artifacts) the AI should generate.
///
/// NOTE: Uses @unchecked Sendable because [String: Any] is not Sendable,
/// but we control access and it's safe in practice.
///
/// DATE: 2026-01-18
public struct JSONSchema: Codable, @unchecked Sendable {
    
    /// Schema name/title.
    ///
    /// TECHNICAL: Used as tool name in Anthropic, schema title in OpenAI.
    public let name: String
    
    /// Schema description.
    ///
    /// TECHNICAL: Helps the LLM understand what to generate.
    public let description: String
    
    /// JSON Schema properties definition.
    ///
    /// TECHNICAL: Dictionary mapping property names to their schemas.
    /// Format: {"propertyName": {"type": "string", "description": "..."}}
    ///
    /// EXAMPLE:
    /// ```
    /// {
    ///   "title": {"type": "string", "description": "Chart title"},
    ///   "data": {"type": "array", "items": {"type": "number"}}
    /// }
    /// ```
    public let properties: [String: Any]
    
    /// Required property names.
    ///
    /// TECHNICAL: Array of property names that must be present.
    public let required: [String]
    
    /// Initialize a JSON schema.
    ///
    /// - Parameters:
    ///   - name: Schema name
    ///   - description: Schema description
    ///   - properties: Property definitions
    ///   - required: Required property names
    public init(
        name: String,
        description: String,
        properties: [String: Any],
        required: [String] = []
    ) {
        self.name = name
        self.description = description
        self.properties = properties
        self.required = required
    }
    
    // Codable conformance with custom coding
    // TECHNICAL: [String: Any] isn't Codable by default, need custom implementation
    
    enum CodingKeys: String, CodingKey {
        case name, description, properties, required
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        description = try container.decode(String.self, forKey: .description)
        required = try container.decode([String].self, forKey: .required)
        
        // Decode properties as JSON
        let propertiesData = try container.decode(Data.self, forKey: .properties)
        properties = try JSONSerialization.jsonObject(with: propertiesData) as? [String: Any] ?? [:]
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(description, forKey: .description)
        try container.encode(required, forKey: .required)
        
        // Encode properties as JSON
        let propertiesData = try JSONSerialization.data(withJSONObject: properties)
        try container.encode(propertiesData, forKey: .properties)
    }
}

// ============================================================================
// MARK: - LLMError
// ============================================================================
/// Errors that can occur during LLM operations.
///
/// TECHNICAL: Standardized error types across all providers.
/// Makes error handling consistent.
public enum LLMError: Error, LocalizedError {
    
    /// Provider is not available (no API key, model not loaded, etc.).
    case providerUnavailable(provider: String, reason: String)
    
    /// API authentication failed (invalid key, expired, etc.).
    case authenticationFailed(provider: String)
    
    /// API rate limit exceeded.
    case rateLimitExceeded(provider: String, retryAfter: TimeInterval?)
    
    /// Request timed out.
    case timeout(provider: String)
    
    /// Network error (no internet, DNS failure, etc.).
    case networkError(provider: String, underlying: Error)
    
    /// API returned an error.
    case apiError(provider: String, statusCode: Int, message: String)
    
    /// Response parsing failed.
    case parsingError(provider: String, reason: String)
    
    /// Invalid request (bad parameters, etc.).
    case invalidRequest(reason: String)
    
    /// Model not found or not supported.
    case modelNotFound(provider: String, model: String)
    
    /// Context length exceeded.
    case contextLengthExceeded(provider: String, limit: Int)
    
    /// Unknown error.
    case unknown(provider: String, underlying: Error)
    
    public var errorDescription: String? {
        switch self {
        case .providerUnavailable(let provider, let reason):
            return "\(provider) is unavailable: \(reason)"
        case .authenticationFailed(let provider):
            return "\(provider) authentication failed. Please check your API key."
        case .rateLimitExceeded(let provider, let retryAfter):
            if let retry = retryAfter {
                return "\(provider) rate limit exceeded. Retry after \(Int(retry)) seconds."
            }
            return "\(provider) rate limit exceeded. Please try again later."
        case .timeout(let provider):
            return "\(provider) request timed out. Please try again."
        case .networkError(let provider, let error):
            return "\(provider) network error: \(error.localizedDescription)"
        case .apiError(let provider, let code, let message):
            return "\(provider) API error (\(code)): \(message)"
        case .parsingError(let provider, let reason):
            return "\(provider) response parsing failed: \(reason)"
        case .invalidRequest(let reason):
            return "Invalid request: \(reason)"
        case .modelNotFound(let provider, let model):
            return "\(provider) model '\(model)' not found"
        case .contextLengthExceeded(let provider, let limit):
            return "\(provider) context length exceeded (limit: \(limit) tokens)"
        case .unknown(let provider, let error):
            return "\(provider) error: \(error.localizedDescription)"
        }
    }
}

// ============================================================================
// MARK: - Default Parameter Values
// ============================================================================
/// Extension providing default parameter values for convenience.
extension LLMProvider {
    
    /// Generate with default parameters.
    public func generate(prompt: String) async throws -> String {
        return try await generate(
            prompt: prompt,
            systemPrompt: nil,
            temperature: 0.7,
            maxTokens: nil
        )
    }
    
    /// Generate stream with default parameters.
    public func generateStream(prompt: String) async throws -> AsyncStream<String> {
        return try await generateStream(
            prompt: prompt,
            systemPrompt: nil,
            temperature: 0.7,
            maxTokens: nil
        )
    }
    
    /// Generate structured with default parameters.
    public func generateStructured(
        prompt: String,
        schema: JSONSchema
    ) async throws -> [String: Any] {
        return try await generateStructured(
            prompt: prompt,
            systemPrompt: nil,
            schema: schema,
            temperature: 0.7
        )
    }
}
