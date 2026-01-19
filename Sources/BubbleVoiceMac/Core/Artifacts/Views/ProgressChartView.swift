// ============================================================================
// ProgressChartView.swift - Progress Chart Artifact Renderer
// ============================================================================
//
// TECHNICAL: SwiftUI view for rendering progress bars showing current vs target.
// Simple, clean visualization focused on goal tracking.
//
// PRODUCT CONTEXT: AI generates these to show:
// - Goal progress (e.g., "You're at 75% of your revenue target")
// - KPI tracking (e.g., "3 out of 5 tasks completed")
// - Metric comparisons (e.g., "Exceeded target by 20%")
//
// DESIGN PHILOSOPHY:
// - Simple progress bars, not complex charts
// - Clear visual feedback (color changes at 100%)
// - Minimal, focused on the data
// - Beautiful liquid glass aesthetic
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 7.2, BUILD_CHECKLIST Phase 7.3
//
// HISTORY:
// - 2026-01-18: Initial implementation
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - Progress Chart View
// ============================================================================

/// Renders a progress chart artifact.
///
/// TECHNICAL: Simple progress bars showing value vs target.
/// Animates on appear for smooth visual feedback.
///
/// PRODUCT: Shows goal progress in a clean, scannable format.
public struct ProgressChartView: View {
    
    // -------------------------------------------------------------------------
    // MARK: - Properties
    // -------------------------------------------------------------------------
    
    /// Chart data schema.
    let schema: ProgressChartSchema
    
    /// Whether to animate progress bars.
    @State private var animateProgress = false
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Title
            Text(schema.title)
                .font(.headline)
                .fontWeight(.semibold)
            
            // Progress bars
            VStack(spacing: 16) {
                ForEach(schema.data) { dataPoint in
                    ProgressBarRow(
                        dataPoint: dataPoint,
                        animate: animateProgress
                    )
                }
            }
        }
        .padding(20)
        .background(liquidGlassBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) {
                animateProgress = true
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
                    Color.accentColor.opacity(0.08),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

// ============================================================================
// MARK: - Progress Bar Row
// ============================================================================

/// A single progress bar row.
private struct ProgressBarRow: View {
    let dataPoint: ProgressChartSchema.DataPoint
    let animate: Bool
    
    private var progress: Double {
        guard let target = dataPoint.target, target > 0 else {
            return 1.0
        }
        return min(dataPoint.value / target, 1.0)
    }
    
    private var isOverTarget: Bool {
        guard let target = dataPoint.target else { return false }
        return dataPoint.value > target
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Label and values
            HStack {
                Text(dataPoint.label)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Spacer()
                
                if let target = dataPoint.target {
                    Text("\(Int(dataPoint.value)) / \(Int(target))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(Int(dataPoint.value))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background track
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.secondary.opacity(0.2))
                    
                    // Progress fill
                    RoundedRectangle(cornerRadius: 6)
                        .fill(progressColor)
                        .frame(width: animate ? geometry.size.width * progress : 0)
                }
            }
            .frame(height: 12)
            
            // Percentage (if has target)
            if dataPoint.target != nil {
                Text("\(Int(progress * 100))%")
                    .font(.caption2)
                    .foregroundStyle(isOverTarget ? .green : .secondary)
            }
        }
    }
    
    private var progressColor: Color {
        if isOverTarget {
            return .green
        } else if progress >= 0.8 {
            return .blue
        } else if progress >= 0.5 {
            return .orange
        } else {
            return .red
        }
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================

#Preview("Progress Chart - On Track") {
    ProgressChartView(schema: ProgressChartSchema(
        title: "Q1 Goals Progress",
        data: [
            ProgressChartSchema.DataPoint(label: "Revenue", value: 75, target: 100),
            ProgressChartSchema.DataPoint(label: "Users", value: 120, target: 100),
            ProgressChartSchema.DataPoint(label: "Features", value: 8, target: 10)
        ]
    ))
    .frame(width: 350)
    .padding()
}

#Preview("Progress Chart - No Targets") {
    ProgressChartView(schema: ProgressChartSchema(
        title: "Activity Metrics",
        data: [
            ProgressChartSchema.DataPoint(label: "Conversations", value: 42, target: nil),
            ProgressChartSchema.DataPoint(label: "Messages", value: 156, target: nil),
            ProgressChartSchema.DataPoint(label: "Minutes", value: 89, target: nil)
        ]
    ))
    .frame(width: 350)
    .padding()
}
