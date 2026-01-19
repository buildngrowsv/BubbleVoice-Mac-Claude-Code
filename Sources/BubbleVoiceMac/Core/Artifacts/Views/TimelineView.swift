// ============================================================================
// TimelineView.swift - Timeline Artifact Renderer
// ============================================================================
//
// TECHNICAL: SwiftUI view for displaying chronological timelines.
// Shows milestones in vertical layout with date markers.
//
// PRODUCT CONTEXT: AI generates timelines for:
// - Project roadmaps
// - Historical events
// - Process flows
// - Schedules and plans
//
// DESIGN PHILOSOPHY:
// - Vertical timeline (easier to scan)
// - Clear date markers
// - Visual connection between milestones
// - Completion status indicators
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 7.2, BUILD_CHECKLIST Phase 7.3
//
// HISTORY:
// - 2026-01-18: Initial implementation
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - Timeline Artifact View
// ============================================================================

/// Renders a timeline artifact.
///
/// TECHNICAL: Vertical timeline with connecting lines.
/// Shows dates, titles, descriptions, and completion status.
///
/// PRODUCT: Shows chronological progression of events/milestones.
///
/// NOTE: Named TimelineArtifactView to avoid conflict with SwiftUI.TimelineView
public struct TimelineArtifactView: View {
    
    // -------------------------------------------------------------------------
    // MARK: - Properties
    // -------------------------------------------------------------------------
    
    /// Timeline data schema.
    let schema: TimelineSchema
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title
            Text(schema.title)
                .font(.headline)
                .fontWeight(.semibold)
            
            // Timeline
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(schema.milestones.enumerated()), id: \.element.id) { index, milestone in
                    TimelineMilestoneRow(
                        milestone: milestone,
                        isLast: index == schema.milestones.count - 1
                    )
                }
            }
        }
        .padding(20)
        .background(liquidGlassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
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
// MARK: - Timeline Milestone Row
// ============================================================================

/// A single timeline milestone row.
private struct TimelineMilestoneRow: View {
    let milestone: TimelineSchema.Milestone
    let isLast: Bool
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Left side: date and indicator
            VStack(spacing: 8) {
                // Date
                Text(formattedDate)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
                    .frame(width: 80, alignment: .trailing)
                
                // Indicator
                Circle()
                    .fill(indicatorColor)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color(nsColor: .controlBackgroundColor), lineWidth: 2)
                    )
                
                // Connecting line (if not last)
                if !isLast {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.3))
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(width: 80)
            
            // Right side: content
            VStack(alignment: .leading, spacing: 6) {
                Text(milestone.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                if let description = milestone.description {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                if let completed = milestone.completed {
                    HStack(spacing: 4) {
                        Image(systemName: completed ? "checkmark.circle.fill" : "circle")
                            .font(.caption)
                            .foregroundColor(completed ? .green : .secondary)
                        
                        Text(completed ? "Completed" : "Pending")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.bottom, isLast ? 0 : 24)
            
            Spacer()
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Computed Properties
    // -------------------------------------------------------------------------
    
    private var formattedDate: String {
        // Parse ISO date string (YYYY-MM-DD)
        let components = milestone.date.split(separator: "-")
        guard components.count == 3,
              let month = Int(components[1]),
              let day = Int(components[2]) else {
            return milestone.date
        }
        
        let monthNames = ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun",
                         "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        
        return "\(monthNames[month]) \(day)"
    }
    
    private var indicatorColor: Color {
        if let completed = milestone.completed {
            return completed ? .green : .orange
        }
        return .blue
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================

#Preview("Product Roadmap") {
    TimelineArtifactView(schema: TimelineSchema(
        title: "Product Roadmap 2026",
        milestones: [
            TimelineSchema.Milestone(
                date: "2026-01-15",
                title: "Alpha Release",
                description: "Internal testing with team",
                completed: true
            ),
            TimelineSchema.Milestone(
                date: "2026-02-01",
                title: "Beta Launch",
                description: "Public beta with early adopters",
                completed: true
            ),
            TimelineSchema.Milestone(
                date: "2026-03-15",
                title: "Version 1.0",
                description: "Full public release",
                completed: false
            ),
            TimelineSchema.Milestone(
                date: "2026-05-01",
                title: "Version 1.5",
                description: "Major feature update",
                completed: false
            )
        ]
    ))
    .frame(width: 450)
    .padding()
}

#Preview("Project Timeline") {
    TimelineArtifactView(schema: TimelineSchema(
        title: "Q1 Project Timeline",
        milestones: [
            TimelineSchema.Milestone(
                date: "2026-01-10",
                title: "Project Kickoff",
                completed: true
            ),
            TimelineSchema.Milestone(
                date: "2026-01-25",
                title: "Design Review",
                completed: true
            ),
            TimelineSchema.Milestone(
                date: "2026-02-15",
                title: "Development Complete",
                completed: false
            ),
            TimelineSchema.Milestone(
                date: "2026-03-01",
                title: "Launch",
                completed: false
            )
        ]
    ))
    .frame(width: 400)
    .padding()
}
