// ============================================================================
// ConversationMemory.swift - Simple In-Memory Conversation Storage
// ============================================================================
//
// TECHNICAL: Provides a simple in-memory storage for conversation history.
// This is a Phase 5 foundation that will be enhanced with ObjectBox vector
// search in a future iteration.
//
// PRODUCT CONTEXT: Users want the AI to remember past conversations:
// - "What did we discuss about X?"
// - Natural references to previous topics
// - Continuity across sessions
//
// WHY START SIMPLE: Before adding complex vector search, we need:
// - Basic conversation storage
// - Message models
// - Retrieval interface
// - Testing infrastructure
//
// BECAUSE: Building incrementally allows us to:
// - Test the conversation flow first
// - Add ObjectBox dependency separately
// - Validate the architecture
// - Ship faster with basic memory
//
// ARCHITECTURE:
// ```
// ConversationOrchestrator
//   ↓
// ConversationMemory (this file)
//   ↓
// In-Memory Storage (Array)
//   ↓
// Future: ObjectBox Vector Store
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 5.1-5.4
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 5
// - Simple in-memory storage, ObjectBox deferred
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - Conversation Models
// ============================================================================

/// Represents a complete conversation session.
///
/// TECHNICAL: A conversation is a series of messages between user and AI.
/// Each conversation has a unique ID and timestamp.
///
/// PRODUCT: Users can have multiple conversations over time.
/// Each conversation maintains its own context.
///
/// DATE: 2026-01-18
public struct Conversation: Identifiable, Codable, Sendable {
    
    /// Unique identifier for this conversation.
    public let id: String
    
    /// When this conversation started.
    public let createdAt: Date
    
    /// When this conversation was last updated.
    public var updatedAt: Date
    
    /// Title/summary of conversation (optional).
    ///
    /// TECHNICAL: Can be auto-generated from first message or user-provided.
    public var title: String?
    
    /// Messages in this conversation.
    ///
    /// TECHNICAL: Ordered chronologically (oldest first).
    public var messages: [Message]
    
    /// Initialize a new conversation.
    public init(
        id: String = UUID().uuidString,
        createdAt: Date = Date(),
        title: String? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = createdAt
        self.title = title
        self.messages = []
    }
}

/// Represents a single message in a conversation.
///
/// TECHNICAL: Messages alternate between user and assistant.
/// Each message has content, role, and timestamp.
///
/// PRODUCT: The conversation history that users see and AI references.
///
/// DATE: 2026-01-18
public struct Message: Identifiable, Codable, Sendable {
    
    /// Unique identifier for this message.
    public let id: String
    
    /// Message role (user or assistant).
    public let role: MessageRole
    
    /// Message content (text).
    public let content: String
    
    /// When this message was created.
    public let timestamp: Date
    
    /// Conversation ID this message belongs to.
    public let conversationId: String
    
    /// Initialize a new message.
    public init(
        id: String = UUID().uuidString,
        role: MessageRole,
        content: String,
        timestamp: Date = Date(),
        conversationId: String
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.conversationId = conversationId
    }
}

/// Message role (user or assistant).
public enum MessageRole: String, Codable, Sendable {
    case user
    case assistant
}

// ============================================================================
// MARK: - ConversationMemory
// ============================================================================
/// Simple in-memory conversation storage.
///
/// TECHNICAL: Stores conversations in memory using arrays.
/// Provides basic CRUD operations and simple retrieval.
///
/// PRODUCT: Allows AI to reference recent conversation history.
/// Foundation for future vector search enhancement.
///
/// THREADING: Actor ensures thread-safe access to conversations.
///
/// DATE: 2026-01-18
public actor ConversationMemory {
    
    // ========================================================================
    // MARK: - State
    // ========================================================================
    
    /// All conversations stored in memory.
    ///
    /// TECHNICAL: Ordered by creation date (newest first).
    /// In future, this will be backed by ObjectBox.
    private var conversations: [Conversation] = []
    
    /// Current active conversation.
    ///
    /// TECHNICAL: The conversation currently being used.
    /// New messages are added to this conversation.
    private var currentConversation: Conversation?
    
    /// Maximum number of conversations to keep in memory.
    ///
    /// TECHNICAL: Prevents unbounded memory growth.
    /// Older conversations are evicted when limit reached.
    ///
    /// PRODUCT: 100 conversations is ~months of usage for most users.
    private let maxConversations: Int = 100
    
    /// Maximum messages per conversation.
    ///
    /// TECHNICAL: Prevents individual conversations from growing too large.
    /// Very long conversations should be split.
    ///
    /// PRODUCT: 1000 messages is ~hours of continuous conversation.
    private let maxMessagesPerConversation: Int = 1000
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize conversation memory.
    public init() {
        Log.app("[ConversationMemory] Initialized")
    }
    
    // ========================================================================
    // MARK: - Conversation Management
    // ========================================================================
    
    /// Start a new conversation.
    ///
    /// TECHNICAL: Creates a new conversation and sets it as current.
    /// Previous conversation (if any) is saved to history.
    ///
    /// PRODUCT: Users start a new conversation when changing topics.
    ///
    /// - Parameter title: Optional title for the conversation
    /// - Returns: The new conversation
    public func startNewConversation(title: String? = nil) -> Conversation {
        Log.app("[ConversationMemory] Starting new conversation")
        
        // Save current conversation if it exists
        if let current = currentConversation {
            saveConversation(current)
        }
        
        // Create new conversation
        let conversation = Conversation(title: title)
        currentConversation = conversation
        
        return conversation
    }
    
    /// Get the current active conversation.
    ///
    /// TECHNICAL: Returns current conversation or creates one if none exists.
    ///
    /// - Returns: Current conversation
    public func getCurrentConversation() -> Conversation {
        if let current = currentConversation {
            return current
        }
        
        // No current conversation, create one
        let conversation = Conversation()
        currentConversation = conversation
        return conversation
    }
    
    /// Add a message to the current conversation.
    ///
    /// TECHNICAL: Appends message to current conversation's message array.
    /// Updates conversation's updatedAt timestamp.
    ///
    /// PRODUCT: Called after each user input and AI response.
    ///
    /// - Parameters:
    ///   - role: Message role (user or assistant)
    ///   - content: Message content
    /// - Returns: The created message
    @discardableResult
    public func addMessage(role: MessageRole, content: String) -> Message {
        var conversation = getCurrentConversation()
        
        let message = Message(
            role: role,
            content: content,
            conversationId: conversation.id
        )
        
        conversation.messages.append(message)
        conversation.updatedAt = Date()
        
        // Trim if too many messages
        if conversation.messages.count > maxMessagesPerConversation {
            let excess = conversation.messages.count - maxMessagesPerConversation
            conversation.messages.removeFirst(excess)
            Log.app("[ConversationMemory] Trimmed \(excess) old messages")
        }
        
        currentConversation = conversation
        
        Log.app("[ConversationMemory] Added \(role.rawValue) message (\(content.count) chars)")
        return message
    }
    
    /// Get recent conversation history.
    ///
    /// TECHNICAL: Returns last N messages from current conversation.
    /// Used for building LLM context.
    ///
    /// PRODUCT: Provides conversation continuity - AI remembers recent context.
    ///
    /// - Parameter count: Number of recent messages to return (default: 10)
    /// - Returns: Array of recent messages
    public func getRecentMessages(count: Int = 10) -> [Message] {
        let conversation = getCurrentConversation()
        let messageCount = conversation.messages.count
        
        if messageCount <= count {
            return conversation.messages
        }
        
        return Array(conversation.messages.suffix(count))
    }
    
    /// Get all conversations.
    ///
    /// TECHNICAL: Returns all stored conversations.
    /// Used for UI display and search.
    ///
    /// - Returns: Array of conversations
    public func getAllConversations() -> [Conversation] {
        var all = conversations
        
        // Include current conversation if it has messages
        if let current = currentConversation, !current.messages.isEmpty {
            all.insert(current, at: 0)
        }
        
        return all
    }
    
    /// Search messages by text content.
    ///
    /// TECHNICAL: Simple text search across all messages.
    /// In future, this will use vector similarity search.
    ///
    /// PRODUCT: Allows users to find past discussions.
    ///
    /// - Parameter query: Search query
    /// - Returns: Matching messages
    public func searchMessages(query: String) -> [Message] {
        let lowercaseQuery = query.lowercased()
        var results: [Message] = []
        
        // Search current conversation
        if let current = currentConversation {
            let matches = current.messages.filter {
                $0.content.lowercased().contains(lowercaseQuery)
            }
            results.append(contentsOf: matches)
        }
        
        // Search saved conversations
        for conversation in conversations {
            let matches = conversation.messages.filter {
                $0.content.lowercased().contains(lowercaseQuery)
            }
            results.append(contentsOf: matches)
        }
        
        Log.app("[ConversationMemory] Search '\(query)' found \(results.count) messages")
        return results
    }
    
    /// Clear all conversations.
    ///
    /// TECHNICAL: Removes all stored conversations and current conversation.
    /// Used for testing or user-requested data deletion.
    ///
    /// PRODUCT: Allows users to clear their conversation history.
    public func clearAll() {
        Log.app("[ConversationMemory] Clearing all conversations")
        conversations.removeAll()
        currentConversation = nil
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Save a conversation to storage.
    ///
    /// TECHNICAL: Adds conversation to array, maintains size limit.
    ///
    /// - Parameter conversation: Conversation to save
    private func saveConversation(_ conversation: Conversation) {
        // Only save if it has messages
        guard !conversation.messages.isEmpty else { return }
        
        // Check if already exists (update)
        if let index = conversations.firstIndex(where: { $0.id == conversation.id }) {
            conversations[index] = conversation
        } else {
            // Add new conversation
            conversations.insert(conversation, at: 0)
        }
        
        // Trim if too many conversations
        if conversations.count > maxConversations {
            let removed = conversations.removeLast()
            Log.app("[ConversationMemory] Evicted old conversation: \(removed.id)")
        }
        
        Log.app("[ConversationMemory] Saved conversation \(conversation.id) (\(conversation.messages.count) messages)")
    }
}

// ============================================================================
// MARK: - Statistics
// ============================================================================
/// Extension providing statistics and debugging info.
extension ConversationMemory {
    
    /// Get memory statistics.
    ///
    /// TECHNICAL: Returns counts and sizes for debugging.
    ///
    /// - Returns: Dictionary with statistics
    public func getStatistics() -> [String: Int] {
        let totalMessages = conversations.reduce(0) { $0 + $1.messages.count }
        let currentMessages = currentConversation?.messages.count ?? 0
        
        return [
            "totalConversations": conversations.count,
            "currentConversationMessages": currentMessages,
            "totalMessages": totalMessages + currentMessages
        ]
    }
}
