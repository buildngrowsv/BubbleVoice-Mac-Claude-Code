// ============================================================================
// ConversationAgent.swift - Main Conversational Response Agent
// ============================================================================
//
// TECHNICAL: Handles generation of main conversational responses using LLM.
// Integrates with RAG for context retrieval and conversation memory for history.
//
// PRODUCT CONTEXT: This is the "main voice" of the AI - the spoken response
// to user's input. It should be:
// - Natural and conversational
// - Contextually aware (remembers past conversations)
// - Concise (voice, not text)
// - Helpful and thoughtful
//
// WHY A DEDICATED AGENT: Separating conversation from bubbles and artifacts
// allows us to:
// - Run bubble generation in parallel (faster response)
// - Tune conversation separately from other outputs
// - Test conversation quality independently
// - Swap LLM providers easily
//
// BECAUSE: In the original design, everything was one monolithic LLM call.
// This made it slow, hard to tune, and difficult to optimize different aspects.
//
// ARCHITECTURE:
// ```
// AgentCoordinator
//   ↓
// ConversationAgent (this file)
//   ↓
// [ContextBuilder, LLMProvider, ConversationMemory]
//   ↓
// Response Text (for TTS)
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.1
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 6
// - Separated from AgentCoordinator for modularity
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - ConversationAgent
// ============================================================================
/// Generates main conversational responses using LLM.
///
/// TECHNICAL: Takes user input, retrieves context from RAG and conversation
/// history, formats prompt, calls LLM, returns response text.
///
/// PRODUCT: The AI's spoken response to user's input.
///
/// THREADING: Actor ensures thread-safe access to dependencies.
///
/// DATE: 2026-01-18
public actor ConversationAgent {
    
    // ========================================================================
    // MARK: - Dependencies
    // ========================================================================
    
    /// LLM provider for generating responses.
    private let llmProvider: any LLMProvider
    
    /// Context builder for formatting prompts.
    private let contextBuilder: ContextBuilder
    
    /// Conversation memory for history.
    private let conversationMemory: ConversationMemory
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// Custom system prompt for conversation agent.
    ///
    /// TECHNICAL: Defines the AI's personality and behavior.
    ///
    /// PRODUCT: This shapes how the AI responds - tone, style, verbosity.
    private let systemPrompt = """
    You are a helpful, thoughtful voice AI assistant. You engage in natural \
    conversation and provide clear, concise responses.
    
    IMPORTANT: This is voice interaction, not text chat. Keep responses:
    - Conversational and natural (like talking to a friend)
    - Concise (2-3 sentences unless more detail requested)
    - Clear (avoid jargon unless user uses it)
    - Warm but professional
    
    You have access to past conversations through context. Reference them naturally \
    when relevant, but don't force it.
    
    If you're unsure, say so. If you need clarification, ask.
    """
    
    /// Maximum tokens for response.
    ///
    /// TECHNICAL: Limits response length to keep it concise for voice.
    /// ~150 tokens = ~100 words = ~30 seconds of speech.
    private let maxResponseTokens: Int = 150
    
    /// Maximum tokens for context.
    ///
    /// TECHNICAL: Leaves room for response generation.
    private let maxContextTokens: Int = 3000
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize conversation agent.
    ///
    /// - Parameters:
    ///   - llmProvider: LLM provider for generation
    ///   - contextBuilder: Context builder for prompts
    ///   - conversationMemory: Conversation memory for history
    public init(
        llmProvider: any LLMProvider,
        contextBuilder: ContextBuilder,
        conversationMemory: ConversationMemory
    ) {
        self.llmProvider = llmProvider
        self.contextBuilder = contextBuilder
        self.conversationMemory = conversationMemory
        
        Task {
            let name = await llmProvider.name
            await MainActor.run {
                Log.app("[ConversationAgent] Initialized with \(name)")
            }
        }
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Generate conversational response to user input.
    ///
    /// TECHNICAL: Main entry point for conversation generation.
    /// - Builds prompt with context
    /// - Calls LLM
    /// - Saves to conversation memory
    /// - Returns response text
    ///
    /// PRODUCT: This is what the AI says back to the user.
    ///
    /// - Parameters:
    ///   - userInput: User's transcribed speech
    ///   - ragContext: Optional RAG chunks to include (from coordinator)
    /// - Returns: Response text
    /// - Throws: LLMError if generation fails
    public func generateResponse(
        userInput: String,
        ragContext: [RAGChunk]? = nil
    ) async throws -> String {
        
        let startTime = Date()
        
        Log.app("[ConversationAgent] Generating response for input: '\(userInput.prefix(50))...'")
        
        // Add user message to conversation memory
        await conversationMemory.addMessage(role: .user, content: userInput)
        
        // Build prompt with context
        let (system, prompt) = await buildPromptWithRAG(
            userInput: userInput,
            ragContext: ragContext
        )
        
        // Generate response using LLM
        let response = try await llmProvider.generate(
            prompt: prompt,
            systemPrompt: system,
            temperature: 0.7,
            maxTokens: maxResponseTokens
        )
        
        // Add assistant message to conversation memory
        await conversationMemory.addMessage(role: .assistant, content: response)
        
        let duration = Date().timeIntervalSince(startTime)
        Log.app("[ConversationAgent] Generated response in \(String(format: "%.2f", duration))s: '\(response.prefix(50))...'")
        
        return response
    }
    
    /// Generate streaming response to user input.
    ///
    /// TECHNICAL: Streams response tokens as they're generated.
    /// Useful for showing "AI is thinking" with partial text.
    ///
    /// PRODUCT: Allows UI to show response as it's being generated.
    ///
    /// - Parameters:
    ///   - userInput: User's transcribed speech
    ///   - ragContext: Optional RAG chunks
    ///   - onChunk: Callback for each chunk
    /// - Returns: Complete response text
    /// - Throws: LLMError if generation fails
    public func generateStreamingResponse(
        userInput: String,
        ragContext: [RAGChunk]? = nil,
        onChunk: @escaping (String) -> Void
    ) async throws -> String {
        
        Log.app("[ConversationAgent] Generating streaming response")
        
        // Add user message to conversation memory
        await conversationMemory.addMessage(role: .user, content: userInput)
        
        // Build prompt with context
        let (system, prompt) = await buildPromptWithRAG(
            userInput: userInput,
            ragContext: ragContext
        )
        
        // Generate streaming response
        var fullResponse = ""
        
        for try await chunk in try await llmProvider.generateStream(
            prompt: prompt,
            systemPrompt: system,
            temperature: 0.7,
            maxTokens: maxResponseTokens
        ) {
            fullResponse += chunk
            onChunk(chunk)
        }
        
        // Add assistant message to conversation memory
        await conversationMemory.addMessage(role: .assistant, content: fullResponse)
        
        Log.app("[ConversationAgent] Streaming complete: '\(fullResponse.prefix(50))...'")
        
        return fullResponse
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Build prompt with RAG context.
    ///
    /// TECHNICAL: Combines user input, conversation history, and RAG chunks
    /// into a formatted prompt for the LLM.
    ///
    /// - Parameters:
    ///   - userInput: User's input
    ///   - ragContext: Optional RAG chunks
    /// - Returns: Tuple of (systemPrompt, fullPrompt)
    private func buildPromptWithRAG(
        userInput: String,
        ragContext: [RAGChunk]?
    ) async -> (systemPrompt: String, prompt: String) {
        
        // If we have RAG context, format it
        var enhancedInput = userInput
        
        if let chunks = ragContext, !chunks.isEmpty {
            let ragText = chunks.map { chunk in
                "[\(formatDate(chunk.timestamp))]: \(chunk.text)"
            }.joined(separator: "\n\n")
            
            enhancedInput = """
            Relevant context from past conversations:
            \(ragText)
            
            Current question/input:
            \(userInput)
            """
            
            Log.app("[ConversationAgent] Added \(chunks.count) RAG chunks to prompt")
        }
        
        // Build prompt with conversation history
        return await contextBuilder.buildPrompt(
            userMessage: enhancedInput,
            systemPrompt: systemPrompt,
            maxTokens: maxContextTokens,
            includeHistory: true
        )
    }
    
    /// Format date for RAG context.
    ///
    /// TECHNICAL: Converts timestamp to relative format (e.g., "2 days ago").
    ///
    /// - Parameter date: Date to format
    /// - Returns: Formatted string
    private func formatDate(_ date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        let days = Int(interval / 86400)
        
        if days == 0 {
            return "earlier today"
        } else if days == 1 {
            return "yesterday"
        } else if days < 7 {
            return "\(days) days ago"
        } else if days < 30 {
            let weeks = days / 7
            return "\(weeks) week\(weeks == 1 ? "" : "s") ago"
        } else {
            let months = days / 30
            return "\(months) month\(months == 1 ? "" : "s") ago"
        }
    }
}

// ============================================================================
// MARK: - Statistics
// ============================================================================
/// Extension providing statistics and debugging info.
extension ConversationAgent {
    
    /// Get agent statistics.
    ///
    /// TECHNICAL: Returns info about LLM provider and configuration.
    ///
    /// - Returns: Dictionary with statistics
    public func getStatistics() async -> [String: Any] {
        return [
            "llmProvider": await llmProvider.name,
            "maxResponseTokens": maxResponseTokens,
            "maxContextTokens": maxContextTokens
        ]
    }
}
