import SwiftUI

// MARK: - Bubble View
//
// Individual proactive suggestion bubble that floats around the voice orb.
// Bubbles appear organically, float for 8 seconds, then disappear.
//
// Design Philosophy:
// - Bubbles should feel gentle and non-intrusive
// - They suggest rather than demand attention
// - Animations should be smooth and organic (expand/contract)
// - Users can tap to interact or ignore them
//
// Lifecycle:
// 1. Appear: Scale from 0 → 1.2 → 1.0 with upward float
// 2. Idle: Gentle hover animation
// 3. Disappear: Scale from 1.0 → 0 with fade
//
// Based on approved prototype: prototypes/voice-first-v3.html
// User feedback: "I want the bubbles to bubble up or appear and disappear.
//                 Maybe expand and pop or expand and contract"
// Date: 2026-01-18

public struct BubbleView: View {
    // MARK: - Properties
    
    // The text content of the bubble
    let text: String
    
    // Unique identifier for this bubble
    let id: String
    
    // Action when bubble is tapped
    let onTap: () -> Void
    
    // Action when bubble lifecycle completes (for removal)
    let onDisappear: () -> Void
    
    // MARK: - Animation State
    
    // Scale factor for appear/disappear animations
    @State private var scale: CGFloat = 0
    
    // Opacity for fade in/out
    @State private var opacity: Double = 0
    
    // Vertical offset for floating animation
    @State private var yOffset: CGFloat = 20
    
    // Hover state for interactive feedback
    @State private var isHovered: Bool = false
    
    // Whether the bubble is in the process of disappearing
    @State private var isDisappearing: Bool = false
    
    // MARK: - Body
    
    public var body: some View {
        Text(text)
            .font(.system(size: Typography.callout, weight: Typography.medium))
            .foregroundColor(ColorTokens.textPrimary)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .frame(minWidth: Layout.bubbleMinWidth, maxWidth: Layout.bubbleMaxWidth)
            .frame(height: Layout.bubbleHeight)
            .background(
                // Glass morphism background
                RoundedRectangle(cornerRadius: CornerRadius.pill)
                    .fill(ColorTokens.glassWhite)
            )
            .overlay(
                // Border with subtle gradient
                RoundedRectangle(cornerRadius: CornerRadius.pill)
                    .stroke(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                ColorTokens.glassBorder,
                                ColorTokens.accentPurple.opacity(0.3)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: Shadows.subtle.color,
                radius: Shadows.subtle.radius,
                x: Shadows.subtle.x,
                y: Shadows.subtle.y
            )
            .scaleEffect(scale)
            .opacity(opacity)
            .offset(y: yOffset)
            // Hover effect: slight scale up and glow
            .scaleEffect(isHovered ? 1.05 : 1.0)
            .shadow(
                color: isHovered ? ColorTokens.accentPurple.opacity(0.4) : Color.clear,
                radius: isHovered ? 20 : 0
            )
            .onHover { hovering in
                withAnimation(AnimationSystem.smooth(duration: 0.2)) {
                    isHovered = hovering
                }
            }
            .onTapGesture {
                // Trigger action and start disappear animation
                onTap()
                disappear()
            }
            .onAppear {
                appear()
                // Schedule automatic disappearance after lifetime
                DispatchQueue.main.asyncAfter(deadline: .now() + AnimationSystem.bubbleLifetime) {
                    if !isDisappearing {
                        disappear()
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Suggestion: \(text)")
            .accessibilityHint("Tap to use this suggestion")
            .accessibilityAddTraits(.isButton)
    }
    
    // MARK: - Appear Animation
    //
    // Bubble scales in with overshoot (0 → 1.2 → 1.0)
    // Simultaneously fades in and floats upward
    // Creates organic, playful entrance
    private func appear() {
        // Initial state
        scale = 0
        opacity = 0
        yOffset = 20
        
        // Animate to visible state
        // Use overshoot spring for playful bounce
        withAnimation(AnimationSystem.overshoot.delay(0.1)) {
            scale = 1.0
        }
        
        // Fade in smoothly
        withAnimation(AnimationSystem.smooth(duration: AnimationSystem.bubbleAppear)) {
            opacity = 1.0
        }
        
        // Float upward
        withAnimation(AnimationSystem.smooth(duration: AnimationSystem.bubbleAppear)) {
            yOffset = 0
        }
    }
    
    // MARK: - Disappear Animation
    //
    // Bubble contracts and fades out (1.0 → 0)
    // Slightly faster than appear for snappy exit
    // Calls onDisappear when complete
    private func disappear() {
        guard !isDisappearing else { return }
        isDisappearing = true
        
        // Contract and fade out
        withAnimation(AnimationSystem.smooth(duration: AnimationSystem.bubbleDisappear)) {
            scale = 0
            opacity = 0
        }
        
        // Notify parent after animation completes
        DispatchQueue.main.asyncAfter(deadline: .now() + AnimationSystem.bubbleDisappear) {
            onDisappear()
        }
    }
}

// MARK: - Bubble Container View
//
// Manages multiple bubbles, positioning them organically around the voice orb.
// Handles bubble lifecycle, staggered appearances, and maximum bubble count.
//
// Positioning Strategy:
// - Bubbles float at different heights around the orb
// - Positions are semi-random but aesthetically pleasing
// - Max 5 bubbles visible at once (per spec)
// - New bubbles appear with staggered timing
//
// Based on approved design and user feedback
// Date: 2026-01-18

public struct BubbleContainerView: View {
    // MARK: - Bubble Model
    //
    // Represents a single bubble with its data and position
    struct BubbleData: Identifiable {
        let id: String
        let text: String
        let position: BubblePosition
    }
    
    // MARK: - Bubble Position
    //
    // Defines where a bubble appears relative to the orb
    struct BubblePosition {
        let angle: Double      // Angle around orb (0-360 degrees)
        let distance: CGFloat  // Distance from orb center
        let height: CGFloat    // Vertical offset for organic placement
    }
    
    // MARK: - Properties
    
    // Array of bubble suggestions to display
    @Binding var bubbles: [String]
    
    // Callback when a bubble is tapped
    let onBubbleTap: (String) -> Void
    
    // MARK: - State
    
    // Currently visible bubbles with their positions
    @State private var visibleBubbles: [BubbleData] = []
    
    // Predefined positions for organic placement
    // These positions are carefully chosen to look natural
    private let positions: [BubblePosition] = [
        BubblePosition(angle: 45, distance: 180, height: -40),   // Top-right, higher
        BubblePosition(angle: 135, distance: 200, height: 20),   // Top-left, middle
        BubblePosition(angle: 225, distance: 190, height: -20),  // Bottom-left, slightly higher
        BubblePosition(angle: 315, distance: 210, height: 40),   // Bottom-right, lower
        BubblePosition(angle: 90, distance: 220, height: 0),     // Right, centered
    ]
    
    // MARK: - Body
    
    public var body: some View {
        ZStack {
            // Render each visible bubble at its position
            ForEach(visibleBubbles) { bubble in
                BubbleView(
                    text: bubble.text,
                    id: bubble.id,
                    onTap: {
                        onBubbleTap(bubble.text)
                    },
                    onDisappear: {
                        removeBubble(id: bubble.id)
                    }
                )
                .offset(
                    x: bubble.position.distance * cos(bubble.position.angle * .pi / 180),
                    y: bubble.position.distance * sin(bubble.position.angle * .pi / 180) + bubble.position.height
                )
                .accessibilityIdentifier(AccessibilityIdentifiers.bubble(at: visibleBubbles.firstIndex(where: { $0.id == bubble.id }) ?? 0))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: bubbles) {
            updateVisibleBubbles(bubbles)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.bubbleContainer)
    }
    
    // MARK: - Update Visible Bubbles
    //
    // When the bubbles array changes, add new bubbles with staggered timing
    // Maintains max 5 bubbles visible at once
    private func updateVisibleBubbles(_ newBubbles: [String]) {
        // Remove bubbles that are no longer in the array
        let newBubbleSet = Set(newBubbles)
        visibleBubbles.removeAll { bubble in
            !newBubbleSet.contains(bubble.text)
        }
        
        // Add new bubbles that aren't already visible
        let visibleTexts = Set(visibleBubbles.map { $0.text })
        let bubblestoAdd = newBubbles.filter { !visibleTexts.contains($0) }
        
        // Add new bubbles with staggered timing
        for (index, text) in bubblestoAdd.enumerated() {
            // Limit to max 5 bubbles
            guard visibleBubbles.count < 5 else { break }
            
            // Assign a position (cycle through available positions)
            let positionIndex = visibleBubbles.count % positions.count
            let position = positions[positionIndex]
            
            // Create bubble data
            let bubbleData = BubbleData(
                id: UUID().uuidString,
                text: text,
                position: position
            )
            
            // Add with staggered delay
            let delay = Double(index) * AnimationSystem.bubbleStagger
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                visibleBubbles.append(bubbleData)
            }
        }
    }
    
    // MARK: - Remove Bubble
    //
    // Called when a bubble's lifecycle completes or user taps it
    private func removeBubble(id: String) {
        visibleBubbles.removeAll { $0.id == id }
    }
}

// MARK: - Preview Provider
//
// SwiftUI previews for bubble components
#if DEBUG
struct BubbleView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            // Single bubble
            BubbleView(
                text: "Create a timeline",
                id: "preview1",
                onTap: { print("Bubble tapped") },
                onDisappear: { print("Bubble disappeared") }
            )
            .previewDisplayName("Single Bubble")
            
            // Bubble container with multiple bubbles
            BubbleContainerView(
                bubbles: .constant([
                    "Create a timeline",
                    "Show me a chart",
                    "Make a checklist",
                    "Compare options",
                    "Visualize data"
                ]),
                onBubbleTap: { text in
                    print("Tapped: \(text)")
                }
            )
            .previewDisplayName("Bubble Container")
        }
        .frame(width: 800, height: 600)
        .background(ColorTokens.backgroundDark)
    }
}
#endif
