// ============================================================================
// ConversationPersistence.swift - Conversation Data Persistence
// ============================================================================
//
// TECHNICAL: Manages persistent storage of conversation history using
// UserDefaults for simple key-value storage and file system for larger data.
//
// LEARNED FROM ACCOUNTABILITY:
// - Accountability uses CoreData for message persistence (CoreDataManager)
// - Stores messages with role (user/assistant/system) and text
// - Implements batch save/clear operations
// - Uses Firestore for cloud sync with size limits (1MB per document)
//
// WHY NOT COREDATA FOR BUBBLEVOICE:
// - CoreData is overkill for simple conversation history
// - UserDefaults + JSON is simpler and sufficient for macOS
// - Easier to debug and migrate
// - No need for complex queries or relationships
//
// PRODUCT CONTEXT: Users expect their conversation history to persist
// between app launches. We store recent conversations locally for:
// - Quick access to recent context
// - Offline availability
// - RAG memory retrieval
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 6.2, BUILD_CHECKLIST Phase 9.1
//
// HISTORY:
// - 2026-01-18: Initial implementation
// - Learned from Accountability's CoreDataManager pattern
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - Conversation Persistence Manager
// ============================================================================

/// Manages persistent storage of conversation history.
///
/// TECHNICAL: Uses UserDefaults for metadata and file system for messages.
/// Implements automatic cleanup of old conversations.
///
/// PRODUCT: Ensures users never lose their conversation history.
public actor ConversationPersistenceManager {
    
    // -------------------------------------------------------------------------
    // MARK: - Singleton
    // -------------------------------------------------------------------------
    
    public static let shared = ConversationPersistenceManager()
    
    // -------------------------------------------------------------------------
    // MARK: - Properties
    // -------------------------------------------------------------------------
    
    /// Maximum number of conversations to keep.
    ///
    /// TECHNICAL: Prevents unlimited storage growth.
    /// Oldest conversations are deleted when limit is reached.
    ///
    /// PRODUCT: 100 conversations is ~2-3 months of daily use.
    private let maxConversations = 100
    
    /// Maximum messages per conversation to store.
    ///
    /// TECHNICAL: Prevents individual conversations from growing too large.
    /// Learned from Accountability's Firestore 1MB limit issue.
    ///
    /// PRODUCT: 500 messages is ~2-3 hours of conversation.
    private let maxMessagesPerConversation = 500
    
    /// Storage directory for conversation files.
    private let storageDirectory: URL
    
    /// UserDefaults key for conversation metadata.
    private let metadataKey = "com.bubblevoice.conversations.metadata"
    
    // -------------------------------------------------------------------------
    // MARK: - Initialization
    // -------------------------------------------------------------------------
    
    private init() {
        // Create storage directory in Application Support
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first!
        
        storageDirectory = appSupport
            .appendingPathComponent("BubbleVoice")
            .appendingPathComponent("Conversations")
        
        // Create directory if needed
        try? FileManager.default.createDirectory(
            at: storageDirectory,
            withIntermediateDirectories: true
        )
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Save Operations
    // -------------------------------------------------------------------------
    
    /// Save a conversation to persistent storage.
    ///
    /// TECHNICAL: Saves messages to a JSON file, metadata to UserDefaults.
    /// Implements automatic cleanup if over max conversations.
    ///
    /// PRODUCT: Called after each conversation session ends.
    public func saveConversation(_ conversation: PersistedConversation) async throws {
        // Truncate messages if too many
        var truncatedConversation = conversation
        if truncatedConversation.messages.count > maxMessagesPerConversation {
            Log.app(
                "[ConversationPersistence] Truncating conversation from \(truncatedConversation.messages.count) to \(maxMessagesPerConversation) messages",
                level: .info
            )
            truncatedConversation.messages = Array(
                truncatedConversation.messages.suffix(maxMessagesPerConversation)
            )
        }
        
        // Save messages to file
        let fileURL = storageDirectory.appendingPathComponent("\(conversation.id.uuidString).json")
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(truncatedConversation)
        try data.write(to: fileURL)
        
        // Update metadata
        var metadata = loadMetadata()
        
        // Remove old entry if exists
        metadata.removeAll { $0.id == conversation.id }
        
        // Add new entry
        let metadataEntry = ConversationMetadata(
            id: conversation.id,
            title: conversation.title,
            startDate: conversation.startDate,
            endDate: conversation.endDate,
            messageCount: truncatedConversation.messages.count
        )
        metadata.append(metadataEntry)
        
        // Sort by date (newest first)
        metadata.sort { $0.startDate > $1.startDate }
        
        // Cleanup old conversations if needed
        if metadata.count > maxConversations {
            let toDelete = metadata.suffix(from: maxConversations)
            for old in toDelete {
                let oldFileURL = storageDirectory.appendingPathComponent("\(old.id.uuidString).json")
                try? FileManager.default.removeItem(at: oldFileURL)
            }
            metadata = Array(metadata.prefix(maxConversations))
        }
        
        // Save metadata
        saveMetadata(metadata)
        
        Log.app(
            "[ConversationPersistence] Saved conversation \(conversation.id) with \(truncatedConversation.messages.count) messages",
            level: .info
        )
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Load Operations
    // -------------------------------------------------------------------------
    
    /// Load all conversation metadata.
    ///
    /// TECHNICAL: Returns lightweight metadata for list display.
    /// Full conversation data loaded on demand.
    ///
    /// PRODUCT: Used for conversation history list.
    public func loadAllMetadata() async -> [ConversationMetadata] {
        return loadMetadata()
    }
    
    /// Load a specific conversation by ID.
    ///
    /// TECHNICAL: Loads full conversation data from file.
    ///
    /// PRODUCT: Used when user selects a conversation to view.
    public func loadConversation(id: UUID) async throws -> PersistedConversation? {
        let fileURL = storageDirectory.appendingPathComponent("\(id.uuidString).json")
        
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return nil
        }
        
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(PersistedConversation.self, from: data)
    }
    
    /// Load recent conversations for RAG context.
    ///
    /// TECHNICAL: Returns last N conversations, sorted by date.
    ///
    /// PRODUCT: Used to provide conversation memory to LLM.
    public func loadRecentConversations(limit: Int = 5) async throws -> [PersistedConversation] {
        let metadata = loadMetadata().prefix(limit)
        var conversations: [PersistedConversation] = []
        
        for meta in metadata {
            if let conversation = try await loadConversation(id: meta.id) {
                conversations.append(conversation)
            }
        }
        
        return conversations
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Delete Operations
    // -------------------------------------------------------------------------
    
    /// Delete a specific conversation.
    ///
    /// TECHNICAL: Removes file and metadata entry.
    ///
    /// PRODUCT: User can delete unwanted conversations.
    public func deleteConversation(id: UUID) async throws {
        let fileURL = storageDirectory.appendingPathComponent("\(id.uuidString).json")
        try? FileManager.default.removeItem(at: fileURL)
        
        var metadata = loadMetadata()
        metadata.removeAll { $0.id == id }
        saveMetadata(metadata)
        
        Log.app("[ConversationPersistence] Deleted conversation \(id)", level: .info)
    }
    
    /// Delete all conversations.
    ///
    /// TECHNICAL: Clears all files and metadata.
    ///
    /// PRODUCT: User can clear all history for privacy.
    public func deleteAllConversations() async throws {
        // Delete all files
        let files = try FileManager.default.contentsOfDirectory(
            at: storageDirectory,
            includingPropertiesForKeys: nil
        )
        for file in files {
            try? FileManager.default.removeItem(at: file)
        }
        
        // Clear metadata
        saveMetadata([])
        
        Log.app("[ConversationPersistence] Deleted all conversations", level: .info)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Private Helpers
    // -------------------------------------------------------------------------
    
    /// Load metadata from UserDefaults.
    private func loadMetadata() -> [ConversationMetadata] {
        guard let data = UserDefaults.standard.data(forKey: metadataKey) else {
            return []
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([ConversationMetadata].self, from: data)) ?? []
    }
    
    /// Save metadata to UserDefaults.
    private func saveMetadata(_ metadata: [ConversationMetadata]) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(metadata) {
            UserDefaults.standard.set(data, forKey: metadataKey)
        }
    }
}

// ============================================================================
// MARK: - Data Models
// ============================================================================

/// A persisted conversation with full message history.
///
/// TECHNICAL: Codable for JSON serialization.
/// Matches ConversationMessage from ConversationView.
public struct PersistedConversation: Codable, Identifiable, Sendable {
    public let id: UUID
    public let title: String
    public let startDate: Date
    public var endDate: Date?
    public var messages: [PersistedMessage]
    
    public init(
        id: UUID = UUID(),
        title: String,
        startDate: Date = Date(),
        endDate: Date? = nil,
        messages: [PersistedMessage] = []
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.messages = messages
    }
}

/// Lightweight metadata for conversation list.
///
/// TECHNICAL: Stored in UserDefaults for fast access.
/// Full conversation loaded on demand.
public struct ConversationMetadata: Codable, Identifiable, Sendable {
    public let id: UUID
    public let title: String
    public let startDate: Date
    public var endDate: Date?
    public let messageCount: Int
    
    public init(
        id: UUID,
        title: String,
        startDate: Date,
        endDate: Date? = nil,
        messageCount: Int
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.messageCount = messageCount
    }
}

/// A persisted message.
///
/// TECHNICAL: Matches MessageRole from ConversationView.
/// Codable for JSON serialization.
public struct PersistedMessage: Codable, Identifiable, Sendable {
    public let id: UUID
    public let role: MessageRole
    public let content: String
    public let timestamp: Date
    
    public init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
    }
    
    public enum MessageRole: String, Codable, Sendable {
        case user
        case assistant
        case system
    }
}
