import SwiftUI

// MARK: - Main Layout View
//
// The primary layout for BubbleVoice Mac.
// Implements the voice-first, orb-centered design with dynamic artifact panel.
//
// Layout States:
// 1. Voice-First Mode (default):
//    - Full width conversation area with centered voice orb
//    - Bubbles floating around the orb
//    - Artifact panel hidden (width: 0)
//
// 2. Artifact Viewing Mode:
//    - Conversation area compressed to 35% width
//    - Artifact panel visible at 65% width
//    - Smooth animated transition between states
//
// Design Philosophy:
// - The orb is the center of attention
// - Everything else fades into the background
// - Artifacts slide in when needed, don't dominate by default
// - Smooth, organic transitions between states
//
// Based on approved prototype: prototypes/voice-first-v3.html
// Design decisions: DESIGN_DECISIONS.md
// User feedback: "Majority of the right side should be the artifact...
//                 The chat window shrinks and the artifacts takes majority of width"
// Date: 2026-01-18

public struct MainLayoutView: View {
    // MARK: - State
    
    // Whether artifact panel is visible
    @State private var showArtifactPanel: Bool = false
    
    // Current conversation state (drives orb appearance)
    @State private var conversationState: VoiceOrbView.OrbState = .idle
    
    // Active bubbles to display
    @State private var activeBubbles: [String] = []
    
    // Artifacts to display in panel
    @State private var artifacts: [Artifact] = []
    
    // Current transcript from speech recognition
    // TECHNICAL: Bound to EditableSpeechInput for real-time editing
    // PRODUCT: Users can see and edit their words as they speak
    @State private var currentTranscript: String = ""
    
    // MARK: - Body
    
    public var body: some View {
        HStack(spacing: 0) {
            // MARK: Conversation Area (Left Side)
            // Takes full width when artifact panel hidden
            // Compresses to 35% when artifact panel visible
            conversationArea
                .frame(
                    maxWidth: showArtifactPanel ? .infinity : .infinity,
                    maxHeight: .infinity
                )
                .layoutPriority(showArtifactPanel ? 0 : 1)
            
            // MARK: Artifact Panel (Right Side)
            // Slides in from right, takes 65% width when visible
            if showArtifactPanel {
                ArtifactPanelView(
                    isVisible: $showArtifactPanel,
                    artifacts: $artifacts,
                    onClose: {
                        withAnimation(AnimationSystem.smooth(duration: AnimationSystem.panelSlide)) {
                            showArtifactPanel = false
                        }
                    }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .layoutPriority(1)
                .transition(.move(edge: .trailing))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTokens.backgroundDark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.mainWindow)
    }
    
    // MARK: - Conversation Area
    //
    // The voice-first interaction space with orb, bubbles, and transcription
    private var conversationArea: some View {
        ZStack {
            // MARK: Background
            ColorTokens.backgroundDark
                .ignoresSafeArea()
            
            // MARK: Bubble Container
            // Bubbles float around the orb at various positions
            BubbleContainerView(
                bubbles: $activeBubbles,
                onBubbleTap: { bubbleText in
                    handleBubbleTap(bubbleText)
                }
            )
            
            // MARK: Voice Orb
            // Central focal point - the primary interaction element
            VoiceOrbView(
                state: conversationState,
                isCompressed: showArtifactPanel,
                onTap: {
                    handleOrbTap()
                }
            )
            
            // MARK: Transcription Overlay
            // Shows what's being said (user input and AI response)
            // Positioned below the orb
            VStack {
                Spacer()
                
                transcriptionView
                    .padding(.bottom, Spacing.xxxl)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.conversationPanel)
    }
    
    // MARK: - Transcription View
    //
    // Editable speech input with real-time transcription
    // PRODUCT: Users can see and edit their words as they speak
    // TECHNICAL: Uses EditableSpeechInput component for full editing capability
    private var transcriptionView: some View {
        EditableSpeechInput(
            text: $currentTranscript,
            isListening: conversationState == .listening,
            isPartial: conversationState == .listening,
            placeholder: "Speak or type your message...",
            onSend: { text in
                handleSendMessage(text)
            },
            onMicrophoneTap: {
                handleOrbTap()
            }
        )
        .frame(maxWidth: 600)
        .padding(.horizontal, Spacing.xl)
    }
    
    // MARK: - Interaction Handlers
    
    // Handle voice orb tap
    private func handleOrbTap() {
        switch conversationState {
        case .idle:
            // Start listening
            withAnimation(AnimationSystem.smooth(duration: 0.3)) {
                conversationState = .listening
            }
            
            // Simulate conversation flow (for testing)
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                withAnimation(AnimationSystem.smooth(duration: 0.3)) {
                    conversationState = .thinking
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    withAnimation(AnimationSystem.smooth(duration: 0.3)) {
                        conversationState = .speaking
                    }
                    
                    // Show some sample bubbles
                    activeBubbles = [
                        "Create a timeline",
                        "Show me a chart",
                        "Make a checklist"
                    ]
                    
                    // Add sample artifacts
                    artifacts = [
                        Artifact(
                            id: UUID().uuidString,
                            type: .timeline,
                            title: "Project Timeline",
                            data: Data(),
                            createdAt: Date()
                        )
                    ]
                    
                    // Show artifact panel
                    withAnimation(AnimationSystem.smooth(duration: AnimationSystem.panelSlide)) {
                        showArtifactPanel = true
                    }
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                        withAnimation(AnimationSystem.smooth(duration: 0.3)) {
                            conversationState = .idle
                        }
                    }
                }
            }
            
        case .listening, .thinking, .speaking:
            // Interrupt current action
            withAnimation(AnimationSystem.smooth(duration: 0.3)) {
                conversationState = .idle
            }
            
        }
    }
    
    // Handle bubble tap
    private func handleBubbleTap(_ bubbleText: String) {
        print("Bubble tapped: \(bubbleText)")
        
        // Remove the tapped bubble
        activeBubbles.removeAll { $0 == bubbleText }
        
        // TODO: Integrate with ConversationOrchestrator
        // This should trigger the LLM to process the bubble suggestion
    }
    
    // Handle sending a message from the editable speech input
    // TECHNICAL: Called when user presses Enter or clicks Send in EditableSpeechInput
    // PRODUCT: Allows users to edit their speech before sending to AI
    private func handleSendMessage(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        print("[MainLayoutView] Sending message: \(text)")
        
        // Clear transcript
        currentTranscript = ""
        
        // Start AI response simulation
        withAnimation(AnimationSystem.smooth(duration: 0.3)) {
            conversationState = .thinking
        }
        
        // Simulate AI processing and response
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(AnimationSystem.smooth(duration: 0.3)) {
                conversationState = .speaking
            }
            
            // Show some sample bubbles
            activeBubbles = [
                "Tell me more",
                "Create a timeline",
                "Show me a chart",
                "What else?",
                "Compare options"
            ]
            
            // Return to idle after response
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                withAnimation(AnimationSystem.smooth(duration: 0.3)) {
                    conversationState = .idle
                }
            }
        }
        
        // TODO: Send to ConversationOrchestrator for real AI processing
    }
}

// MARK: - Preview Provider
//
// SwiftUI previews for main layout
#if DEBUG
struct MainLayoutView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            // Default state (no artifacts)
            MainLayoutView()
                .previewDisplayName("Voice-First Mode")
            
            // With artifact panel
            MainLayoutView()
                .onAppear {
                    // Simulate artifact panel being visible
                    // (This won't work in preview, but shows intent)
                }
                .previewDisplayName("With Artifacts")
        }
        .frame(width: 1400, height: 900)
    }
}
#endif
