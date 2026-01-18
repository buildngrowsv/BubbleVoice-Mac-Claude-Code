// ============================================================================
// ContextBuilder.swift - LLM Context/Prompt Builder
// ============================================================================
//
// TECHNICAL: Formats conversation history and retrieved context into
// prompts for LLM providers. Manages token budgets and context windows.
//
// PRODUCT CONTEXT: The AI needs context to respond intelligently:
// - Recent conversation history (what we just discussed)
// - Retrieved memories (what we discussed before)
// - System instructions (how to behave)
//
// WHY A BUILDER: Different LLMs have different:
// - Context window sizes (4K to 1M+ tokens)
// - Prompt formats (ChatML, Llama format, etc.)
// - Token counting methods
// - System prompt handling
//
// BECAUSE: Centralizing prompt building allows us to:
// - Ensure prompts fit within token limits
// - Format consistently across providers
// - Add/remove context intelligently
// - Debug prompt issues easily
//
// ARCHITECTURE:
// ```
// ConversationOrchestrator
//   ↓
// ContextBuilder
//   ↓ (reads from)
// ConversationMemory
//   ↓ (formats for)
// LLMProvider
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 5.5
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 5
// - Simple token-based truncation, no RAG retrieval yet
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - ContextBuilder
// ============================================================================
/// Builds LLM prompts with conversation history and context.
///
/// TECHNICAL: Takes conversation messages, formats them for LLM,
/// manages token budget, adds system prompt.
///
/// PRODUCT: Ensures AI has appropriate context without exceeding limits.
///
/// DATE: 2026-01-18
public actor ContextBuilder {
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// Default system prompt for the AI.
    ///
    /// TECHNICAL: Defines AI personality and behavior.
    /// Can be overridden per request.
    ///
    /// PRODUCT: This is the AI's "personality" - how it responds to users.
    private let defaultSystemPrompt = """
    You are a helpful, thoughtful voice AI assistant. You engage in natural conversation \
    and provide clear, concise responses. You remember past conversations and reference \
    them when relevant. You're friendly but professional, and you adapt your tone to \
    match the user's needs.
    
    Keep responses conversational and concise - this is voice interaction, not text. \
    Aim for 2-3 sentences unless more detail is requested.
    """
    
    /// Approximate tokens per character.
    ///
    /// TECHNICAL: Rough estimate for token counting.
    /// Actual tokenization varies by model (GPT uses ~4 chars/token,
    /// Claude uses ~3.5 chars/token).
    ///
    /// WHY 4.0: Conservative estimate that works across most models.
    private let charsPerToken: Double = 4.0
    
    /// Default maximum tokens for context.
    ///
    /// TECHNICAL: Leaves room for response generation.
    /// Most models have 4K-8K context windows, we use 3K to be safe.
    ///
    /// PRODUCT: Ensures prompts fit within model limits.
    private let defaultMaxContextTokens: Int = 3000
    
    // ========================================================================
    // MARK: - Dependencies
    // ========================================================================
    
    /// Conversation memory for retrieving history.
    private let conversationMemory: ConversationMemory
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize context builder.
    ///
    /// - Parameter conversationMemory: Conversation memory instance
    public init(conversationMemory: ConversationMemory) {
        self.conversationMemory = conversationMemory
        Log.app("[ContextBuilder] Initialized")
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Build prompt for LLM with conversation history.
    ///
    /// TECHNICAL: Formats recent messages into prompt, manages token budget.
    /// Returns system prompt and user prompt separately for provider flexibility.
    ///
    /// PRODUCT: Gives AI appropriate context to respond intelligently.
    ///
    /// - Parameters:
    ///   - userMessage: Current user message
    ///   - systemPrompt: Optional custom system prompt
    ///   - maxTokens: Maximum tokens for context
    ///   - includeHistory: Whether to include conversation history
    /// - Returns: Tuple of (systemPrompt, fullPrompt)
    public func buildPrompt(
        userMessage: String,
        systemPrompt: String? = nil,
        maxTokens: Int? = nil,
        includeHistory: Bool = true
    ) async -> (systemPrompt: String, prompt: String) {
        
        let system = systemPrompt ?? defaultSystemPrompt
        let maxContextTokens = maxTokens ?? defaultMaxContextTokens
        
        // If not including history, just return user message
        guard includeHistory else {
            Log.app("[ContextBuilder] Building prompt without history")
            return (system, userMessage)
        }
        
        // Get recent conversation history
        let recentMessages = await conversationMemory.getRecentMessages(count: 20)
        
        // Calculate available tokens
        let systemTokens = estimateTokens(text: system)
        let userMessageTokens = estimateTokens(text: userMessage)
        let availableTokens = maxContextTokens - systemTokens - userMessageTokens
        
        guard availableTokens > 0 else {
            // No room for history
            Log.app("[ContextBuilder] No room for history (system: \(systemTokens), user: \(userMessageTokens))")
            return (system, userMessage)
        }
        
        // Build history string within token budget
        let historyText = buildHistoryText(
            messages: recentMessages,
            maxTokens: availableTokens
        )
        
        // Combine history and current message
        let fullPrompt: String
        if historyText.isEmpty {
            fullPrompt = userMessage
        } else {
            fullPrompt = """
            Previous conversation:
            \(historyText)
            
            Current message:
            \(userMessage)
            """
        }
        
        let totalTokens = systemTokens + estimateTokens(text: fullPrompt)
        Log.app("[ContextBuilder] Built prompt: \(totalTokens) tokens (system: \(systemTokens), context: \(totalTokens - systemTokens))")
        
        return (system, fullPrompt)
    }
    
    /// Build prompt with explicit message history.
    ///
    /// TECHNICAL: Allows caller to provide specific messages instead of
    /// pulling from conversation memory.
    ///
    /// - Parameters:
    ///   - messages: Messages to include
    ///   - userMessage: Current user message
    ///   - systemPrompt: Optional system prompt
    ///   - maxTokens: Maximum tokens
    /// - Returns: Tuple of (systemPrompt, fullPrompt)
    public func buildPromptWithMessages(
        messages: [Message],
        userMessage: String,
        systemPrompt: String? = nil,
        maxTokens: Int? = nil
    ) -> (systemPrompt: String, prompt: String) {
        
        let system = systemPrompt ?? defaultSystemPrompt
        let maxContextTokens = maxTokens ?? defaultMaxContextTokens
        
        // Calculate available tokens
        let systemTokens = estimateTokens(text: system)
        let userMessageTokens = estimateTokens(text: userMessage)
        let availableTokens = maxContextTokens - systemTokens - userMessageTokens
        
        guard availableTokens > 0 else {
            Log.app("[ContextBuilder] No room for history")
            return (system, userMessage)
        }
        
        // Build history string
        let historyText = buildHistoryText(
            messages: messages,
            maxTokens: availableTokens
        )
        
        // Combine
        let fullPrompt: String
        if historyText.isEmpty {
            fullPrompt = userMessage
        } else {
            fullPrompt = """
            Previous conversation:
            \(historyText)
            
            Current message:
            \(userMessage)
            """
        }
        
        return (system, fullPrompt)
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Build history text from messages within token budget.
    ///
    /// TECHNICAL: Formats messages as text, truncates to fit budget.
    /// Prioritizes recent messages (works backwards from newest).
    ///
    /// - Parameters:
    ///   - messages: Messages to format
    ///   - maxTokens: Maximum tokens for history
    /// - Returns: Formatted history text
    private func buildHistoryText(
        messages: [Message],
        maxTokens: Int
    ) -> String {
        var historyLines: [String] = []
        var totalTokens = 0
        
        // Work backwards from most recent
        for message in messages.reversed() {
            let line = formatMessage(message)
            let lineTokens = estimateTokens(text: line)
            
            // Check if adding this message would exceed budget
            if totalTokens + lineTokens > maxTokens {
                break
            }
            
            historyLines.insert(line, at: 0)
            totalTokens += lineTokens
        }
        
        return historyLines.joined(separator: "\n")
    }
    
    /// Format a single message for display.
    ///
    /// TECHNICAL: Converts Message to readable text format.
    ///
    /// - Parameter message: Message to format
    /// - Returns: Formatted string
    private func formatMessage(_ message: Message) -> String {
        let role = message.role == .user ? "User" : "Assistant"
        return "\(role): \(message.content)"
    }
    
    /// Estimate token count for text.
    ///
    /// TECHNICAL: Simple character-based estimation.
    /// Not accurate but good enough for budget management.
    ///
    /// - Parameter text: Text to estimate
    /// - Returns: Estimated token count
    private func estimateTokens(text: String) -> Int {
        return Int(ceil(Double(text.count) / charsPerToken))
    }
}

// ============================================================================
// MARK: - Utilities
// ============================================================================
/// Extension providing utility methods.
extension ContextBuilder {
    
    /// Get token budget information.
    ///
    /// TECHNICAL: Returns token counts for debugging.
    ///
    /// - Parameters:
    ///   - systemPrompt: System prompt text
    ///   - userMessage: User message text
    ///   - historyMessages: History messages
    /// - Returns: Dictionary with token counts
    public func getTokenBudget(
        systemPrompt: String? = nil,
        userMessage: String,
        historyMessages: [Message] = []
    ) -> [String: Int] {
        let system = systemPrompt ?? defaultSystemPrompt
        let systemTokens = estimateTokens(text: system)
        let userTokens = estimateTokens(text: userMessage)
        
        let historyText = historyMessages.map { formatMessage($0) }.joined(separator: "\n")
        let historyTokens = estimateTokens(text: historyText)
        
        return [
            "systemTokens": systemTokens,
            "userTokens": userTokens,
            "historyTokens": historyTokens,
            "totalTokens": systemTokens + userTokens + historyTokens,
            "maxTokens": defaultMaxContextTokens,
            "remainingTokens": defaultMaxContextTokens - (systemTokens + userTokens + historyTokens)
        ]
    }
}
