// ============================================================================
// WaveformView.swift - Audio Level Visualization for Voice Input
// ============================================================================
//
// TECHNICAL: A SwiftUI view that visualizes audio input levels in real-time.
// Subscribes to AudioEngineManager.audioLevel and renders animated bars or
// a smooth waveform to indicate voice activity.
//
// PRODUCT CONTEXT: Visual feedback is critical for voice-first apps. Users need
// to see that:
// 1. The app is listening (not broken/frozen)
// 2. Their voice is being picked up (not too quiet/loud)
// 3. When they're speaking vs. silent (turn detection feedback)
// This view provides that immediate visual confirmation.
//
// WHY Canvas + TimelineView: We use Canvas for performant custom drawing and
// TimelineView for smooth 60fps animation because:
// 1. Canvas is GPU-accelerated for smooth rendering
// 2. TimelineView provides precise animation timing
// 3. Custom drawing gives full control over visual style
// 4. No UIKit dependencies - pure SwiftUI
//
// ALTERNATIVE CONSIDERED: Using Path with animation modifiers was simpler
// but caused frame drops on fast level changes. Canvas provides consistent
// 60fps performance.
//
// ARCHITECTURE:
// ```
// AudioEngineManager.audioLevel ───► WaveformView ───► Canvas Drawing
//         (0.0-1.0)                   (animation)       (bars/wave)
// ```
//
// VISUAL STYLES AVAILABLE:
// - .bars: Animated vertical bars (default, classic VU meter style)
// - .wave: Smooth sine wave that reacts to level
// - .dots: Pulsing circular dots
// - .minimal: Single pulsing circle
//
// SPEC REFERENCE: TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 4.1.5
// PRD REFERENCE: PRD_BUBBLEVOICE_MAC.md Section 3.2.1 (Visual Feedback)
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 1.5
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - WaveformStyle
// ============================================================================
/// Visual style options for the waveform display.
///
/// TECHNICAL: Different styles for different contexts:
/// - Bars are familiar (like audio equipment)
/// - Wave is smoother and more modern
/// - Dots are minimal and unobtrusive
/// - Minimal is for compact UI states
///
/// PRODUCT: Default is .bars because it's most intuitive for voice feedback.
public enum WaveformStyle {
    /// Animated vertical bars like a VU meter
    case bars
    /// Smooth undulating wave
    case wave
    /// Pulsing circular dots
    case dots
    /// Single pulsing circle (most minimal)
    case minimal
}

// ============================================================================
// MARK: - WaveformView
// ============================================================================
/// Animated waveform visualization for audio input levels.
///
/// TECHNICAL: Renders real-time audio level visualization using SwiftUI Canvas.
/// Supports multiple visual styles and customizable colors.
///
/// PERFORMANCE: Uses Canvas for GPU-accelerated drawing and TimelineView
/// for precise 60fps animation. Memory usage is constant (no growing buffers).
///
/// USAGE:
/// ```swift
/// @StateObject var audioManager = AudioEngineManager()
///
/// WaveformView(audioLevel: audioManager.audioLevel)
///     .frame(height: 40)
///
/// // Or with custom style
/// WaveformView(
///     audioLevel: audioManager.audioLevel,
///     style: .wave,
///     primaryColor: .blue,
///     isActive: audioManager.isCapturing
/// )
/// ```
///
/// DATE: 2026-01-18
public struct WaveformView: View {

    // ========================================================================
    // MARK: - Properties
    // ========================================================================

    /// Current audio level (0.0 to 1.0).
    /// TECHNICAL: This should be bound to AudioEngineManager.audioLevel.
    /// Updates at ~60Hz during capture.
    public var audioLevel: Float

    /// Visual style for the waveform.
    /// PRODUCT: Different contexts may prefer different styles.
    public var style: WaveformStyle

    /// Primary color for the waveform.
    /// TECHNICAL: Used for active/filled portions.
    public var primaryColor: Color

    /// Secondary color for inactive portions.
    /// TECHNICAL: Used for background/inactive bars.
    public var secondaryColor: Color

    /// Whether the waveform should animate.
    /// TECHNICAL: When false, shows static visualization.
    /// Set to false when not capturing to save CPU.
    public var isActive: Bool

    /// Number of bars (for .bars style).
    /// TECHNICAL: More bars = more detail but higher CPU.
    private let barCount: Int = 7

    /// Animation phase for wave effect.
    @State private var animationPhase: Double = 0

    /// Smoothed audio level for display.
    /// TECHNICAL: Additional smoothing on top of AudioEngineManager's smoothing
    /// for even smoother visual transitions.
    @State private var displayLevel: Float = 0

    // ========================================================================
    // MARK: - Initialization
    // ========================================================================

    /// Initialize a WaveformView.
    ///
    /// - Parameters:
    ///   - audioLevel: Current audio level (0.0-1.0)
    ///   - style: Visual style (default: .bars)
    ///   - primaryColor: Color for active portions (default: .accentColor)
    ///   - secondaryColor: Color for inactive portions (default: .secondary)
    ///   - isActive: Whether to animate (default: true)
    public init(
        audioLevel: Float,
        style: WaveformStyle = .bars,
        primaryColor: Color = .accentColor,
        secondaryColor: Color = .secondary.opacity(0.3),
        isActive: Bool = true
    ) {
        self.audioLevel = audioLevel
        self.style = style
        self.primaryColor = primaryColor
        self.secondaryColor = secondaryColor
        self.isActive = isActive
    }

    // ========================================================================
    // MARK: - Body
    // ========================================================================

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isActive)) { timeline in
            Canvas { context, size in
                // Update display level with smoothing
                let targetLevel = isActive ? audioLevel : 0
                let smoothingFactor: Float = 0.2
                let newLevel = displayLevel + smoothingFactor * (targetLevel - displayLevel)

                // Draw based on style
                switch style {
                case .bars:
                    drawBars(context: context, size: size, level: newLevel, phase: animationPhase)
                case .wave:
                    drawWave(context: context, size: size, level: newLevel, phase: animationPhase)
                case .dots:
                    drawDots(context: context, size: size, level: newLevel, phase: animationPhase)
                case .minimal:
                    drawMinimal(context: context, size: size, level: newLevel, phase: animationPhase)
                }
            }
            .onChange(of: timeline.date) { _, _ in
                // Update animation phase for continuous animation
                animationPhase += 0.1
                if animationPhase > .pi * 2 {
                    animationPhase -= .pi * 2
                }

                // Smooth the display level
                let targetLevel = isActive ? audioLevel : 0
                let smoothingFactor: Float = 0.2
                displayLevel = displayLevel + smoothingFactor * (targetLevel - displayLevel)
            }
        }
        .accessibilityLabel("Audio level: \(Int(audioLevel * 100)) percent")
    }

    // ========================================================================
    // MARK: - Drawing Functions
    // ========================================================================

    /// Draw bars style visualization.
    ///
    /// TECHNICAL: Renders vertical bars like a classic VU meter.
    /// Center bar is tallest, outer bars are shorter for aesthetic balance.
    /// Bar heights modulate based on audio level.
    private func drawBars(context: GraphicsContext, size: CGSize, level: Float, phase: Double) {
        let barWidth = size.width / CGFloat(barCount * 2 - 1)
        let maxHeight = size.height * 0.9
        let minHeight = size.height * 0.15

        for i in 0..<barCount {
            let x = CGFloat(i) * barWidth * 2

            // Calculate height based on position and level.
            // TECHNICAL: Center bars are taller, creating a "mountain" shape.
            // Level affects the overall height scaling.
            let centerOffset = abs(CGFloat(i) - CGFloat(barCount - 1) / 2) / CGFloat(barCount - 1) * 2
            let baseHeight = 1.0 - centerOffset * 0.5

            // Add some variation based on phase for organic feel
            let phaseOffset = sin(phase + Double(i) * 0.5) * 0.1

            let heightFactor = baseHeight * Double(level) + (isActive ? phaseOffset : 0)
            let barHeight = minHeight + (maxHeight - minHeight) * CGFloat(max(0, min(1, heightFactor)))

            // Draw the bar
            let rect = CGRect(
                x: x,
                y: size.height - barHeight,
                width: barWidth,
                height: barHeight
            )

            let roundedRect = RoundedRectangle(cornerRadius: barWidth / 2)
                .path(in: rect)

            // Color based on level
            let color = level > 0.1 ? primaryColor : secondaryColor
            context.fill(roundedRect, with: .color(color))
        }
    }

    /// Draw wave style visualization.
    ///
    /// TECHNICAL: Renders a smooth sine wave that reacts to audio level.
    /// Wave amplitude increases with level, creating organic visual.
    private func drawWave(context: GraphicsContext, size: CGSize, level: Float, phase: Double) {
        var path = Path()

        let midY = size.height / 2
        let amplitude = size.height * 0.4 * CGFloat(level)
        let frequency = 3.0

        // Start at left edge
        path.move(to: CGPoint(x: 0, y: midY))

        // Draw wave points
        for x in stride(from: 0, through: size.width, by: 2) {
            let normalizedX = x / size.width
            let y = midY + amplitude * CGFloat(sin(normalizedX * .pi * frequency + phase))
            path.addLine(to: CGPoint(x: x, y: y))
        }

        // Stroke the wave
        context.stroke(
            path,
            with: .color(level > 0.1 ? primaryColor : secondaryColor),
            lineWidth: 3
        )
    }

    /// Draw dots style visualization.
    ///
    /// TECHNICAL: Renders pulsing dots that scale with audio level.
    /// Creates a modern, minimal aesthetic.
    private func drawDots(context: GraphicsContext, size: CGSize, level: Float, phase: Double) {
        let dotCount = 5
        let spacing = size.width / CGFloat(dotCount + 1)
        let maxRadius = min(size.width / CGFloat(dotCount + 1) / 2, size.height / 3)
        let minRadius = maxRadius * 0.3

        for i in 0..<dotCount {
            let x = spacing * CGFloat(i + 1)
            let y = size.height / 2

            // Calculate radius based on position and level
            let centerOffset = abs(CGFloat(i) - CGFloat(dotCount - 1) / 2) / CGFloat(dotCount - 1) * 2
            let baseScale = 1.0 - centerOffset * 0.4

            let phaseOffset = sin(phase + Double(i) * 0.8) * 0.15
            let scaleFactor = baseScale * Double(level) + (isActive ? phaseOffset : 0)
            let radius = minRadius + (maxRadius - minRadius) * CGFloat(max(0, min(1, scaleFactor)))

            // Draw the dot
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            let circle = Circle().path(in: rect)

            let color = level > 0.1 ? primaryColor : secondaryColor
            context.fill(circle, with: .color(color))
        }
    }

    /// Draw minimal style visualization.
    ///
    /// TECHNICAL: Single pulsing circle that scales with level.
    /// Most compact option for tight UI spaces.
    private func drawMinimal(context: GraphicsContext, size: CGSize, level: Float, phase: Double) {
        let centerX = size.width / 2
        let centerY = size.height / 2
        let maxRadius = min(size.width, size.height) / 2 * 0.9
        let minRadius = maxRadius * 0.4

        // Calculate radius based on level
        let phaseOffset = isActive ? sin(phase) * 0.1 : 0
        let scaleFactor = Double(level) + phaseOffset
        let radius = minRadius + (maxRadius - minRadius) * CGFloat(max(0, min(1, scaleFactor)))

        // Draw outer ring
        let outerRect = CGRect(
            x: centerX - maxRadius,
            y: centerY - maxRadius,
            width: maxRadius * 2,
            height: maxRadius * 2
        )
        let outerCircle = Circle().path(in: outerRect)
        context.stroke(outerCircle, with: .color(secondaryColor), lineWidth: 1)

        // Draw filled circle
        let innerRect = CGRect(
            x: centerX - radius,
            y: centerY - radius,
            width: radius * 2,
            height: radius * 2
        )
        let innerCircle = Circle().path(in: innerRect)

        let color = level > 0.1 ? primaryColor : secondaryColor.opacity(0.5)
        context.fill(innerCircle, with: .color(color))
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================
#if DEBUG
struct WaveformView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 30) {
            // Bars style at different levels
            HStack(spacing: 20) {
                VStack {
                    Text("Silent")
                    WaveformView(audioLevel: 0.0, style: .bars)
                        .frame(width: 80, height: 40)
                }
                VStack {
                    Text("Low")
                    WaveformView(audioLevel: 0.3, style: .bars)
                        .frame(width: 80, height: 40)
                }
                VStack {
                    Text("Medium")
                    WaveformView(audioLevel: 0.6, style: .bars)
                        .frame(width: 80, height: 40)
                }
                VStack {
                    Text("Loud")
                    WaveformView(audioLevel: 0.9, style: .bars)
                        .frame(width: 80, height: 40)
                }
            }

            Divider()

            // All styles at medium level
            HStack(spacing: 20) {
                VStack {
                    Text("Bars")
                    WaveformView(audioLevel: 0.5, style: .bars)
                        .frame(width: 80, height: 40)
                }
                VStack {
                    Text("Wave")
                    WaveformView(audioLevel: 0.5, style: .wave)
                        .frame(width: 80, height: 40)
                }
                VStack {
                    Text("Dots")
                    WaveformView(audioLevel: 0.5, style: .dots)
                        .frame(width: 80, height: 40)
                }
                VStack {
                    Text("Minimal")
                    WaveformView(audioLevel: 0.5, style: .minimal)
                        .frame(width: 40, height: 40)
                }
            }

            Divider()

            // Inactive state
            VStack {
                Text("Inactive (isActive: false)")
                WaveformView(audioLevel: 0.5, style: .bars, isActive: false)
                    .frame(width: 120, height: 40)
            }
        }
        .padding()
        .background(Color(nsColor: .windowBackgroundColor))
    }
}
#endif
