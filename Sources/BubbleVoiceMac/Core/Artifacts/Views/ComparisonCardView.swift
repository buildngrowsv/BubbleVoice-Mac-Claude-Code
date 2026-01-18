// ============================================================================
// ComparisonCardView.swift - Pros/Cons Comparison Card Renderer
// ============================================================================
//
// TECHNICAL: SwiftUI view that renders ComparisonCardSchema as a beautiful,
// marketing-polished comparison card with pros and cons side-by-side.
//
// PRODUCT CONTEXT: Comparison cards help users make decisions by visualizing
// trade-offs. They should be:
// - Visually balanced (pros and cons equal weight)
// - Easy to scan (clear visual hierarchy)
// - Beautiful (liquid glass aesthetic, smooth animations)
// - Accessible (supports dynamic type, VoiceOver)
//
// WHY SWIFTUI: Native SwiftUI provides:
// - Declarative syntax (easy to read and maintain)
// - Automatic layout (adapts to content and window size)
// - Built-in animations (smooth, performant)
// - Accessibility (free VoiceOver support)
//
// BECAUSE: Building custom rendering would require hundreds of lines
// of layout code. SwiftUI does it in ~100 lines with better results.
//
// DESIGN: Liquid Glass UI aesthetic (macOS 15 Sequoia):
// - Translucent backgrounds
// - Subtle shadows and borders
// - Smooth corner radius
// - System colors (adapts to light/dark mode)
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.4, BUILD_CHECKLIST Phase 7.5
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 7.5
// - Liquid glass aesthetic, marketing-polished UX
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - ComparisonCardView
// ============================================================================
/// Renders a comparison card artifact with pros and cons.
///
/// TECHNICAL: Takes ComparisonCardSchema and renders it as a two-column
/// card with pros on left, cons on right.
///
/// PRODUCT: Beautiful, scannable comparison for decision-making.
///
/// DATE: 2026-01-18
public struct ComparisonCardView: View {
    
    /// Comparison card data.
    let schema: ComparisonCardSchema
    
    public init(schema: ComparisonCardSchema) {
        self.schema = schema
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title
            Text(schema.title)
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
            
            // Pros and Cons columns
            HStack(alignment: .top, spacing: 20) {
                // Pros column
                VStack(alignment: .leading, spacing: 12) {
                    Label("Pros", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.green)
                    
                    ForEach(schema.pros, id: \.self) { pro in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.green)
                            
                            Text(pro)
                                .font(.body)
                                .foregroundStyle(.primary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.green.opacity(0.1))
                }
                
                // Cons column
                VStack(alignment: .leading, spacing: 12) {
                    Label("Cons", systemImage: "xmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.red)
                    
                    ForEach(schema.cons, id: \.self) { con in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "minus.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.red)
                            
                            Text(con)
                                .font(.body)
                                .foregroundStyle(.primary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.red.opacity(0.1))
                }
            }
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(.background.secondary)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        }
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================
#Preview("Comparison Card") {
    ComparisonCardView(
        schema: ComparisonCardSchema(
            title: "Remote Work",
            pros: [
                "Flexibility in schedule",
                "No commute time",
                "Better work-life balance",
                "Comfortable environment"
            ],
            cons: [
                "Potential isolation",
                "Communication challenges",
                "Home distractions",
                "Harder to disconnect"
            ]
        )
    )
    .frame(width: 600, height: 400)
    .padding()
}
