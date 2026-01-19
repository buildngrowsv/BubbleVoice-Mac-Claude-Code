// ============================================================================
// HistoryPanelView.swift - Conversation History Panel
// ============================================================================
//
// TECHNICAL: SwiftUI view for displaying conversation history list.
// Integrates with ConversationPersistenceManager for data.
//
// PRODUCT CONTEXT: Users need to:
// - See their past conversations
// - Resume previous conversations
// - Search conversation history
// - Delete old conversations
//
// DESIGN PHILOSOPHY:
// - Clean list with conversation previews
// - Search bar at top
// - Swipe to delete
// - Click to load conversation
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 5.1, BUILD_CHECKLIST Phase 8.4
//
// HISTORY:
// - 2026-01-18: Initial implementation
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - History Panel View
// ============================================================================

/// Conversation history panel.
///
/// TECHNICAL: Loads conversation metadata from persistence manager.
/// Displays in a scrollable list with search.
///
/// PRODUCT: Quick access to past conversations.
public struct HistoryPanelView: View {
    
    // -------------------------------------------------------------------------
    // MARK: - State
    // -------------------------------------------------------------------------
    
    /// Conversation metadata list.
    @State private var conversations: [ConversationMetadata] = []
    
    /// Search query.
    @State private var searchQuery: String = ""
    
    /// Loading state.
    @State private var isLoading = true
    
    /// Selected conversation for detail view.
    @State private var selectedConversation: UUID? = nil
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    public var body: some View {
        VStack(spacing: 0) {
            // Search bar
            searchBar
            
            Divider()
            
            // Conversation list
            if isLoading {
                loadingView
            } else if filteredConversations.isEmpty {
                emptyView
            } else {
                conversationList
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .task {
            await loadConversations()
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Search Bar
    // -------------------------------------------------------------------------
    
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            
            TextField("Search conversations...", text: $searchQuery)
                .textFieldStyle(.plain)
            
            if !searchQuery.isEmpty {
                Button(action: { searchQuery = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Conversation List
    // -------------------------------------------------------------------------
    
    private var conversationList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(filteredConversations) { conversation in
                    ConversationRowView(
                        conversation: conversation,
                        isSelected: selectedConversation == conversation.id,
                        onSelect: {
                            selectedConversation = conversation.id
                            // TODO: Load conversation into main view
                        },
                        onDelete: {
                            Task {
                                await deleteConversation(conversation.id)
                            }
                        }
                    )
                    
                    Divider()
                }
            }
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Loading View
    // -------------------------------------------------------------------------
    
    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Loading conversations...")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Empty View
    // -------------------------------------------------------------------------
    
    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: searchQuery.isEmpty ? "bubble.left.and.bubble.right" : "magnifyingglass")
                .font(.largeTitle)
                .foregroundStyle(.tertiary)
            
            Text(searchQuery.isEmpty ? "No conversations yet" : "No matching conversations")
                .font(.headline)
                .foregroundStyle(.secondary)
            
            if searchQuery.isEmpty {
                Text("Start a conversation to see it here")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Computed Properties
    // -------------------------------------------------------------------------
    
    private var filteredConversations: [ConversationMetadata] {
        if searchQuery.isEmpty {
            return conversations
        }
        
        return conversations.filter { conversation in
            conversation.title.localizedCaseInsensitiveContains(searchQuery)
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Actions
    // -------------------------------------------------------------------------
    
    private func loadConversations() async {
        isLoading = true
        
        let metadata = await ConversationPersistenceManager.shared.loadAllMetadata()
        
        await MainActor.run {
            conversations = metadata
            isLoading = false
        }
    }
    
    private func deleteConversation(_ id: UUID) async {
        do {
            try await ConversationPersistenceManager.shared.deleteConversation(id: id)
            await loadConversations()
        } catch {
            print("Error deleting conversation: \(error)")
        }
    }
}

// ============================================================================
// MARK: - Conversation Row View
// ============================================================================

/// A single conversation row in the history list.
private struct ConversationRowView: View {
    let conversation: ConversationMetadata
    let isSelected: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                // Icon
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.title3)
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                    .frame(width: 32)
                
                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(conversation.title)
                        .font(.subheadline)
                        .fontWeight(isSelected ? .semibold : .regular)
                        .lineLimit(1)
                    
                    HStack(spacing: 8) {
                        Text(formattedDate)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        
                        Text("•")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        
                        Text("\(conversation.messageCount) messages")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
                
                // Delete button (on hover)
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
                .opacity(0) // Hidden by default, show on hover
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: conversation.startDate, relativeTo: Date())
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================

#Preview("History Panel") {
    HistoryPanelView()
        .frame(width: 300, height: 600)
}
