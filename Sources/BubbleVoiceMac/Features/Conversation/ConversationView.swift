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
    
    /// Message history.
    @State private var messages: [ConversationMessage] = []
    
    /// Active bubbles.
    @State private var bubbles: [BubbleItem] = []
    
    /// Whether to show bubbles panel.
    @State private var showBubbles: Bool = true
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    var body: some View {
        HStack(spacing: 0) {
            // Main conversation area
            mainConversationArea
            
            // Bubbles panel (collapsible)
            if showBubbles {
                bubblesPanel
            }
        }
        .background(backgroundGradient)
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
            // Message history
            messageList
            
            Divider()
            
            // Voice input area
            voiceInputArea
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Message List
    // -------------------------------------------------------------------------
    
    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(messages) { message in
                        MessageBubbleView(message: message)
                            .id(message.id)
                    }
                    
                    // Current streaming response
                    if isResponding && !currentResponse.isEmpty {
                        StreamingResponseView(text: currentResponse)
                            .id("streaming")
                    }
                }
                .padding()
            }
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
            if isListening {
                WaveformView(audioLevel: audioLevel, style: .wave, isActive: true)
                    .frame(height: 60)
                    .padding(.horizontal)
            }
            
            // Transcript display
            if !currentTranscript.isEmpty {
                Text(currentTranscript)
                    .font(.body)
                    .foregroundStyle(isListening ? .primary : .secondary)
                    .padding(.horizontal)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            // Control buttons
            HStack(spacing: 20) {
                // Main microphone button
                Button(action: toggleListening) {
                    ZStack {
                        Circle()
                            .fill(isListening ? Color.red : Color.accentColor)
                            .frame(width: 64, height: 64)
                        
                        Image(systemName: isListening ? "stop.fill" : "mic.fill")
                            .font(.title)
                            .foregroundColor(.white)
                    }
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.space, modifiers: [])
                
                // Send button (when we have transcript)
                if !currentTranscript.isEmpty && !isListening {
                    Button(action: sendMessage) {
                        ZStack {
                            Circle()
                                .fill(Color.accentColor)
                                .frame(width: 48, height: 48)
                            
                            Image(systemName: "arrow.up")
                                .font(.title2)
                                .foregroundColor(.white)
                        }
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.return, modifiers: [])
                }
            }
            .padding()
            
            // Status text
            Text(statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)
        }
        .background(.ultraThinMaterial)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Bubbles Panel
    // -------------------------------------------------------------------------
    
    private var bubblesPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Text("Bubbles")
                    .font(.headline)
                Spacer()
                Button(action: { showBubbles = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            .padding(.top)
            
            Divider()
            
            // Bubble list
            if bubbles.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.largeTitle)
                        .foregroundStyle(.tertiary)
                    Text("Bubbles will appear here")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Related thoughts, suggestions, and context")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(bubbles) { bubble in
                            BubbleCardView(bubble: bubble)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .frame(width: 280)
        .background(.ultraThinMaterial)
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Background
    // -------------------------------------------------------------------------
    
    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                Color(nsColor: .windowBackgroundColor),
                Color(nsColor: .windowBackgroundColor).opacity(0.95)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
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
struct MessageBubbleView: View {
    let message: ConversationMessage
    
    var body: some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(bubbleBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                
                Text(timeString)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            
            if message.role == .assistant {
                Spacer(minLength: 60)
            }
        }
    }
    
    private var bubbleBackground: some View {
        Group {
            if message.role == .user {
                Color.accentColor
            } else {
                Color(nsColor: .controlBackgroundColor)
            }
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
struct BubbleCardView: View {
    let bubble: BubbleItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: bubble.iconName)
                    .foregroundColor(bubble.color)
                Text(bubble.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            
            Text(bubble.content)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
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
