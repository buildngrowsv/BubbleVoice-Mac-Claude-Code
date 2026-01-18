// ============================================================================
// AgentCoordinator.swift - Central Agent Orchestration
// ============================================================================
//
// TECHNICAL: Coordinates all specialized agents (Conversation, Bubble, Artifact)
// to produce a unified response. Runs agents in parallel where possible to
// minimize latency.
//
// PRODUCT CONTEXT: When user speaks, the AI needs to:
// 1. Generate main conversational response (ConversationAgent)
// 2. Generate afterthought bubbles (BubbleAgent) - in parallel
// 3. Generate artifacts if requested (ArtifactAgent) - conditionally
//
// The coordinator orchestrates this complex flow and combines outputs into
// a single AgentResponse.
//
// WHY COORDINATOR PATTERN: Without coordination:
// - Agents don't know about each other
// - No parallel execution (slower)
// - Caller has to manage multiple async calls
// - No single source of truth for "what did AI say"
//
// BECAUSE: The coordinator implements the "orchestration" pattern:
// - Single entry point for all agent operations
// - Parallel execution where possible
// - Error handling and fallbacks
// - Performance tracking
//
// ARCHITECTURE:
// ```
// ConversationOrchestrator
//   ↓
// AgentCoordinator (this file)
//   ↓
// ┌──────────────┬──────────────┬──────────────┐
// │ Conversation │    Bubble    │   Artifact   │
// │    Agent     │    Agent     │    Agent     │
// │  (primary)   │  (parallel)  │ (conditional)│
// └──────────────┴──────────────┴──────────────┘
//   ↓
// AgentResponse
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.1, BUILD_CHECKLIST Phase 6.5
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 6.5
// - Parallel execution pattern for bubble generation
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - AgentCoordinator
// ============================================================================
/// Coordinates all agents to produce unified responses.
///
/// TECHNICAL: Orchestrates ConversationAgent, BubbleAgent, and ArtifactAgent.
/// Runs bubble generation in parallel with conversation for lower latency.
///
/// PRODUCT: The "brain" that coordinates all AI responses.
///
/// THREADING: Actor ensures thread-safe coordination.
///
/// DATE: 2026-01-18
public actor AgentCoordinator {
    
    // ========================================================================
    // MARK: - Dependencies
    // ========================================================================
    
    /// Conversation agent for main responses.
    private let conversationAgent: ConversationAgent
    
    /// Bubble agent for afterthought generation.
    private let bubbleAgent: BubbleAgent
    
    /// Artifact agent for structured data generation.
    private let artifactAgent: ArtifactAgent
    
    /// Conversation memory for context.
    private let conversationMemory: ConversationMemory
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// Whether to generate bubbles in parallel with conversation.
    ///
    /// TECHNICAL: Parallel execution reduces total latency but uses more
    /// LLM tokens (both agents run simultaneously).
    ///
    /// PRODUCT: Faster responses feel more natural in voice conversation.
    private let parallelBubbles: Bool = true
    
    /// Whether to enable bubble generation.
    ///
    /// TECHNICAL: Can be disabled for testing or user preference.
    ///
    /// PRODUCT: Some users might find bubbles distracting.
    private var bubblesEnabled: Bool = true
    
    /// Whether to enable artifact generation.
    ///
    /// TECHNICAL: Can be disabled for testing or user preference.
    ///
    /// PRODUCT: Artifacts require visual UI, might not work in all contexts.
    private var artifactsEnabled: Bool = true
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize agent coordinator.
    ///
    /// - Parameters:
    ///   - conversationAgent: Conversation agent
    ///   - bubbleAgent: Bubble agent
    ///   - artifactAgent: Artifact agent
    ///   - conversationMemory: Conversation memory
    public init(
        conversationAgent: ConversationAgent,
        bubbleAgent: BubbleAgent,
        artifactAgent: ArtifactAgent,
        conversationMemory: ConversationMemory
    ) {
        self.conversationAgent = conversationAgent
        self.bubbleAgent = bubbleAgent
        self.artifactAgent = artifactAgent
        self.conversationMemory = conversationMemory
        
        Log.app("[AgentCoordinator] Initialized")
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Process user input and generate coordinated response.
    ///
    /// TECHNICAL: Main entry point for agent coordination.
    /// - Detects artifact requests
    /// - Runs conversation + bubbles in parallel (if enabled)
    /// - Generates artifacts if requested
    /// - Combines all outputs into AgentResponse
    ///
    /// PRODUCT: This is what gets called when user finishes speaking.
    ///
    /// - Parameters:
    ///   - userInput: User's transcribed speech
    ///   - ragContext: Optional RAG chunks (from RAG service)
    /// - Returns: Coordinated response with text, bubbles, artifacts
    public func processInput(
        _ userInput: String,
        ragContext: [RAGChunk]? = nil
    ) async -> AgentResponse {
        
        let startTime = Date()
        
        Log.app("[AgentCoordinator] Processing input: '\(userInput.prefix(50))...'")
        
        // Detect artifact request
        let artifactType = artifactsEnabled ? 
            await artifactAgent.detectArtifactRequest(userInput) : nil
        
        // Get conversation context for agents
        let recentMessages = await conversationMemory.getRecentMessages(count: 5)
        let contextText = recentMessages.map { "\($0.role.rawValue): \($0.content)" }
            .joined(separator: "\n")
        
        // Generate conversation response and bubbles
        var conversationText: String = ""
        var bubbles: [Bubble]? = nil
        var artifacts: [Artifact]? = nil
        
        do {
            if parallelBubbles && bubblesEnabled {
                // Run conversation and bubbles in parallel
                async let conversationTask = conversationAgent.generateResponse(
                    userInput: userInput,
                    ragContext: ragContext
                )
                
                async let bubblesTask = bubbleAgent.generateBubbles(
                    userInput: userInput,
                    aiResponse: "",  // Don't have response yet, will be less accurate
                    conversationContext: contextText
                )
                
                // Wait for both
                conversationText = try await conversationTask
                let generatedBubbles = await bubblesTask
                bubbles = generatedBubbles.isEmpty ? nil : generatedBubbles
                
            } else {
                // Run conversation first, then bubbles
                conversationText = try await conversationAgent.generateResponse(
                    userInput: userInput,
                    ragContext: ragContext
                )
                
                if bubblesEnabled {
                    let generatedBubbles = await bubbleAgent.generateBubbles(
                        userInput: userInput,
                        aiResponse: conversationText,
                        conversationContext: contextText
                    )
                    bubbles = generatedBubbles.isEmpty ? nil : generatedBubbles
                }
            }
            
            // Generate artifact if requested
            if let type = artifactType {
                let artifact = await artifactAgent.generateArtifact(
                    type: type,
                    userInput: userInput,
                    conversationContext: contextText
                )
                artifacts = artifact.map { [$0] }
            }
            
        } catch {
            // If conversation generation fails, return error message
            Log.app("[AgentCoordinator] Error generating response: \(error)", level: .error)
            conversationText = "I'm sorry, I encountered an error generating a response. Could you try again?"
        }
        
        let processingTime = Date().timeIntervalSince(startTime)
        
        Log.app("[AgentCoordinator] Generated response in \(String(format: "%.2f", processingTime))s")
        Log.app("[AgentCoordinator] - Conversation: \(conversationText.count) chars")
        Log.app("[AgentCoordinator] - Bubbles: \(bubbles?.count ?? 0)")
        Log.app("[AgentCoordinator] - Artifacts: \(artifacts?.count ?? 0)")
        
        return AgentResponse(
            text: conversationText,
            bubbles: bubbles,
            artifacts: artifacts,
            ragContext: ragContext,
            processingTime: processingTime
        )
    }
    
    /// Process input with streaming response.
    ///
    /// TECHNICAL: Streams conversation text as it's generated.
    /// Bubbles and artifacts are still generated in background.
    ///
    /// PRODUCT: Allows UI to show response as it's being generated.
    ///
    /// - Parameters:
    ///   - userInput: User's input
    ///   - ragContext: Optional RAG chunks
    ///   - onChunk: Callback for each text chunk (must be Sendable)
    /// - Returns: Complete response
    public func processInputStreaming(
        _ userInput: String,
        ragContext: [RAGChunk]? = nil,
        onChunk: @escaping @Sendable (String) -> Void
    ) async -> AgentResponse {
        
        let startTime = Date()
        
        Log.app("[AgentCoordinator] Processing input (streaming)")
        
        // Detect artifact request
        let artifactType = artifactsEnabled ? 
            await artifactAgent.detectArtifactRequest(userInput) : nil
        
        // Get conversation context
        let recentMessages = await conversationMemory.getRecentMessages(count: 5)
        let contextText = recentMessages.map { "\($0.role.rawValue): \($0.content)" }
            .joined(separator: "\n")
        
        var conversationText: String = ""
        var bubbles: [Bubble]? = nil
        var artifacts: [Artifact]? = nil
        
        do {
            // Start bubble generation in background
            let bubblesTask = Task {
                guard bubblesEnabled else { return [Bubble]() }
                return await bubbleAgent.generateBubbles(
                    userInput: userInput,
                    aiResponse: "",
                    conversationContext: contextText
                )
            }
            
            // Stream conversation response
            conversationText = try await conversationAgent.generateStreamingResponse(
                userInput: userInput,
                ragContext: ragContext,
                onChunk: onChunk
            )
            
            // Wait for bubbles
            let generatedBubbles = await bubblesTask.value
            bubbles = generatedBubbles.isEmpty ? nil : generatedBubbles
            
            // Generate artifact if requested
            if let type = artifactType {
                let artifact = await artifactAgent.generateArtifact(
                    type: type,
                    userInput: userInput,
                    conversationContext: contextText
                )
                artifacts = artifact.map { [$0] }
            }
            
        } catch {
            Log.app("[AgentCoordinator] Error in streaming: \(error)", level: .error)
            conversationText = "I'm sorry, I encountered an error. Could you try again?"
        }
        
        let processingTime = Date().timeIntervalSince(startTime)
        
        return AgentResponse(
            text: conversationText,
            bubbles: bubbles,
            artifacts: artifacts,
            ragContext: ragContext,
            processingTime: processingTime
        )
    }
    
    /// Enable or disable bubble generation.
    ///
    /// PRODUCT: Allows user to turn off bubbles if they find them distracting.
    ///
    /// - Parameter enabled: Whether to enable bubbles
    public func setBubblesEnabled(_ enabled: Bool) {
        bubblesEnabled = enabled
        Log.app("[AgentCoordinator] Bubbles \(enabled ? "enabled" : "disabled")")
    }
    
    /// Enable or disable artifact generation.
    ///
    /// PRODUCT: Allows user to turn off artifacts.
    ///
    /// - Parameter enabled: Whether to enable artifacts
    public func setArtifactsEnabled(_ enabled: Bool) {
        artifactsEnabled = enabled
        Log.app("[AgentCoordinator] Artifacts \(enabled ? "enabled" : "disabled")")
    }
    
    /// Reset processing state (for interruption).
    ///
    /// TECHNICAL: Called when user interrupts AI mid-response.
    /// Cancels any pending agent operations.
    ///
    /// PRODUCT: Ensures clean state after interruption.
    public func resetProcessing() {
        Log.app("[AgentCoordinator] Reset processing state")
        // TODO: Implement cancellation of pending agent tasks
    }
}

// ============================================================================
// MARK: - Statistics
// ============================================================================
/// Extension providing statistics and debugging info.
extension AgentCoordinator {
    
    /// Get coordinator statistics.
    ///
    /// TECHNICAL: Returns configuration and agent info.
    /// Note: Returns String representation to avoid Sendable issues with [String: Any].
    ///
    /// - Returns: Statistics string
    public func getStatistics() async -> String {
        let convStats = await conversationAgent.getStatistics()
        let bubbleStats = await bubbleAgent.getStatistics()
        let artifactStats = await artifactAgent.getStatistics()
        
        return """
        AgentCoordinator Statistics:
        - Parallel Bubbles: \(parallelBubbles)
        - Bubbles Enabled: \(bubblesEnabled)
        - Artifacts Enabled: \(artifactsEnabled)
        - Conversation Agent: \(convStats)
        - Bubble Agent: \(bubbleStats)
        - Artifact Agent: \(artifactStats)
        """
    }
}
