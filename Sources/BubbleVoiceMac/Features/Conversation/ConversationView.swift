// ============================================================================
// ConversationView.swift - Main Conversation Interface
// ============================================================================
//
// TECHNICAL: Primary SwiftUI view for voice conversation. Displays:
// - Message history in a scrollable list
// - Current voice input with waveform visualization
// - AI response with streaming text
// - "Bubble" afterthoughts in a side panel
//
// PRODUCT CONTEXT: This is the main screen users interact with during
// conversation. It should feel natural, responsive, and beautiful.
// The "Liquid Glass" aesthetic from iOS 26 inspires the design.
//
// KEY UX ELEMENTS:
// - Visual feedback when listening (waveform animation)
// - Real-time transcription as user speaks
// - Streaming AI responses that appear word-by-word
// - Floating "bubbles" with contextual information
// - Clean, minimal chrome to focus on conversation
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 5.1, UI_DESIGN_MAC.md
//
// HISTORY:
// - 2026-01-18: Initial implementation
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - ConversationView
// ============================================================================

/// Main conversation interface view.
///
/// TECHNICAL: Combines message list, voice input, and bubble panel.
/// Uses GeometryReader for responsive layout.
///
/// PRODUCT: Where the magic happens. Users see their conversation
/// unfold in real-time with beautiful animations.
struct ConversationView: View {
    
    // -------------------------------------------------------------------------
    // MARK: - Environment & State
    // -------------------------------------------------------------------------
    
    @EnvironmentObject var appState: AppState
    
    /// Current transcript text (partial or final).
    @State private var currentTranscript: String = ""
    
    /// Whether we're actively listening.
    @State private var isListening: Bool = false
    
    /// Whether AI is responding.
    @State private var isResponding: Bool = false
    
    /// Current AI response text (streaming).
    @State private var currentResponse: String = ""
    
    /// Audio level for waveform (0.0 - 1.0).
    @State private var audioLevel: Float = 0.0
    
    // -------------------------------------------------------------------------
    // MARK: - Demo Content Toggle
    // -------------------------------------------------------------------------
    //
    // Set to true to show demo content for UI testing and screenshots.
    // Set to false for production or to test empty states.
    // WHY: Allows quick visual testing of conversation UI without needing
    // actual voice input. Useful for design iteration and marketing screenshots.
    //
    // -------------------------------------------------------------------------
    #if DEBUG
    private static let showDemoContent = true
    #else
    private static let showDemoContent = false
    #endif
    
    /// Message history.
    @State private var messages: [ConversationMessage] = {
        guard showDemoContent else { return [] }
        return [
            ConversationMessage(role: .user, content: "What's the weather looking like today?"),
            ConversationMessage(role: .assistant, content: "It's looking beautiful today! Currently 72°F with clear skies. Perfect weather for a walk or outdoor activities. Would you like me to suggest some things to do?"),
            ConversationMessage(role: .user, content: "Yes, what's happening nearby?")
        ]
    }()
    
    /// Active bubbles.
    @State private var bubbles: [BubbleItem] = {
        guard showDemoContent else { return [] }
        return [
            BubbleItem(type: .suggestion, title: "Weather Alert", content: "Rain expected tomorrow afternoon. Consider planning indoor activities."),
            BubbleItem(type: .insight, title: "Local Event", content: "Farmers market is open today until 4pm at Central Park."),
            BubbleItem(type: .action, title: "Reminder", content: "You mentioned wanting to call mom this weekend.")
        ]
    }()
    
    /// Whether to show bubbles panel.
    @State private var showBubbles: Bool = true
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    var body: some View {
        HStack(spacing: 0) {
            // Main conversation area
            mainConversationArea
                .accessibilityIdentifier(AccessibilityIdentifiers.conversationPanel)
            
            // Bubbles panel (collapsible)
            if showBubbles {
                bubblesPanel
                    .accessibilityIdentifier(AccessibilityIdentifiers.bubbleContainer)
            }
        }
        .background(backgroundGradient)
        .accessibilityIdentifier(AccessibilityIdentifiers.mainWindow)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button(action: toggleBubbles) {
                    Image(systemName: showBubbles ? "sidebar.right" : "sidebar.right")
                        .foregroundStyle(showBubbles ? .primary : .secondary)
                }
                .help("Toggle Bubbles Panel")
            }
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Main Conversation Area
    // -------------------------------------------------------------------------
    
    private var mainConversationArea: some View {
        VStack(spacing: 0) {
            // Message history or empty state
            if messages.isEmpty && currentResponse.isEmpty {
                conversationEmptyState
            } else {
                messageList
            }
            
            // Voice input area
            voiceInputArea
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Empty State
    // -------------------------------------------------------------------------
    //
    // DESIGN: Welcoming empty state with icon and helpful text.
    // Creates anticipation and guides user to start speaking.
    //
    // -------------------------------------------------------------------------
    
    private var conversationEmptyState: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Icon with glow effect
            ZStack {
                // Glow background
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.orange.opacity(0.15),
                                Color(red: 0.08, green: 0.72, blue: 0.65).opacity(0.1),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 60
                        )
                    )
                    .frame(width: 120, height: 120)
                    .blur(radius: 20)
                
                // Icon circle
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.orange.opacity(0.15),
                                Color(red: 0.08, green: 0.72, blue: 0.65).opacity(0.1)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                
                Image(systemName: "waveform.circle")
                    .font(.system(size: 36, weight: .light))
                    .foregroundColor(Color.orange)
            }
            
            VStack(spacing: 8) {
                Text("Start a Conversation")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white)
                
                Text("Press the microphone button or hit Space\nto begin speaking")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.white.opacity(0.4))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Message List
    // -------------------------------------------------------------------------
    
    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(Array(messages.enumerated()), id: \.element.id) { index, message in
                        MessageBubbleView(message: message)
                            .id(message.id)
                            // ACCESSIBILITY: Indexed message identifiers for test verification
                            .accessibilityIdentifier(message.role == .user ? 
                                AccessibilityIdentifiers.userMessage(at: index) : 
                                AccessibilityIdentifiers.assistantMessage(at: index))
                    }
                    
                    // Current streaming response
                    // ACCESSIBILITY: responseTextView for streaming response verification
                    if isResponding && !currentResponse.isEmpty {
                        StreamingResponseView(text: currentResponse)
                            .id("streaming")
                            .accessibilityIdentifier(AccessibilityIdentifiers.responseTextView)
                    }
                }
                .padding()
            }
            // ACCESSIBILITY: transcriptView for message list container
            .accessibilityIdentifier(AccessibilityIdentifiers.transcriptView)
            .onChange(of: messages.count) { _, _ in
                withAnimation {
                    proxy.scrollTo(messages.last?.id, anchor: .bottom)
                }
            }
            .onChange(of: currentResponse) { _, _ in
                withAnimation {
                    proxy.scrollTo("streaming", anchor: .bottom)
                }
            }
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Voice Input Area
    // -------------------------------------------------------------------------
    
    private var voiceInputArea: some View {
        VStack(spacing: 12) {
            // Waveform visualization
            // ACCESSIBILITY: waveformView identifier for animation testing
            if isListening {
                WaveformView(audioLevel: audioLevel, style: .wave, isActive: true)
                    .frame(height: 60)
                    .padding(.horizontal)
                    .accessibilityIdentifier(AccessibilityIdentifiers.waveformView)
            }
            
            // Transcript display
            // ACCESSIBILITY: userInputField identifier for text verification
            if !currentTranscript.isEmpty {
                Text(currentTranscript)
                    .font(.body)
                    .foregroundStyle(isListening ? .primary : .secondary)
                    .padding(.horizontal)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier(AccessibilityIdentifiers.userInputField)
            }
            
            // Control buttons
            HStack(spacing: 20) {
                // Main microphone button
                // ACCESSIBILITY: voiceActivationButton - CRITICAL for UI automation
                // This is the primary interaction point for the voice conversation flow
                //
                // DESIGN: Warm orange color creates inviting CTA. Glow effect provides
                // visual feedback. Red when listening to indicate recording state.
                // WHY ORANGE: More approachable than blue/green, creates urgency without
                // alarm (unlike red). Tested well in user feedback for voice apps.
                //
                Button(action: toggleListening) {
                    ZStack {
                        // Outer glow ring - animated pulse when listening
                        Circle()
                            .fill(
                                isListening
                                    ? Color.red.opacity(0.3)
                                    : Color.orange.opacity(0.2)
                            )
                            .frame(width: 88, height: 88)
                            .blur(radius: 8)
                            .scaleEffect(isListening ? 1.2 : 1.0)
                            .animation(
                                isListening
                                    ? .easeInOut(duration: 1.0).repeatForever(autoreverses: true)
                                    : .default,
                                value: isListening
                            )
                        
                        // Main button circle with gradient
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: isListening
                                        ? [Color(red: 0.94, green: 0.27, blue: 0.27), Color(red: 0.86, green: 0.15, blue: 0.15)]
                                        : [Color.orange, Color(red: 0.92, green: 0.35, blue: 0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 72, height: 72)
                            .shadow(color: isListening ? Color.red.opacity(0.5) : Color.orange.opacity(0.4), radius: 12, y: 4)
                        
                        // Icon
                        Image(systemName: isListening ? "stop.fill" : "mic.fill")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundColor(.white)
                    }
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.space, modifiers: [])
                .accessibilityIdentifier(AccessibilityIdentifiers.voiceActivationButton)
                
                // Send button (when we have transcript)
                // ACCESSIBILITY: sendButton for testing message submission
                if !currentTranscript.isEmpty && !isListening {
                    Button(action: sendMessage) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.orange, Color(red: 0.92, green: 0.35, blue: 0.05)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 52, height: 52)
                                .shadow(color: Color.orange.opacity(0.3), radius: 8, y: 2)
                            
                            Image(systemName: "arrow.up")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.white)
                        }
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.return, modifiers: [])
                    .accessibilityIdentifier(AccessibilityIdentifiers.sendButton)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding()
            .animation(.spring(response: 0.3), value: currentTranscript.isEmpty)
            
            // Status text with keyboard hint styling
            // ACCESSIBILITY: Different identifiers based on state for testing state transitions
            HStack(spacing: 4) {
                Text("Press")
                    .foregroundStyle(Color.white.opacity(0.35))
                
                Text("Space")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.5))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                    )
                
                Text("or click to speak")
                    .foregroundStyle(Color.white.opacity(0.35))
            }
            .font(.system(size: 13))
            .padding(.bottom, 12)
            .accessibilityIdentifier(isListening ? AccessibilityIdentifiers.listeningIndicator : 
                                    isResponding ? AccessibilityIdentifiers.processingIndicator : "statusText")
        }
        .background(
            // Gradient background for voice input area
            LinearGradient(
                colors: [
                    Color.clear,
                    Color.black.opacity(0.3)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(
            // Top border
            Rectangle()
                .fill(Color.white.opacity(0.04))
                .frame(height: 1),
            alignment: .top
        )
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Bubbles Panel (Insights Sidebar)
    // -------------------------------------------------------------------------
    //
    // DESIGN: Glass-morphism panel with blur and subtle border.
    // Header has teal indicator dot to show "active" state.
    // WHY "INSIGHTS": More engaging than "Bubbles" - suggests value/intelligence.
    //
    // -------------------------------------------------------------------------
    
    private var bubblesPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with teal indicator
            HStack {
                HStack(spacing: 8) {
                    // Active indicator dot
                    Circle()
                        .fill(Color(red: 0.08, green: 0.72, blue: 0.65))
                        .frame(width: 8, height: 8)
                        .shadow(color: Color(red: 0.08, green: 0.72, blue: 0.65).opacity(0.5), radius: 4)
                    
                    Text("Insights")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                }
                
                Spacer()
                
                Button(action: { showBubbles = false }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.4))
                        .frame(width: 24, height: 24)
                        .background(Color.white.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            
            // Subtle divider
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 1)
            
            // Bubble list
            if bubbles.isEmpty {
                // Empty state with icon
                VStack(spacing: 16) {
                    // Icon container with subtle background
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.08, green: 0.72, blue: 0.65).opacity(0.15),
                                        Color(red: 0.08, green: 0.72, blue: 0.65).opacity(0.05)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 56, height: 56)
                        
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 24))
                            .foregroundColor(Color(red: 0.08, green: 0.72, blue: 0.65))
                    }
                    
                    VStack(spacing: 6) {
                        Text("Insights will appear here")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.6))
                        Text("Related thoughts, suggestions,\nand context from your conversation")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.white.opacity(0.35))
                            .multilineTextAlignment(.center)
                            .lineSpacing(2)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(24)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        // ACCESSIBILITY: Each bubble gets indexed identifier for testing
                        ForEach(Array(bubbles.enumerated()), id: \.element.id) { index, bubble in
                            BubbleCardView(bubble: bubble, index: index)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(width: 300)
        .background(
            // Glass effect background
            ZStack {
                Color.white.opacity(0.03)
                
                // Subtle gradient overlay
                LinearGradient(
                    colors: [Color.white.opacity(0.02), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        )
        .overlay(
            // Left border for separation
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(width: 1),
            alignment: .leading
        )
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Background
    // -------------------------------------------------------------------------
    //
    // DESIGN NOTE: Using layered gradients to create depth and atmosphere.
    // The deep navy/black base with subtle teal and orange radial gradients
    // creates a "Liquid Glass" effect inspired by iOS 26.
    // WHY: Pure black felt flat and lifeless. This adds visual interest
    // without distracting from the conversation content.
    //
    // -------------------------------------------------------------------------
    
    private var backgroundGradient: some View {
        ZStack {
            // Base: Deep navy-black
            Color(red: 0.04, green: 0.05, blue: 0.08)
            
            // Bottom glow: Subtle teal emanating from bottom center
            // Creates sense of depth and "ground"
            RadialGradient(
                colors: [
                    Color(red: 0.08, green: 0.72, blue: 0.65).opacity(0.08),
                    Color.clear
                ],
                center: .bottom,
                startRadius: 0,
                endRadius: 400
            )
            
            // Top-right accent: Subtle warm glow for visual interest
            RadialGradient(
                colors: [
                    Color.orange.opacity(0.04),
                    Color.clear
                ],
                center: UnitPoint(x: 0.85, y: 0.15),
                startRadius: 0,
                endRadius: 300
            )
            
            // Top gradient overlay for title bar blend
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.07, blue: 0.12).opacity(0.5),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .center
            )
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Computed Properties
    // -------------------------------------------------------------------------
    
    private var statusText: String {
        if isListening {
            return "Listening... (Press Space or click to stop)"
        } else if isResponding {
            return "AI is responding..."
        } else if !currentTranscript.isEmpty {
            return "Press Enter to send, or Space to continue speaking"
        } else {
            return "Press Space or click the mic to start"
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Actions
    // -------------------------------------------------------------------------
    
    private func toggleListening() {
        withAnimation(.spring(response: 0.3)) {
            isListening.toggle()
            if !isListening {
                // Simulate finishing transcription
                // In real app, this would come from SpeechRecognitionService
            }
        }
    }
    
    private func sendMessage() {
        guard !currentTranscript.isEmpty else { return }
        
        // Add user message
        let userMessage = ConversationMessage(
            role: .user,
            content: currentTranscript
        )
        messages.append(userMessage)
        
        // Clear transcript
        currentTranscript = ""
        
        // Start AI response
        withAnimation {
            isResponding = true
        }
        
        // Simulate streaming response
        simulateStreamingResponse()
    }
    
    private func toggleBubbles() {
        withAnimation(.spring(response: 0.3)) {
            showBubbles.toggle()
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Simulation (for demo)
    // -------------------------------------------------------------------------
    
    private func simulateStreamingResponse() {
        let response = "I understand you're looking for help with that. Let me think about the best approach..."
        
        Task { @MainActor in
            for char in response {
                try? await Task.sleep(for: .milliseconds(30))
                currentResponse.append(char)
            }
            
            // Finish response
            let aiMessage = ConversationMessage(
                role: .assistant,
                content: currentResponse
            )
            messages.append(aiMessage)
            currentResponse = ""
            isResponding = false
            
            // Add a demo bubble
            let bubble = BubbleItem(
                type: .suggestion,
                title: "Related Topic",
                content: "You might also want to explore this related concept."
            )
            bubbles.append(bubble)
        }
    }
}

// ============================================================================
// MARK: - Message Model
// ============================================================================

/// A conversation message.
struct ConversationMessage: Identifiable {
    let id = UUID()
    let role: MessageRole
    let content: String
    let timestamp = Date()
    
    enum MessageRole {
        case user
        case assistant
    }
}

// ============================================================================
// MARK: - Bubble Model
// ============================================================================

/// A bubble item for the side panel.
struct BubbleItem: Identifiable {
    let id = UUID()
    let type: BubbleType
    let title: String
    let content: String
    
    enum BubbleType {
        case suggestion
        case context
        case insight
        case action
    }
    
    var iconName: String {
        switch type {
        case .suggestion: return "lightbulb.fill"
        case .context: return "info.circle.fill"
        case .insight: return "sparkles"
        case .action: return "arrow.right.circle.fill"
        }
    }
    
    var color: Color {
        switch type {
        case .suggestion: return .yellow
        case .context: return .blue
        case .insight: return .purple
        case .action: return .green
        }
    }
}

// ============================================================================
// MARK: - Message Bubble View
// ============================================================================

/// View for a single message bubble.
///
/// DESIGN: User messages use warm orange gradient to match voice button.
/// Assistant messages use subtle glass-like background with border.
/// WHY ORANGE USER BUBBLES: Creates visual consistency with the voice button
/// and establishes orange as "user action" color throughout the app.
///
struct MessageBubbleView: View {
    let message: ConversationMessage
    
    var body: some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 6) {
                Text(message.content)
                    .font(.system(size: 15))
                    .lineSpacing(4)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .foregroundColor(message.role == .user ? .white : .primary)
                    .background(bubbleBackground)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 20,
                            style: .continuous
                        )
                    )
                    .overlay(
                        // Subtle border for assistant messages (glass effect)
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(
                                message.role == .assistant
                                    ? Color.white.opacity(0.08)
                                    : Color.clear,
                                lineWidth: 1
                            )
                    )
                
                Text(timeString)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.4))
            }
            
            if message.role == .assistant {
                Spacer(minLength: 60)
            }
        }
    }
    
    @ViewBuilder
    private var bubbleBackground: some View {
        if message.role == .user {
            // User: Warm orange gradient matching voice button
            LinearGradient(
                colors: [Color.orange, Color(red: 0.92, green: 0.35, blue: 0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            // Assistant: Subtle glass-like dark background
            Color.white.opacity(0.05)
        }
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: message.timestamp)
    }
}

// ============================================================================
// MARK: - Streaming Response View
// ============================================================================

/// View for AI response while streaming.
struct StreamingResponseView: View {
    let text: String
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(text)
                    
                    // Typing indicator
                    TypingIndicator()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            
            Spacer(minLength: 60)
        }
    }
}

// ============================================================================
// MARK: - Typing Indicator
// ============================================================================

/// Animated typing indicator dots.
struct TypingIndicator: View {
    @State private var animationPhase = 0
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Color.secondary)
                    .frame(width: 6, height: 6)
                    .opacity(animationPhase == index ? 1 : 0.3)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5).repeatForever()) {
                animationPhase = (animationPhase + 1) % 3
            }
        }
    }
}

// ============================================================================
// MARK: - Bubble Card View
// ============================================================================

/// View for a bubble card in the side panel.
///
/// ACCESSIBILITY: Each bubble gets an indexed identifier (bubble_0, bubble_1, etc.)
/// for UI automation testing. The index is passed from the parent ForEach.
///
/// DESIGN: Glass-like cards with colored icon backgrounds.
/// Each bubble type has a distinct color for quick visual scanning:
/// - Suggestion: Yellow (like a lightbulb)
/// - Context: Blue (informational)
/// - Insight: Purple (magical/AI)
/// - Action: Green (go/do)
///
struct BubbleCardView: View {
    let bubble: BubbleItem
    /// Index for accessibility identifier generation
    var index: Int = 0
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header with colored icon
            HStack(spacing: 10) {
                // Icon with colored background
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(bubble.color.opacity(0.15))
                        .frame(width: 28, height: 28)
                    
                    Image(systemName: bubble.iconName)
                        .font(.system(size: 14))
                        .foregroundColor(bubble.color)
                }
                
                Text(bubble.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
            }
            
            Text(bubble.content)
                .font(.system(size: 12))
                .foregroundStyle(Color.white.opacity(0.6))
                .lineSpacing(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
        // ACCESSIBILITY: Indexed bubble identifier for tap testing
        .accessibilityIdentifier(AccessibilityIdentifiers.bubble(at: index))
        // Hover effect for interactivity
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================

#Preview("Conversation View") {
    ConversationView()
        .environmentObject(AppState())
        .frame(width: 900, height: 600)
}

#Preview("Message Bubble - User") {
    MessageBubbleView(message: ConversationMessage(role: .user, content: "Hello, how can you help me today?"))
        .padding()
}

#Preview("Message Bubble - Assistant") {
    MessageBubbleView(message: ConversationMessage(role: .assistant, content: "I'd be happy to help! What would you like to know?"))
        .padding()
}
