import SwiftUI

// MARK: - Artifact Panel View
//
// Right-side panel that displays artifacts in a vertically scrollable list.
// Takes 65% of screen width when visible, slides in from the right.
//
// Design Philosophy:
// - Artifacts need space for complex visualizations (charts, graphs, tables)
// - Users scroll vertically through stacked artifact cards
// - Each card has max height with internal scrolling for long content
// - Users can drag cards to reorder by importance
//
// Layout:
// - Header with title and close button
// - Scrollable list of artifact cards
// - Each card: max 600px height, glass morphism styling
// - 20px gap between cards
//
// Based on approved prototype: prototypes/voice-first-v3.html
// User feedback: "Majority of the right side should be the artifact...
//                 User can scroll through artifacts vertically to scroll between them
//                 and within the artifact to see it while clipped"
// Date: 2026-01-18

public struct ArtifactPanelView: View {
    // MARK: - Properties
    
    // Whether the panel is visible
    @Binding var isVisible: Bool
    
    // Array of artifacts to display
    @Binding var artifacts: [Artifact]
    
    // Callback when close button is tapped
    let onClose: () -> Void
    
    // MARK: - State
    
    // For drag-to-reorder functionality
    @State private var draggingArtifact: Artifact?
    
    // MARK: - Body
    
    public var body: some View {
        VStack(spacing: 0) {
            // MARK: Header
            header
            
            // MARK: Artifact List
            // Vertical scroll through all artifacts
            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(spacing: Spacing.artifactGap) {
                    ForEach(artifacts) { artifact in
                        ArtifactCardView(artifact: artifact)
                            .onDrag {
                                draggingArtifact = artifact
                                return NSItemProvider(object: artifact.id as NSString)
                            }
                            .onDrop(
                                of: [.text],
                                delegate: ArtifactDropDelegate(
                                    artifact: artifact,
                                    artifacts: $artifacts,
                                    draggingArtifact: $draggingArtifact
                                )
                            )
                    }
                }
                .padding(Spacing.lg)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            // Glass morphism background
            Color(hex: "0a0a0f").opacity(0.95)
        )
        .overlay(
            // Left border
            Rectangle()
                .fill(ColorTokens.glassBorder)
                .frame(width: 1),
            alignment: .leading
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.artifactViewer)
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            // Title with artifact count
            Text("Artifacts (\(artifacts.count))")
                .font(.system(size: Typography.callout, weight: Typography.semibold))
                .foregroundColor(ColorTokens.textTertiary)
                .textCase(.uppercase)
                .tracking(Typography.letterSpacingWide)
            
            Spacer()
            
            // Close button
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(ColorTokens.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(ColorTokens.glassWhiteMedium)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(ColorTokens.glassBorder, lineWidth: 1)
                    )
            }
            .buttonStyle(PlainButtonStyle())
            .help("Close artifact panel")
        }
        .padding(.horizontal, Spacing.panelPadding)
        .padding(.vertical, Spacing.lg)
        .background(
            Rectangle()
                .fill(Color.clear)
                .background(.ultraThinMaterial)
        )
        .overlay(
            // Bottom border
            Rectangle()
                .fill(ColorTokens.glassBorderSubtle)
                .frame(height: 1),
            alignment: .bottom
        )
    }
}

// MARK: - Artifact Card View
//
// Individual artifact card with glass morphism styling.
// Max height 600px with internal scrolling for long content.
// Displays the full rendered artifact (not a preview).
//
// Design: Liquid Glass aesthetic with subtle borders and shadows
// Date: 2026-01-18

public struct ArtifactCardView: View {
    // MARK: - Properties
    
    let artifact: Artifact
    
    // MARK: - State
    
    @State private var isHovered: Bool = false
    
    // MARK: - Body
    
    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // MARK: Card Header
            HStack {
                // Artifact type icon
                artifactTypeIcon
                    .font(.system(size: 16))
                    .foregroundColor(ColorTokens.accentPurple)
                
                // Artifact title
                Text(artifact.title)
                    .font(.system(size: Typography.headline, weight: Typography.semibold))
                    .foregroundColor(ColorTokens.textPrimary)
                
                Spacer()
                
                // Timestamp
                Text(artifact.createdAt, style: .relative)
                    .font(.system(size: Typography.caption, weight: Typography.regular))
                    .foregroundColor(ColorTokens.textSubtle)
            }
            
            Divider()
                .background(ColorTokens.glassBorderSubtle)
            
            // MARK: Artifact Content
            // Scrollable if content exceeds max height
            ScrollView(.vertical, showsIndicators: true) {
                artifactContentView
                    .padding(.vertical, Spacing.xs)
            }
            .frame(maxHeight: Layout.artifactCardMaxHeight)
        }
        .padding(Spacing.cardPadding)
        .background(ColorTokens.glassWhiteLight)
        .overlay(
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .stroke(
                    isHovered ? ColorTokens.glassBorder : ColorTokens.glassBorderSubtle,
                    lineWidth: 1
                )
        )
        .cornerRadius(CornerRadius.large)
        .shadow(
            color: Shadows.subtle.color,
            radius: Shadows.subtle.radius,
            x: Shadows.subtle.x,
            y: Shadows.subtle.y
        )
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .animation(AnimationSystem.smooth(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
    
    // MARK: - Artifact Type Icon
    
    @ViewBuilder
    private var artifactTypeIcon: some View {
        switch artifact.type {
        case .progressChart:
            Image(systemName: "chart.line.uptrend.xyaxis")
        case .dataTable:
            Image(systemName: "tablecells")
        case .comparisonCard:
            Image(systemName: "list.bullet.rectangle")
        case .checklist:
            Image(systemName: "checklist")
        case .timeline:
            Image(systemName: "timeline.selection")
        case .image:
            Image(systemName: "photo")
        }
    }
    
    // MARK: - Artifact Content View
    //
    // Renders the appropriate view for each artifact type
    // Uses existing artifact renderer views from Phase 7
    @ViewBuilder
    private var artifactContentView: some View {
        switch artifact.type {
        case .progressChart:
            if let schema = try? JSONDecoder().decode(ProgressChartSchema.self, from: artifact.data) {
                ProgressChartView(schema: schema)
            } else {
                errorView
            }
        case .dataTable:
            if let schema = try? JSONDecoder().decode(DataTableSchema.self, from: artifact.data) {
                DataTableView(schema: schema)
            } else {
                errorView
            }
        case .comparisonCard:
            if let schema = try? JSONDecoder().decode(ComparisonCardSchema.self, from: artifact.data) {
                ComparisonCardView(schema: schema)
            } else {
                errorView
            }
        case .checklist:
            if let schema = try? JSONDecoder().decode(ChecklistSchema.self, from: artifact.data) {
                ChecklistView(schema: schema)
            } else {
                errorView
            }
        case .timeline:
            if let schema = try? JSONDecoder().decode(TimelineSchema.self, from: artifact.data) {
                TimelineArtifactView(schema: schema)
            } else {
                errorView
            }
        case .image:
            // TODO: Implement image artifact rendering
            Text("Image artifact rendering not yet implemented")
                .foregroundColor(ColorTokens.textTertiary)
        }
    }
    
    // MARK: - Error View
    
    private var errorView: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 32))
                .foregroundColor(ColorTokens.warning)
            
            Text("Unable to render artifact")
                .font(.system(size: Typography.body, weight: Typography.medium))
                .foregroundColor(ColorTokens.textSecondary)
            
            Text("The artifact data may be corrupted or in an unexpected format")
                .font(.system(size: Typography.footnote))
                .foregroundColor(ColorTokens.textTertiary)
                .multilineTextAlignment(.center)
        }
        .padding(Spacing.xl)
    }
}

// MARK: - Artifact Drop Delegate
//
// Handles drag-and-drop reordering of artifacts
// Implements the DropDelegate protocol for SwiftUI drag-and-drop
//
// Date: 2026-01-18

struct ArtifactDropDelegate: DropDelegate {
    let artifact: Artifact
    @Binding var artifacts: [Artifact]
    @Binding var draggingArtifact: Artifact?
    
    func performDrop(info: DropInfo) -> Bool {
        draggingArtifact = nil
        return true
    }
    
    func dropEntered(info: DropInfo) {
        guard let draggingArtifact = draggingArtifact else { return }
        guard draggingArtifact.id != artifact.id else { return }
        
        // Find indices
        guard let fromIndex = artifacts.firstIndex(where: { $0.id == draggingArtifact.id }),
              let toIndex = artifacts.firstIndex(where: { $0.id == artifact.id }) else {
            return
        }
        
        // Reorder with animation
        withAnimation(AnimationSystem.smooth(duration: 0.3)) {
            artifacts.move(fromOffsets: IndexSet(integer: fromIndex), toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex)
        }
    }
}

// MARK: - Preview Provider
//
// SwiftUI previews for artifact panel
#if DEBUG
struct ArtifactPanelView_Previews: PreviewProvider {
    static var previews: some View {
        ArtifactPanelView(
            isVisible: .constant(true),
            artifacts: .constant([
                // Sample artifacts for preview
                Artifact(
                    id: "1",
                    type: .timeline,
                    title: "Project Timeline",
                    data: Data(),
                    createdAt: Date()
                ),
                Artifact(
                    id: "2",
                    type: .checklist,
                    title: "Task List",
                    data: Data(),
                    createdAt: Date().addingTimeInterval(-3600)
                ),
                Artifact(
                    id: "3",
                    type: .progressChart,
                    title: "Budget Overview",
                    data: Data(),
                    createdAt: Date().addingTimeInterval(-7200)
                )
            ]),
            onClose: { print("Close tapped") }
        )
        .frame(width: 800, height: 1000)
        .background(ColorTokens.backgroundDark)
    }
}
#endif
