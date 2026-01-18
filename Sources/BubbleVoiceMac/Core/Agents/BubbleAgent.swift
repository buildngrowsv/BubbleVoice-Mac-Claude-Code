// ============================================================================
// BubbleAgent.swift - Afterthought Bubble Generation Agent
// ============================================================================
//
// TECHNICAL: Generates 3-5 short "afterthought" bubbles that appear after
// the AI finishes speaking. Uses LLM with structured output to ensure
// valid bubble format (≤7 words each).
//
// PRODUCT CONTEXT: Bubbles are the MOST experimental feature of BubbleVoice.
// They're proactive suggestions that feel like "oh, one more thing..." after
// the AI finishes speaking. They should be:
// - Contextually relevant (not random)
// - Thought-provoking (not obvious)
// - Concise (≤7 words)
// - Helpful (not annoying)
//
// WHY SEPARATE AGENT: Bubbles are generated in parallel with the main response
// to minimize latency. They also have different requirements (structured output,
// strict length limits) that benefit from dedicated logic.
//
// BECAUSE: In early prototypes, bubbles were part of the main response.
// This made them slow, hard to tune, and difficult to A/B test. Separating
// them allows independent optimization and experimentation.
//
// ARCHITECTURE:
// ```
// AgentCoordinator
//   ↓ (parallel with ConversationAgent)
// BubbleAgent (this file)
//   ↓
// LLMProvider (structured output)
//   ↓
// [Bubble, Bubble, Bubble, ...]
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.1, BUILD_CHECKLIST HC-6
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 6
// - Structured output approach for reliable formatting
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - BubbleAgent
// ============================================================================
/// Generates afterthought bubbles using LLM with structured output.
///
/// TECHNICAL: Uses LLM's structured output feature to generate valid JSON
/// containing 3-5 bubbles, each ≤7 words.
///
/// PRODUCT: Proactive suggestions that appear after AI finishes speaking.
///
/// THREADING: Actor ensures thread-safe access to dependencies.
///
/// DATE: 2026-01-18
public actor BubbleAgent {
    
    // ========================================================================
    // MARK: - Dependencies
    // ========================================================================
    
    /// LLM provider for generating bubbles.
    private let llmProvider: any LLMProvider
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// System prompt for bubble generation.
    ///
    /// TECHNICAL: Instructs LLM on how to generate good bubbles.
    ///
    /// PRODUCT: This shapes the quality and style of bubbles.
    private let systemPrompt = """
    You are a bubble generation assistant. Your job is to generate 3-5 short \
    "afterthought" suggestions that appear after the main AI response.
    
    RULES:
    - Each bubble must be ≤7 words
    - Bubbles should be thought-provoking, not obvious
    - Bubbles should relate to the conversation context
    - Mix different types: questions, suggestions, memory references, probes
    - Avoid generic bubbles like "Tell me more" or "What else?"
    
    GOOD EXAMPLES:
    - "What if we tried X instead?"
    - "Remember when you mentioned Y?"
    - "Have you considered Z angle?"
    - "Let's explore that assumption"
    - "What's the worst case scenario?"
    
    BAD EXAMPLES:
    - "Tell me more about that" (generic)
    - "This is a very long bubble that exceeds seven words" (too long)
    - "OK" (not thought-provoking)
    """
    
    /// Number of bubbles to generate.
    ///
    /// TECHNICAL: Target count, actual may be less if LLM generates fewer.
    ///
    /// PRODUCT: 3-5 feels like the right balance - enough variety without overwhelming.
    private let targetBubbleCount: Int = 4
    
    /// Minimum confidence threshold.
    ///
    /// TECHNICAL: Bubbles below this threshold are filtered out.
    ///
    /// PRODUCT: Only show high-quality, relevant bubbles.
    private let minConfidence: Double = 0.7
    
    /// Maximum words per bubble.
    ///
    /// TECHNICAL: Enforced during validation.
    ///
    /// PRODUCT: Keeps bubbles concise and scannable.
    private let maxWordsPerBubble: Int = 7
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize bubble agent.
    ///
    /// - Parameter llmProvider: LLM provider for generation
    public init(llmProvider: any LLMProvider) {
        self.llmProvider = llmProvider
        Task {
            let name = await llmProvider.name
            await MainActor.run {
                Log.app("[BubbleAgent] Initialized with \(name)")
            }
        }
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Generate bubbles for a conversation context.
    ///
    /// TECHNICAL: Uses LLM structured output to generate valid bubble JSON.
    /// Validates and filters bubbles before returning.
    ///
    /// PRODUCT: Returns 3-5 high-quality afterthought bubbles.
    ///
    /// - Parameters:
    ///   - userInput: User's input
    ///   - aiResponse: AI's main response
    ///   - conversationContext: Optional conversation history
    /// - Returns: Array of bubbles (may be empty if generation fails)
    public func generateBubbles(
        userInput: String,
        aiResponse: String,
        conversationContext: String? = nil
    ) async -> [Bubble] {
        
        let startTime = Date()
        
        Log.app("[BubbleAgent] Generating bubbles for conversation")
        
        // Build prompt
        let prompt = buildBubblePrompt(
            userInput: userInput,
            aiResponse: aiResponse,
            conversationContext: conversationContext
        )
        
        // Define JSON schema for structured output
        let schema = JSONSchema(
            name: "BubbleResponse",
            description: "Response containing afterthought bubbles",
            properties: [
                "bubbles": [
                    "type": "array",
                    "description": "Array of 3-5 bubbles",
                    "items": [
                        "type": "object",
                        "properties": [
                            "text": [
                                "type": "string",
                                "description": "Bubble text (≤7 words)"
                            ],
                            "type": [
                                "type": "string",
                                "enum": ["question", "suggestion", "memory", "probe", "action"],
                                "description": "Bubble type"
                            ],
                            "confidence": [
                                "type": "number",
                                "description": "Confidence 0-1"
                            ]
                        ],
                        "required": ["text", "type", "confidence"]
                    ]
                ]
            ],
            required: ["bubbles"]
        )
        
        do {
            // Generate response using regular generation (not structured output for now)
            // TECHNICAL: Structured output returns [String: Any] which is not Sendable
            // in Swift 6. For now, we'll use regular generation and parse JSON from text.
            // TODO: Update LLMProvider protocol to return Data instead of [String: Any]
            let response = try await llmProvider.generate(
                prompt: prompt + "\n\nRespond with valid JSON only, no other text.",
                systemPrompt: systemPrompt,
                temperature: 0.8,
                maxTokens: 500
            )
            
            // Parse JSON from response text
            guard let json = response.data(using: .utf8) else {
                throw LLMError.parsingError(provider: await llmProvider.name, reason: "Could not convert response to UTF-8")
            }
            
            // Parse and validate bubbles
            let bubbles = try parseBubbles(from: json)
            
            let duration = Date().timeIntervalSince(startTime)
            Log.app("[BubbleAgent] Generated \(bubbles.count) bubbles in \(String(format: "%.2f", duration))s")
            
            return bubbles
            
        } catch {
            Log.app("[BubbleAgent] Failed to generate bubbles: \(error)", level: .error)
            return []
        }
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Build prompt for bubble generation.
    ///
    /// TECHNICAL: Combines user input, AI response, and conversation context
    /// into a prompt that helps LLM generate relevant bubbles.
    ///
    /// - Parameters:
    ///   - userInput: User's input
    ///   - aiResponse: AI's response
    ///   - conversationContext: Optional context
    /// - Returns: Formatted prompt
    private func buildBubblePrompt(
        userInput: String,
        aiResponse: String,
        conversationContext: String?
    ) -> String {
        
        var prompt = """
        Generate \(targetBubbleCount) afterthought bubbles for this conversation:
        
        User: \(userInput)
        AI: \(aiResponse)
        """
        
        if let context = conversationContext {
            prompt += """
            
            
            Previous context:
            \(context)
            """
        }
        
        prompt += """
        
        
        Generate bubbles that:
        - Probe deeper into the topic
        - Suggest alternative perspectives
        - Reference relevant past context
        - Encourage exploration
        
        Each bubble must be ≤7 words and thought-provoking.
        """
        
        return prompt
    }
    
    /// Parse bubbles from JSON response.
    ///
    /// TECHNICAL: Decodes JSON, validates bubble format, filters by confidence.
    ///
    /// - Parameter json: JSON data from LLM
    /// - Returns: Array of validated bubbles
    /// - Throws: DecodingError if JSON is invalid
    private func parseBubbles(from json: Data) throws -> [Bubble] {
        
        // Decode JSON
        struct BubbleResponse: Codable {
            let bubbles: [BubbleData]
        }
        
        struct BubbleData: Codable {
            let text: String
            let type: String
            let confidence: Double
        }
        
        let response = try JSONDecoder().decode(BubbleResponse.self, from: json)
        
        // Convert to Bubble objects and validate
        var validBubbles: [Bubble] = []
        
        for data in response.bubbles {
            // Validate word count
            let wordCount = data.text.split(separator: " ").count
            guard wordCount <= maxWordsPerBubble else {
                Log.app("[BubbleAgent] Skipping bubble (too long): '\(data.text)'", level: .error)
                continue
            }
            
            // Validate confidence
            guard data.confidence >= minConfidence else {
                Log.app("[BubbleAgent] Skipping bubble (low confidence): '\(data.text)'", level: .error)
                continue
            }
            
            // Parse type
            guard let type = BubbleType(rawValue: data.type) else {
                Log.app("[BubbleAgent] Skipping bubble (invalid type): '\(data.text)'", level: .error)
                continue
            }
            
            // Create bubble
            let bubble = Bubble(
                text: data.text,
                type: type,
                confidence: data.confidence
            )
            
            validBubbles.append(bubble)
        }
        
        return validBubbles
    }
}

// ============================================================================
// MARK: - Statistics
// ============================================================================
/// Extension providing statistics and debugging info.
extension BubbleAgent {
    
    /// Get agent statistics.
    ///
    /// TECHNICAL: Returns configuration info.
    ///
    /// - Returns: Dictionary with statistics
    public func getStatistics() async -> [String: Any] {
        return [
            "llmProvider": await llmProvider.name,
            "targetBubbleCount": targetBubbleCount,
            "minConfidence": minConfidence,
            "maxWordsPerBubble": maxWordsPerBubble
        ]
    }
}
