// ============================================================================
// ArtifactManager.swift - Artifact Storage and Management
// ============================================================================
//
// TECHNICAL: Manages CRUD operations for artifacts, version history, and
// persistence. Provides a centralized interface for creating, updating,
// and retrieving artifacts.
//
// PRODUCT CONTEXT: Users generate artifacts during conversations and may want to:
// - View past artifacts
// - Update artifacts (e.g., check off checklist items)
// - Revert to previous versions
// - Delete artifacts they no longer need
//
// WHY A MANAGER: Without centralized management:
// - Artifacts scattered across codebase
// - No version history (can't undo changes)
// - No persistence (lost on app restart)
// - Hard to query (find all artifacts for conversation)
//
// BECAUSE: The manager pattern provides:
// - Single source of truth for all artifacts
// - Consistent CRUD interface
// - Automatic version tracking
// - Easy persistence and loading
//
// ARCHITECTURE:
// ```
// AgentCoordinator (creates artifacts)
//   ↓
// ArtifactManager (this file)
//   ↓
// In-Memory Storage + Disk Persistence
//   ↓
// ArtifactViews (reads artifacts)
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.4, BUILD_CHECKLIST Phase 7.4
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 7.4
// - In-memory storage, disk persistence deferred
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - ArtifactManager
// ============================================================================
/// Manages artifact storage, versioning, and persistence.
///
/// TECHNICAL: Provides CRUD operations for artifacts with automatic
/// version tracking. Stores artifacts in memory with optional disk persistence.
///
/// PRODUCT: Central hub for all artifact operations.
///
/// THREADING: Actor ensures thread-safe access.
///
/// DATE: 2026-01-18
public actor ArtifactManager {
    
    // ========================================================================
    // MARK: - State
    // ========================================================================
    
    /// All artifacts stored in memory, keyed by ID.
    ///
    /// TECHNICAL: Dictionary for O(1) lookup by ID.
    private var artifacts: [String: Artifact] = [:]
    
    /// Artifact version history, keyed by artifact ID.
    ///
    /// TECHNICAL: Each artifact keeps last N versions for undo/redo.
    /// Array is ordered from oldest to newest.
    private var versionHistory: [String: [Artifact]] = [:]
    
    /// Maximum versions to keep per artifact.
    ///
    /// TECHNICAL: Prevents unbounded memory growth.
    /// 10 versions = reasonable undo depth for most use cases.
    private let maxVersions: Int = 10
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize artifact manager.
    public init() {
        Log.app("[ArtifactManager] Initialized")
    }
    
    // ========================================================================
    // MARK: - CRUD Operations
    // ========================================================================
    
    /// Create a new artifact.
    ///
    /// TECHNICAL: Adds artifact to storage and initializes version history.
    ///
    /// PRODUCT: Called when AI generates a new artifact.
    ///
    /// - Parameter artifact: Artifact to create
    /// - Returns: The created artifact (same as input)
    @discardableResult
    public func create(_ artifact: Artifact) -> Artifact {
        artifacts[artifact.id] = artifact
        versionHistory[artifact.id] = [artifact]
        
        Log.app("[ArtifactManager] Created artifact: \(artifact.id) (\(artifact.type.rawValue))")
        return artifact
    }
    
    /// Get an artifact by ID.
    ///
    /// TECHNICAL: O(1) dictionary lookup.
    ///
    /// - Parameter id: Artifact ID
    /// - Returns: Artifact, or nil if not found
    public func get(_ id: String) -> Artifact? {
        return artifacts[id]
    }
    
    /// Get all artifacts.
    ///
    /// TECHNICAL: Returns all artifacts as an array.
    ///
    /// - Returns: Array of all artifacts
    public func getAll() -> [Artifact] {
        return Array(artifacts.values)
    }
    
    /// Get artifacts for a specific conversation.
    ///
    /// TECHNICAL: Filters artifacts by conversation ID.
    /// Note: Current Artifact model doesn't have conversationId field,
    /// so this returns empty array. Will be implemented when Artifact
    /// model is extended.
    ///
    /// - Parameter conversationId: Conversation ID
    /// - Returns: Array of artifacts for this conversation
    public func getForConversation(_ conversationId: String) -> [Artifact] {
        // TODO: Add conversationId field to Artifact model
        return []
    }
    
    /// Update an artifact.
    ///
    /// TECHNICAL: Replaces artifact in storage and adds old version
    /// to version history.
    ///
    /// PRODUCT: Called when user modifies an artifact (e.g., checks off item).
    ///
    /// - Parameter artifact: Updated artifact
    /// - Returns: The updated artifact
    @discardableResult
    public func update(_ artifact: Artifact) -> Artifact {
        // Save old version to history
        if let oldArtifact = artifacts[artifact.id] {
            var history = versionHistory[artifact.id] ?? []
            history.append(oldArtifact)
            
            // Trim history if too long
            if history.count > maxVersions {
                history.removeFirst(history.count - maxVersions)
            }
            
            versionHistory[artifact.id] = history
        }
        
        // Update current version
        artifacts[artifact.id] = artifact
        
        Log.app("[ArtifactManager] Updated artifact: \(artifact.id)")
        return artifact
    }
    
    /// Delete an artifact.
    ///
    /// TECHNICAL: Removes artifact and its version history from storage.
    ///
    /// PRODUCT: Called when user deletes an artifact.
    ///
    /// - Parameter id: Artifact ID
    public func delete(_ id: String) {
        artifacts.removeValue(forKey: id)
        versionHistory.removeValue(forKey: id)
        
        Log.app("[ArtifactManager] Deleted artifact: \(id)")
    }
    
    /// Delete all artifacts.
    ///
    /// TECHNICAL: Clears all storage.
    ///
    /// PRODUCT: Used for testing or user-requested data deletion.
    public func deleteAll() {
        artifacts.removeAll()
        versionHistory.removeAll()
        
        Log.app("[ArtifactManager] Deleted all artifacts")
    }
    
    // ========================================================================
    // MARK: - Version History
    // ========================================================================
    
    /// Get version history for an artifact.
    ///
    /// TECHNICAL: Returns array of past versions, oldest to newest.
    ///
    /// - Parameter id: Artifact ID
    /// - Returns: Array of past versions (empty if no history)
    public func getVersionHistory(_ id: String) -> [Artifact] {
        return versionHistory[id] ?? []
    }
    
    /// Revert artifact to previous version.
    ///
    /// TECHNICAL: Replaces current artifact with most recent version
    /// from history. Removes that version from history.
    ///
    /// PRODUCT: Undo functionality for artifact changes.
    ///
    /// - Parameter id: Artifact ID
    /// - Returns: Reverted artifact, or nil if no history
    @discardableResult
    public func revert(_ id: String) -> Artifact? {
        guard var history = versionHistory[id], !history.isEmpty else {
            Log.app("[ArtifactManager] No version history for artifact: \(id)", level: .error)
            return nil
        }
        
        // Get previous version
        let previousVersion = history.removeLast()
        versionHistory[id] = history
        
        // Update current version
        artifacts[id] = previousVersion
        
        Log.app("[ArtifactManager] Reverted artifact: \(id)")
        return previousVersion
    }
    
    // ========================================================================
    // MARK: - Statistics
    // ========================================================================
    
    /// Get manager statistics.
    ///
    /// TECHNICAL: Returns counts for debugging.
    ///
    /// - Returns: Statistics string
    public func getStatistics() -> String {
        let totalVersions = versionHistory.values.reduce(0) { $0 + $1.count }
        
        return """
        ArtifactManager Statistics:
        - Total Artifacts: \(artifacts.count)
        - Total Versions: \(totalVersions)
        - Max Versions Per Artifact: \(maxVersions)
        """
    }
}

// ============================================================================
// MARK: - Persistence (Future)
// ============================================================================
/// Extension for disk persistence (to be implemented).
extension ArtifactManager {
    
    /// Save all artifacts to disk.
    ///
    /// TECHNICAL: Serializes artifacts to JSON and writes to file.
    /// TODO: Implement actual file I/O.
    ///
    /// - Throws: Error if save fails
    public func saveToDisk() async throws {
        // TODO: Implement disk persistence
        Log.app("[ArtifactManager] Disk persistence not yet implemented")
    }
    
    /// Load artifacts from disk.
    ///
    /// TECHNICAL: Reads JSON from file and deserializes artifacts.
    /// TODO: Implement actual file I/O.
    ///
    /// - Throws: Error if load fails
    public func loadFromDisk() async throws {
        // TODO: Implement disk persistence
        Log.app("[ArtifactManager] Disk persistence not yet implemented")
    }
}
