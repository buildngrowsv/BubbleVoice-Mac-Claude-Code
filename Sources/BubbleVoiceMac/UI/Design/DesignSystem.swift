import SwiftUI

// MARK: - Design System for BubbleVoice Mac
//
// This design system implements the "Liquid Glass" aesthetic approved in HC-8A.
// It provides a consistent visual language across all UI components with a focus on:
// - Voice-first, ambient interaction
// - Glass morphism with subtle transparency
// - Smooth, organic animations
// - Sophisticated, meditative aesthetic
//
// Based on approved prototype: prototypes/voice-first-v3.html
// Design decisions documented in: DESIGN_DECISIONS.md
// Date: 2026-01-18

// MARK: - Color Tokens
//
// Color palette for the Liquid Glass aesthetic.
// Uses near-black backgrounds with subtle white overlays for glass effects.
// Accent colors use purple-to-violet gradient for interactive elements.
//
// Usage:
// - Background: Use for main app background
// - Glass overlays: Use glassWhite/glassBorder for panels and cards
// - Accents: Use for voice orb, bubbles, and interactive elements
// - Text: Use textPrimary/textSecondary for content hierarchy
public struct ColorTokens {
    // MARK: Background Colors
    // Near-black background (#0a0a0f) creates the ambient, meditative base
    public static let backgroundDark = Color(hex: "0a0a0f")
    
    // MARK: Accent Colors
    // Purple-to-violet gradient used for voice orb and interactive elements
    // These colors convey intelligence, creativity, and calm focus
    public static let accentPurple = Color(hex: "667eea")
    public static let accentViolet = Color(hex: "764ba2")
    
    // MARK: Glass Morphism Colors
    // Subtle white overlays create the "liquid glass" effect
    // Combined with backdrop blur for depth and sophistication
    public static let glassWhite = Color.white.opacity(0.08)
    public static let glassWhiteMedium = Color.white.opacity(0.05)
    public static let glassWhiteLight = Color.white.opacity(0.03)
    public static let glassBorder = Color.white.opacity(0.1)
    public static let glassBorderSubtle = Color.white.opacity(0.08)
    
    // MARK: Text Colors
    // High contrast white for readability on dark backgrounds
    // Multiple opacity levels for information hierarchy
    public static let textPrimary = Color.white.opacity(0.95)
    public static let textSecondary = Color.white.opacity(0.85)
    public static let textTertiary = Color.white.opacity(0.6)
    public static let textSubtle = Color.white.opacity(0.4)
    
    // MARK: State Colors
    // Semantic colors for success, warning, error states
    // Muted to maintain the calm aesthetic
    public static let success = Color(hex: "4ade80").opacity(0.8)
    public static let warning = Color(hex: "fbbf24").opacity(0.8)
    public static let error = Color(hex: "f87171").opacity(0.8)
}

// MARK: - Typography
//
// Font system optimized for readability and hierarchy.
// Uses SF Pro (system font) for native macOS feel.
// Sizes are carefully chosen for the voice-first interface where text is secondary.
//
// Usage:
// - Use larger sizes (title, headline) sparingly
// - Body text should be comfortable to read but not dominant
// - Caption/footnote for subtle UI labels
public struct Typography {
    // MARK: Font Sizes
    public static let largeTitle: CGFloat = 34
    public static let title: CGFloat = 28
    public static let title2: CGFloat = 22
    public static let headline: CGFloat = 17
    public static let body: CGFloat = 15
    public static let callout: CGFloat = 14
    public static let subheadline: CGFloat = 13
    public static let footnote: CGFloat = 12
    public static let caption: CGFloat = 11
    
    // MARK: Font Weights
    // Weights chosen for clarity on dark backgrounds
    public static let light: Font.Weight = .light
    public static let regular: Font.Weight = .regular
    public static let medium: Font.Weight = .medium
    public static let semibold: Font.Weight = .semibold
    public static let bold: Font.Weight = .bold
    
    // MARK: Line Heights
    // Comfortable spacing for multi-line text
    public static let lineSpacingTight: CGFloat = 2
    public static let lineSpacingNormal: CGFloat = 4
    public static let lineSpacingRelaxed: CGFloat = 6
    
    // MARK: Letter Spacing
    // Subtle tracking for uppercase labels
    public static let letterSpacingTight: CGFloat = -0.5
    public static let letterSpacingNormal: CGFloat = 0
    public static let letterSpacingWide: CGFloat = 1.0
}

// MARK: - Spacing System
//
// Consistent spacing scale based on 4px grid.
// Provides rhythm and alignment across all UI components.
//
// Usage:
// - Use smaller values (xs, sm, md) for component internals
// - Use larger values (lg, xl, xxl) for layout spacing
// - Maintain consistent gaps between related elements
public struct Spacing {
    public static let xxs: CGFloat = 4
    public static let xs: CGFloat = 8
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 16
    public static let lg: CGFloat = 20
    public static let xl: CGFloat = 24
    public static let xxl: CGFloat = 30
    public static let xxxl: CGFloat = 40
    
    // MARK: Specific Spacing Values
    // Named spacing for specific use cases in the design
    public static let artifactGap: CGFloat = 20        // Gap between artifact cards
    public static let cardPadding: CGFloat = 30        // Internal padding for cards
    public static let panelPadding: CGFloat = 30       // Padding for panels
    public static let bubbleSpacing: CGFloat = 12      // Gap between bubbles
}

// MARK: - Layout Constants
//
// Key layout dimensions and ratios from the approved design.
// These values define the core spatial relationships in the UI.
//
// Based on user feedback:
// - "Majority of the right side should be the artifact"
// - "The chat window shrinks and the artifacts takes majority of width"
// - Artifacts need space for graphs, charts, complex visualizations
public struct Layout {
    // MARK: Width Ratios
    // When artifact panel is visible, conversation compresses to 35%, artifacts take 65%
    // This gives artifacts plenty of space for complex visualizations
    public static let conversationWidthRatio: CGFloat = 0.35  // 35% when compressed
    public static let artifactWidthRatio: CGFloat = 0.65      // 65% when visible
    
    // MARK: Component Sizes
    public static let voiceOrbSize: CGFloat = 200             // Central orb diameter
    public static let voiceOrbSizeCompressed: CGFloat = 160   // Orb size when compressed
    
    // MARK: Artifact Panel
    public static let artifactCardMaxHeight: CGFloat = 600    // Max height per artifact card
    public static let artifactCardMinHeight: CGFloat = 200    // Min height for small artifacts
    
    // MARK: Bubble Constraints
    public static let bubbleMinWidth: CGFloat = 120
    public static let bubbleMaxWidth: CGFloat = 280
    public static let bubbleHeight: CGFloat = 44
    
    // MARK: Panel Constraints
    public static let minWindowWidth: CGFloat = 800
    public static let minWindowHeight: CGFloat = 600
}

// MARK: - Animation System
//
// Timing and easing functions for smooth, organic animations.
// All animations use cubic-bezier easing for natural motion.
//
// Philosophy:
// - Animations should feel organic, not mechanical
// - Use overshoot for playful elements (bubbles)
// - Use smooth ease for structural changes (panel sliding)
// - Keep durations short enough to feel responsive
//
// Based on approved prototype animations
public struct AnimationSystem {
    // MARK: Durations
    public static let instant: Double = 0.1
    public static let fast: Double = 0.2
    public static let standard: Double = 0.4
    public static let slow: Double = 0.6
    public static let verySlow: Double = 0.8
    
    // MARK: Specific Animation Durations
    public static let bubbleAppear: Double = 0.6        // Bubble scale-in animation
    public static let bubbleDisappear: Double = 0.4     // Bubble scale-out animation
    public static let bubbleLifetime: Double = 8.0      // How long bubbles stay visible
    public static let bubbleStagger: Double = 0.4       // Delay between bubble appearances
    
    public static let panelSlide: Double = 0.4          // Panel slide in/out
    public static let orbPulse: Double = 2.0            // Voice orb pulse cycle
    public static let layoutTransition: Double = 0.4    // Layout width changes
    
    // MARK: Easing Curves
    // Custom timing curves for different animation types
    // cubic-bezier(0.4, 0, 0.2, 1) = smooth ease in-out
    public static let smoothEase = Animation.timingCurve(0.4, 0, 0.2, 1)
    
    // Overshoot for playful bubble animations
    // Scales slightly beyond target then settles
    public static let overshoot = Animation.spring(response: 0.6, dampingFraction: 0.7, blendDuration: 0)
    
    // Gentle spring for organic motion
    public static let gentleSpring = Animation.spring(response: 0.5, dampingFraction: 0.8, blendDuration: 0)
    
    // MARK: Convenience Methods
    public static func smooth(duration: Double = standard) -> Animation {
        return Animation.timingCurve(0.4, 0, 0.2, 1, duration: duration)
    }
    
    public static func spring(stiffness: Double = 170, damping: Double = 15) -> Animation {
        return Animation.interpolatingSpring(stiffness: stiffness, damping: damping)
    }
}

// MARK: - Shadow System
//
// Layered shadows for depth and elevation.
// Creates the "floating" effect for glass elements.
//
// Usage:
// - Use subtle shadows for cards and panels
// - Use medium shadows for interactive elements
// - Use strong shadows for voice orb (focal point)
public struct Shadows {
    // MARK: Shadow Definitions
    // Subtle shadow for background cards
    public static let subtle = Shadow(
        color: Color.black.opacity(0.1),
        radius: 10,
        x: 0,
        y: 2
    )
    
    // Medium shadow for interactive elements
    public static let medium = Shadow(
        color: Color.black.opacity(0.2),
        radius: 20,
        x: 0,
        y: 4
    )
    
    // Strong shadow for primary elements (voice orb)
    public static let strong = Shadow(
        color: Color.black.opacity(0.3),
        radius: 40,
        x: 0,
        y: 8
    )
    
    // Glow effect for accent elements
    public static let glow = Shadow(
        color: ColorTokens.accentPurple.opacity(0.4),
        radius: 30,
        x: 0,
        y: 0
    )
}

// MARK: - Shadow Helper
//
// Represents a shadow with color, radius, and offset.
// Used by the Shadows system above.
public struct Shadow: Sendable {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

// MARK: - Corner Radius System
//
// Consistent corner radii for different component types.
// Larger radii contribute to the soft, organic aesthetic.
public struct CornerRadius {
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 12
    public static let large: CGFloat = 16
    public static let xlarge: CGFloat = 24
    public static let pill: CGFloat = 999  // For fully rounded pills
}

// MARK: - Blur Intensity
//
// Backdrop blur values for glass morphism effect.
// Higher values create stronger frosted glass appearance.
//
// Note: SwiftUI's .blur() modifier doesn't support backdrop-filter
// We'll need to use visual effect views for true backdrop blur on macOS
public struct BlurIntensity {
    public static let subtle: CGFloat = 20
    public static let medium: CGFloat = 30
    public static let strong: CGFloat = 40
}

// MARK: - Color Extension for Hex Support
//
// Utility extension to create SwiftUI Colors from hex strings.
// Used throughout the design system for precise color matching.
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - View Extension for Glass Effect
//
// Convenience modifier to apply the liquid glass aesthetic to any view.
// Combines background color, border, corner radius, and shadow.
//
// Usage:
// ```swift
// MyView()
//     .glassEffect()
// ```
extension View {
    public func glassEffect(
        background: Color = ColorTokens.glassWhite,
        border: Color = ColorTokens.glassBorder,
        cornerRadius: CGFloat = CornerRadius.large,
        shadow: Shadow = Shadows.subtle
    ) -> some View {
        self
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(border, lineWidth: 1)
            )
            .cornerRadius(cornerRadius)
            .shadow(
                color: shadow.color,
                radius: shadow.radius,
                x: shadow.x,
                y: shadow.y
            )
    }
}

// MARK: - View Extension for Smooth Animations
//
// Convenience modifier to apply the standard smooth animation.
// Uses the cubic-bezier timing from the design system.
//
// Usage:
// ```swift
// MyView()
//     .smoothAnimation()
// ```
extension View {
    public func smoothAnimation(duration: Double = AnimationSystem.standard) -> some View {
        self.animation(AnimationSystem.smooth(duration: duration), value: UUID())
    }
}
