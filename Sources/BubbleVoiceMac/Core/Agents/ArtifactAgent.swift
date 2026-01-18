// ============================================================================
// ArtifactAgent.swift - Structured Artifact Generation Agent
// ============================================================================
//
// TECHNICAL: Generates structured JSON artifacts (charts, tables, cards, etc.)
// when user requests visualization or organization of information. Uses LLM
// with JSON output to create valid artifact data.
//
// PRODUCT CONTEXT: Artifacts are rich visual components that complement
// voice conversation. When user says things like:
// - "Create a pros and cons list"
// - "Show me a timeline"
// - "Make a checklist"
// - "Compare these options"
//
// The AI generates structured JSON that gets rendered as native SwiftUI
// components with beautiful, marketing-polished UX.
//
// WHY SEPARATE AGENT: Artifact generation has different requirements:
// - Strict JSON schema validation
// - Different prompt engineering
// - Optional (not every response needs artifacts)
// - Can be generated in parallel with conversation
//
// BECAUSE: Mixing artifact generation with conversation makes prompts
// complex and error-prone. Separating allows us to:
// - Tune artifact quality independently
// - Skip artifact generation when not needed
// - Validate schemas rigorously
// - Test artifact rendering separately
//
// ARCHITECTURE:
// ```
// AgentCoordinator
//   ↓ (when artifact detected)
// ArtifactAgent (this file)
//   ↓
// LLMProvider (JSON generation)
//   ↓
// [Artifact, Artifact, ...]
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.1, BUILD_CHECKLIST Phase 6.4
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 6.4
// - JSON-based artifact generation for SwiftUI rendering
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - ArtifactAgent
// ============================================================================
/// Generates structured artifacts using LLM.
///
/// TECHNICAL: Detects artifact requests, generates valid JSON conforming
/// to artifact schemas, validates output.
///
/// PRODUCT: Creates beautiful visual components from conversation.
///
/// THREADING: Actor ensures thread-safe access to dependencies.
///
/// DATE: 2026-01-18
public actor ArtifactAgent {
    
    // ========================================================================
    // MARK: - Dependencies
    // ========================================================================
    
    /// LLM provider for generating artifacts.
    private let llmProvider: any LLMProvider
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// System prompt for artifact generation.
    ///
    /// TECHNICAL: Instructs LLM on how to generate valid artifact JSON.
    ///
    /// PRODUCT: Ensures artifacts are well-structured and render beautifully.
    private let systemPrompt = """
    You are an artifact generation assistant. Your job is to create structured \
    JSON data for visual components based on user requests.
    
    SUPPORTED ARTIFACT TYPES:
    1. progressChart - Progress tracking with bars/lines
    2. dataTable - Tabular data with rows and columns
    3. comparisonCard - Pros/cons comparison
    4. checklist - Action items with completion status
    5. timeline - Project timeline with milestones
    
    RULES:
    - Generate valid JSON only, no other text
    - Follow the exact schema for each artifact type
    - Make data realistic and relevant to the conversation
    - Use clear, concise labels
    - Ensure data is properly formatted
    
    EXAMPLE (comparisonCard):
    {
      "type": "comparisonCard",
      "title": "iPhone vs Android",
      "pros": ["Better privacy", "Seamless ecosystem", "Long support"],
      "cons": ["Higher price", "Less customization", "Walled garden"]
    }
    """
    
    /// Maximum tokens for artifact generation.
    ///
    /// TECHNICAL: Artifacts can be large (tables with many rows).
    /// ~1000 tokens = ~750 words = substantial artifact.
    private let maxArtifactTokens: Int = 1000
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize artifact agent.
    ///
    /// - Parameter llmProvider: LLM provider for generation
    public init(llmProvider: any LLMProvider) {
        self.llmProvider = llmProvider
        Task {
            let name = await llmProvider.name
            await MainActor.run {
                Log.app("[ArtifactAgent] Initialized with \(name)")
            }
        }
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Detect if user input requests an artifact.
    ///
    /// TECHNICAL: Simple keyword-based detection for now.
    /// Future: Use LLM for intent classification.
    ///
    /// PRODUCT: Determines whether to generate an artifact.
    ///
    /// - Parameter userInput: User's input text
    /// - Returns: Detected artifact type, or nil if none
    public func detectArtifactRequest(_ userInput: String) -> ArtifactType? {
        let lowercased = userInput.lowercased()
        
        // Progress chart keywords
        if lowercased.contains("progress") || lowercased.contains("chart") || 
           lowercased.contains("graph") || lowercased.contains("track") {
            return .progressChart
        }
        
        // Data table keywords
        if lowercased.contains("table") || lowercased.contains("spreadsheet") ||
           lowercased.contains("rows") || lowercased.contains("columns") {
            return .dataTable
        }
        
        // Comparison card keywords
        if lowercased.contains("pros") || lowercased.contains("cons") ||
           lowercased.contains("compare") || lowercased.contains("versus") ||
           lowercased.contains("vs") {
            return .comparisonCard
        }
        
        // Checklist keywords
        if lowercased.contains("checklist") || lowercased.contains("todo") ||
           lowercased.contains("action items") || lowercased.contains("tasks") {
            return .checklist
        }
        
        // Timeline keywords
        if lowercased.contains("timeline") || lowercased.contains("roadmap") ||
           lowercased.contains("schedule") || lowercased.contains("milestones") {
            return .timeline
        }
        
        return nil
    }
    
    /// Generate an artifact based on conversation context.
    ///
    /// TECHNICAL: Builds prompt with context, calls LLM, parses and validates JSON.
    ///
    /// PRODUCT: Creates beautiful visual component from conversation.
    ///
    /// - Parameters:
    ///   - type: Type of artifact to generate
    ///   - userInput: User's input
    ///   - conversationContext: Conversation context
    /// - Returns: Generated artifact, or nil if generation fails
    public func generateArtifact(
        type: ArtifactType,
        userInput: String,
        conversationContext: String? = nil
    ) async -> Artifact? {
        
        let startTime = Date()
        
        Log.app("[ArtifactAgent] Generating \(type.rawValue) artifact")
        
        // Build prompt
        let prompt = buildArtifactPrompt(
            type: type,
            userInput: userInput,
            conversationContext: conversationContext
        )
        
        do {
            // Generate JSON using LLM
            let response = try await llmProvider.generate(
                prompt: prompt,
                systemPrompt: systemPrompt,
                temperature: 0.3,  // Lower temperature for structured output
                maxTokens: maxArtifactTokens
            )
            
            // Parse JSON
            guard let jsonData = extractJSON(from: response) else {
                Log.app("[ArtifactAgent] Failed to extract JSON from response", level: .error)
                return nil
            }
            
            // Validate and create artifact
            let artifact = try await validateAndCreateArtifact(
                type: type,
                jsonData: jsonData
            )
            
            let duration = Date().timeIntervalSince(startTime)
            Log.app("[ArtifactAgent] Generated artifact in \(String(format: "%.2f", duration))s")
            
            return artifact
            
        } catch {
            Log.app("[ArtifactAgent] Failed to generate artifact: \(error)", level: .error)
            return nil
        }
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Build prompt for artifact generation.
    ///
    /// TECHNICAL: Combines type-specific instructions with conversation context.
    ///
    /// - Parameters:
    ///   - type: Artifact type
    ///   - userInput: User's input
    ///   - conversationContext: Optional context
    /// - Returns: Formatted prompt
    private func buildArtifactPrompt(
        type: ArtifactType,
        userInput: String,
        conversationContext: String?
    ) -> String {
        
        var prompt = """
        Generate a \(type.rawValue) artifact for this request:
        
        User request: \(userInput)
        """
        
        if let context = conversationContext {
            prompt += """
            
            
            Conversation context:
            \(context)
            """
        }
        
        // Add type-specific instructions
        prompt += "\n\n" + getTypeInstructions(for: type)
        
        prompt += """
        
        
        Respond with valid JSON only, no other text.
        """
        
        return prompt
    }
    
    /// Get type-specific instructions.
    ///
    /// TECHNICAL: Provides schema and examples for each artifact type.
    ///
    /// - Parameter type: Artifact type
    /// - Returns: Instructions string
    private func getTypeInstructions(for type: ArtifactType) -> String {
        switch type {
        case .progressChart:
            return """
            Generate a progress chart with this JSON structure:
            {
              "title": "Chart title",
              "data": [
                {"label": "Item 1", "value": 75, "target": 100},
                {"label": "Item 2", "value": 50, "target": 100}
              ]
            }
            """
            
        case .dataTable:
            return """
            Generate a data table with this JSON structure:
            {
              "title": "Table title",
              "headers": ["Column 1", "Column 2", "Column 3"],
              "rows": [
                ["Value 1", "Value 2", "Value 3"],
                ["Value 4", "Value 5", "Value 6"]
              ]
            }
            """
            
        case .comparisonCard:
            return """
            Generate a comparison card with this JSON structure:
            {
              "title": "Comparison title",
              "pros": ["Pro 1", "Pro 2", "Pro 3"],
              "cons": ["Con 1", "Con 2", "Con 3"]
            }
            """
            
        case .checklist:
            return """
            Generate a checklist with this JSON structure:
            {
              "title": "Checklist title",
              "items": [
                {"text": "Task 1", "completed": false},
                {"text": "Task 2", "completed": false}
              ]
            }
            """
            
        case .timeline:
            return """
            Generate a timeline with this JSON structure:
            {
              "title": "Timeline title",
              "milestones": [
                {"date": "2026-01-01", "title": "Milestone 1", "description": "Description"},
                {"date": "2026-02-01", "title": "Milestone 2", "description": "Description"}
              ]
            }
            """
            
        case .image:
            return """
            Image artifacts are not yet supported.
            """
        }
    }
    
    /// Extract JSON from LLM response.
    ///
    /// TECHNICAL: LLM might include markdown code blocks or extra text.
    /// This extracts the JSON portion.
    ///
    /// - Parameter response: LLM response text
    /// - Returns: JSON data, or nil if extraction fails
    private func extractJSON(from response: String) -> Data? {
        var jsonString = response.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove markdown code blocks if present
        if jsonString.hasPrefix("```json") {
            jsonString = jsonString.replacingOccurrences(of: "```json", with: "")
            jsonString = jsonString.replacingOccurrences(of: "```", with: "")
            jsonString = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)
        } else if jsonString.hasPrefix("```") {
            jsonString = jsonString.replacingOccurrences(of: "```", with: "")
            jsonString = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        return jsonString.data(using: .utf8)
    }
    
    /// Validate JSON and create artifact.
    ///
    /// TECHNICAL: Validates JSON structure, creates Artifact object.
    ///
    /// - Parameters:
    ///   - type: Artifact type
    ///   - jsonData: JSON data
    /// - Returns: Validated artifact
    /// - Throws: DecodingError if validation fails
    private func validateAndCreateArtifact(
        type: ArtifactType,
        jsonData: Data
    ) async throws -> Artifact {
        
        // Parse JSON to validate structure
        let json = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any]
        
        guard let json = json, let title = json["title"] as? String else {
            throw LLMError.parsingError(
                provider: await llmProvider.name,
                reason: "Invalid artifact JSON structure"
            )
        }
        
        // Create artifact
        return Artifact(
            type: type,
            title: title,
            data: jsonData
        )
    }
}

// ============================================================================
// MARK: - Statistics
// ============================================================================
/// Extension providing statistics and debugging info.
extension ArtifactAgent {
    
    /// Get agent statistics.
    ///
    /// TECHNICAL: Returns configuration info.
    ///
    /// - Returns: Statistics string
    public func getStatistics() async -> String {
        let providerName = await llmProvider.name
        return "LLM: \(providerName), MaxTokens: \(maxArtifactTokens)"
    }
}
