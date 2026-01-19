import SwiftUI

// MARK: - Voice Orb View
//
// The central focal point of the BubbleVoice interface.
// A circular gradient orb that pulses when listening and glows during interaction.
//
// Design Philosophy:
// - This is THE primary interaction point - everything else is secondary
// - The orb should feel alive, responsive, and inviting
// - Animations should be smooth and organic, never mechanical
// - The gradient and glow convey intelligence and presence
//
// States:
// - Idle: Gentle static glow
// - Listening: Pulsing animation to show active listening
// - Speaking: Subtle shimmer to show AI is responding
// - Thinking: Slower pulse to show processing
//
// Based on approved prototype: prototypes/voice-first-v3.html
// Design decisions: DESIGN_DECISIONS.md
// Date: 2026-01-18

public struct VoiceOrbView: View {
    // MARK: - State
    //
    // The orb's appearance and behavior changes based on conversation state.
    // This enum defines all possible visual states.
    public enum OrbState {
        case idle       // Not in conversation, waiting for interaction
        case listening  // Actively listening to user speech
        case thinking   // Processing user input
        case speaking   // AI is responding
    }
    
    // MARK: - Properties
    
    // Current state of the orb - drives animations and appearance
    let state: OrbState
    
    // Whether the conversation area is compressed (artifact panel visible)
    // When compressed, the orb shrinks slightly to give more space
    let isCompressed: Bool
    
    // Tap action when user clicks the orb
    let onTap: () -> Void
    
    // MARK: - Animation State
    
    // Pulse animation scale factor
    // Animates from 1.0 to 1.1 and back for breathing effect
    @State private var pulseScale: CGFloat = 1.0
    
    // Rotation angle for shimmer effect during speaking
    @State private var shimmerRotation: Double = 0
    
    // Glow intensity for interactive feedback
    @State private var glowIntensity: Double = 0.4
    
    // MARK: - Computed Properties
    
    // Orb size based on compression state
    private var orbSize: CGFloat {
        isCompressed ? Layout.voiceOrbSizeCompressed : Layout.voiceOrbSize
    }
    
    // Should the orb pulse based on current state?
    private var shouldPulse: Bool {
        state == .listening || state == .thinking
    }
    
    // Pulse speed varies by state
    private var pulseSpeed: Double {
        switch state {
        case .listening:
            return 1.5  // Faster pulse when actively listening
        case .thinking:
            return 2.5  // Slower pulse when processing
        default:
            return 2.0  // Default pulse speed
        }
    }
    
    // MARK: - Body
    
    public var body: some View {
        ZStack {
            // MARK: Background Glow Layers
            // Multiple overlapping circles create depth and luminosity
            // The glow should feel like it's emanating from within
            
            // Outer glow - largest, most diffuse
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            ColorTokens.accentPurple.opacity(glowIntensity * 0.3),
                            Color.clear
                        ]),
                        center: .center,
                        startRadius: 0,
                        endRadius: orbSize * 0.8
                    )
                )
                .frame(width: orbSize * 1.6, height: orbSize * 1.6)
                .blur(radius: 40)
            
            // Middle glow - medium intensity
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            ColorTokens.accentViolet.opacity(glowIntensity * 0.5),
                            Color.clear
                        ]),
                        center: .center,
                        startRadius: 0,
                        endRadius: orbSize * 0.6
                    )
                )
                .frame(width: orbSize * 1.3, height: orbSize * 1.3)
                .blur(radius: 30)
            
            // MARK: Main Orb Body
            // The primary circular element with gradient fill
            // This is what the user perceives as "the orb"
            Circle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            ColorTokens.accentPurple,
                            ColorTokens.accentViolet
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: orbSize, height: orbSize)
                .overlay(
                    // Inner highlight for depth
                    // Creates a subtle 3D effect
                    Circle()
                        .fill(
                            RadialGradient(
                                gradient: Gradient(colors: [
                                    Color.white.opacity(0.3),
                                    Color.clear
                                ]),
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: orbSize * 0.6
                            )
                        )
                )
                .shadow(color: Shadows.strong.color, radius: Shadows.strong.radius, x: 0, y: 8)
            
            // MARK: Shimmer Effect (Speaking State)
            // Rotating gradient overlay that appears when AI is speaking
            // Creates a sense of active output/generation
            if state == .speaking {
                Circle()
                    .fill(
                        AngularGradient(
                            gradient: Gradient(colors: [
                                Color.white.opacity(0.0),
                                Color.white.opacity(0.3),
                                Color.white.opacity(0.0)
                            ]),
                            center: .center,
                            angle: .degrees(shimmerRotation)
                        )
                    )
                    .frame(width: orbSize, height: orbSize)
                    .blendMode(.overlay)
            }
            
            // MARK: State Indicator Icon (Optional)
            // Could show microphone, thinking dots, or speaker icon
            // Currently minimal to keep focus on the orb itself
            stateIcon
                .foregroundColor(.white.opacity(0.9))
                .font(.system(size: orbSize * 0.25, weight: .light))
        }
        .scaleEffect(pulseScale)
        .frame(width: orbSize * 1.6, height: orbSize * 1.6) // Account for glow
        .onTapGesture {
            // Provide haptic feedback on tap
            // Then trigger the action
            onTap()
        }
        .onAppear {
            startAnimations()
        }
        .onChange(of: state) {
            updateAnimationsForState()
        }
        .animation(AnimationSystem.smooth(duration: AnimationSystem.layoutTransition), value: isCompressed)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("Tap to \(state == .idle ? "start conversation" : "interrupt")")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityIdentifiers.voiceOrb)
    }
    
    // MARK: - State Icon
    //
    // Optional icon that appears in the center of the orb
    // Shows current state visually for accessibility and clarity
    @ViewBuilder
    private var stateIcon: some View {
        switch state {
        case .idle:
            // Microphone icon suggests "tap to speak"
            Image(systemName: "mic.fill")
        case .listening:
            // Waveform suggests active listening
            Image(systemName: "waveform")
        case .thinking:
            // Ellipsis suggests processing
            Image(systemName: "ellipsis")
        case .speaking:
            // Speaker suggests output
            Image(systemName: "speaker.wave.2.fill")
        }
    }
    
    // MARK: - Accessibility Label
    //
    // Descriptive label for screen readers
    private var accessibilityLabel: String {
        switch state {
        case .idle:
            return "Voice assistant, ready"
        case .listening:
            return "Listening to your voice"
        case .thinking:
            return "Processing your request"
        case .speaking:
            return "Speaking response"
        }
    }
    
    // MARK: - Animation Control
    
    // Start all animations when view appears
    private func startAnimations() {
        startPulseAnimation()
        startShimmerAnimation()
        startGlowAnimation()
    }
    
    // Update animations when state changes
    private func updateAnimationsForState() {
        // Adjust glow intensity based on state
        withAnimation(AnimationSystem.smooth(duration: 0.3)) {
            switch state {
            case .idle:
                glowIntensity = 0.4
            case .listening:
                glowIntensity = 0.8
            case .thinking:
                glowIntensity = 0.6
            case .speaking:
                glowIntensity = 0.7
            }
        }
    }
    
    // MARK: Pulse Animation
    //
    // Breathing effect that scales the orb up and down
    // Speed and intensity vary by state
    private func startPulseAnimation() {
        guard shouldPulse else {
            // Reset to normal scale if not pulsing
            withAnimation(AnimationSystem.smooth(duration: 0.3)) {
                pulseScale = 1.0
            }
            return
        }
        
        // Animate to expanded state
        withAnimation(
            Animation.easeInOut(duration: pulseSpeed)
                .repeatForever(autoreverses: true)
        ) {
            pulseScale = 1.1
        }
    }
    
    // MARK: Shimmer Animation
    //
    // Rotating gradient effect during speaking state
    // Creates sense of active generation
    private func startShimmerAnimation() {
        guard state == .speaking else { return }
        
        withAnimation(
            Animation.linear(duration: 3.0)
                .repeatForever(autoreverses: false)
        ) {
            shimmerRotation = 360
        }
    }
    
    // MARK: Glow Animation
    //
    // Subtle pulsing of the glow intensity
    // Adds life to the idle state
    private func startGlowAnimation() {
        withAnimation(
            Animation.easeInOut(duration: 2.0)
                .repeatForever(autoreverses: true)
        ) {
            glowIntensity += 0.2
        }
    }
}

// MARK: - Preview Provider
//
// SwiftUI previews for different orb states
// Useful for rapid iteration on appearance and animations
#if DEBUG
struct VoiceOrbView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            // Idle state
            VoiceOrbView(
                state: .idle,
                isCompressed: false,
                onTap: { print("Orb tapped") }
            )
            .previewDisplayName("Idle")
            
            // Listening state
            VoiceOrbView(
                state: .listening,
                isCompressed: false,
                onTap: { print("Orb tapped") }
            )
            .previewDisplayName("Listening")
            
            // Thinking state
            VoiceOrbView(
                state: .thinking,
                isCompressed: false,
                onTap: { print("Orb tapped") }
            )
            .previewDisplayName("Thinking")
            
            // Speaking state
            VoiceOrbView(
                state: .speaking,
                isCompressed: false,
                onTap: { print("Orb tapped") }
            )
            .previewDisplayName("Speaking")
            
            // Compressed state
            VoiceOrbView(
                state: .listening,
                isCompressed: true,
                onTap: { print("Orb tapped") }
            )
            .previewDisplayName("Compressed")
        }
        .frame(width: 600, height: 600)
        .background(ColorTokens.backgroundDark)
    }
}
#endif
