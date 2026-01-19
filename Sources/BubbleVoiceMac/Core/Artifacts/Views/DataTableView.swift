// ============================================================================
// DataTableView.swift - Data Table Artifact Renderer
// ============================================================================
//
// TECHNICAL: SwiftUI table view for displaying structured tabular data.
// Uses native Table component for macOS.
//
// PRODUCT CONTEXT: AI generates tables to show:
// - Comparisons (products, options, features)
// - Lists (tasks, contacts, items)
// - Structured data (metrics, results, summaries)
//
// DESIGN PHILOSOPHY:
// - Native macOS Table component
// - Clean, scannable layout
// - Sortable columns (future enhancement)
// - Copy-friendly (users can select/copy cells)
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 7.2, BUILD_CHECKLIST Phase 7.3
//
// HISTORY:
// - 2026-01-18: Initial implementation
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - Data Table View
// ============================================================================

/// Renders a data table artifact.
///
/// TECHNICAL: Uses SwiftUI Table for native rendering.
/// Supports multi-column layout with headers.
///
/// PRODUCT: Shows structured data in a clean, scannable format.
public struct DataTableView: View {
    
    // -------------------------------------------------------------------------
    // MARK: - Properties
    // -------------------------------------------------------------------------
    
    /// Table data schema.
    let schema: DataTableSchema
    
    /// Table rows as identifiable items.
    private var tableRows: [TableRow] {
        schema.rows.enumerated().map { index, cells in
            TableRow(id: index, cells: cells)
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title
            Text(schema.title)
                .font(.headline)
                .fontWeight(.semibold)
            
            // Table
            tableContent
        }
        .padding(20)
        .background(liquidGlassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Table Content
    // -------------------------------------------------------------------------
    
    private var tableContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Header row
                HStack(spacing: 0) {
                    ForEach(schema.headers, id: \.self) { header in
                        Text(header)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.secondary.opacity(0.1))
                    }
                }
                
                Divider()
                
                // Data rows
                ForEach(tableRows) { row in
                    HStack(spacing: 0) {
                        ForEach(Array(row.cells.enumerated()), id: \.offset) { _, cell in
                            Text(cell)
                                .font(.body)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                        }
                    }
                    
                    Divider()
                }
            }
        }
        .frame(minHeight: 200, maxHeight: 400)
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
// MARK: - Table Row Model
// ============================================================================

/// A single table row.
private struct TableRow: Identifiable {
    let id: Int
    let cells: [String]
}

// ============================================================================
// MARK: - Preview
// ============================================================================

#Preview("Product Comparison") {
    DataTableView(schema: DataTableSchema(
        title: "Product Comparison",
        headers: ["Product", "Price", "Rating", "Stock"],
        rows: [
            ["iPhone 15", "$999", "4.5/5", "In Stock"],
            ["Galaxy S24", "$899", "4.3/5", "In Stock"],
            ["Pixel 8", "$699", "4.4/5", "Limited"],
            ["OnePlus 12", "$799", "4.2/5", "In Stock"]
        ]
    ))
    .frame(width: 500)
    .padding()
}

#Preview("Task List") {
    DataTableView(schema: DataTableSchema(
        title: "Weekly Tasks",
        headers: ["Task", "Priority", "Status", "Due"],
        rows: [
            ["Write blog post", "High", "In Progress", "Today"],
            ["Update docs", "Medium", "Not Started", "Tomorrow"],
            ["Review PRs", "High", "Completed", "Yesterday"],
            ["Team meeting", "Low", "Scheduled", "Friday"]
        ]
    ))
    .frame(width: 500)
    .padding()
}
