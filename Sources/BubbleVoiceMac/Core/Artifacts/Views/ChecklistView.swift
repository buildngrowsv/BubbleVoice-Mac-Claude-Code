// ============================================================================
// ChecklistView.swift - Checklist Artifact Renderer
// ============================================================================
//
// TECHNICAL: SwiftUI view for interactive checklists.
// Users can check/uncheck items (future: persist state).
//
// PRODUCT CONTEXT: AI generates checklists for:
// - Action items from conversation
// - Step-by-step guides
// - Todo lists
// - Process checklists
//
// DESIGN PHILOSOPHY:
// - Interactive (checkboxes work)
// - Clean, focused layout
// - Visual feedback on completion
// - Progress indicator
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 7.2, BUILD_CHECKLIST Phase 7.3
//
// HISTORY:
// - 2026-01-18: Initial implementation
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - Checklist View
// ============================================================================

/// Renders a checklist artifact.
///
/// TECHNICAL: Interactive checklist with toggle functionality.
/// State is local (not persisted yet).
///
/// PRODUCT: Shows actionable items users can track.
public struct ChecklistView: View {
    
    // -------------------------------------------------------------------------
    // MARK: - Properties
    // -------------------------------------------------------------------------
    
    /// Checklist data schema.
    let schema: ChecklistSchema
    
    /// Local state for checked items.
    @State private var checkedItems: Set<String>
    
    // -------------------------------------------------------------------------
    // MARK: - Initialization
    // -------------------------------------------------------------------------
    
    public init(schema: ChecklistSchema) {
        self.schema = schema
        
        // Initialize with completed items
        let completed = Set(schema.items.filter { $0.completed }.map { $0.text })
        _checkedItems = State(initialValue: completed)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with progress
            header
            
            // Checklist items
            VStack(alignment: .leading, spacing: 12) {
                ForEach(schema.items) { item in
                    ChecklistItemRow(
                        item: item,
                        isChecked: checkedItems.contains(item.text),
                        onToggle: {
                            toggleItem(item.text)
                        }
                    )
                }
            }
        }
        .padding(20)
        .background(liquidGlassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Header
    // -------------------------------------------------------------------------
    
    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(schema.title)
                .font(.headline)
                .fontWeight(.semibold)
            
            // Progress indicator
            HStack(spacing: 8) {
                ProgressView(value: progress)
                    .frame(maxWidth: .infinity)
                
                Text("\(completedCount)/\(schema.items.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Computed Properties
    // -------------------------------------------------------------------------
    
    private var completedCount: Int {
        checkedItems.count
    }
    
    private var progress: Double {
        guard !schema.items.isEmpty else { return 0 }
        return Double(completedCount) / Double(schema.items.count)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Actions
    // -------------------------------------------------------------------------
    
    private func toggleItem(_ text: String) {
        withAnimation(.spring(response: 0.3)) {
            if checkedItems.contains(text) {
                checkedItems.remove(text)
            } else {
                checkedItems.insert(text)
            }
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Background
    // -------------------------------------------------------------------------
    
    private var liquidGlassBackground: some View {
        ZStack {
            Color(nsColor: .controlBackgroundColor)
            
            LinearGradient(
                colors: [
                    Color.accentColor.opacity(0.05),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

// ============================================================================
// MARK: - Checklist Item Row
// ============================================================================

/// A single checklist item row.
private struct ChecklistItemRow: View {
    let item: ChecklistSchema.Item
    let isChecked: Bool
    let onToggle: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                // Checkbox
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isChecked ? .green : .secondary)
                
                // Text
                Text(item.text)
                    .font(.body)
                    .foregroundColor(isChecked ? .secondary : .primary)
                    .strikethrough(isChecked)
                
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================

#Preview("Launch Checklist") {
    ChecklistView(schema: ChecklistSchema(
        title: "Product Launch Checklist",
        items: [
            ChecklistSchema.Item(text: "Write blog post", completed: true),
            ChecklistSchema.Item(text: "Update website", completed: true),
            ChecklistSchema.Item(text: "Prepare demo video", completed: false),
            ChecklistSchema.Item(text: "Send press release", completed: false),
            ChecklistSchema.Item(text: "Schedule social posts", completed: false),
            ChecklistSchema.Item(text: "Monitor analytics", completed: false)
        ]
    ))
    .frame(width: 400)
    .padding()
}

#Preview("Simple Todo") {
    ChecklistView(schema: ChecklistSchema(
        title: "Today's Tasks",
        items: [
            ChecklistSchema.Item(text: "Morning standup", completed: true),
            ChecklistSchema.Item(text: "Code review", completed: false),
            ChecklistSchema.Item(text: "Lunch meeting", completed: false)
        ]
    ))
    .frame(width: 350)
    .padding()
}
