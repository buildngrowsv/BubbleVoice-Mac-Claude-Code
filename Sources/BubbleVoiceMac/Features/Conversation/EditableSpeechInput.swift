// ============================================================================
// EditableSpeechInput.swift - Editable Speech Transcription Input Field
// ============================================================================
//
// TECHNICAL: A SwiftUI view that displays real-time speech transcription and
// allows the user to edit the text before sending. This is the primary input
// mechanism for BubbleVoice - users speak, see their words appear, and can
// edit before submitting to the AI.
//
// PRODUCT CONTEXT: BubbleVoice is voice-first, but users need to:
// 1. See what they're saying in real-time (confidence in transcription)
// 2. Correct misheard words (speech recognition isn't perfect)
// 3. Refine their message before the AI processes it
// This view provides that capability while maintaining voice-first UX.
//
// WHY TextField + Binding: We use a standard TextField bound to a @State
// property because:
// 1. Native macOS text editing (selection, copy/paste, undo)
// 2. Full accessibility support (VoiceOver, keyboard nav)
// 3. Proper focus handling with FocusState
// 4. Consistent with macOS text input conventions
//
// ARCHITECTURE:
// ```
// SpeechRecognitionService ───► EditableSpeechInput ───► ConversationOrchestrator
//    (partialTranscript)         (text binding)            (onSend callback)
//
// ┌────────────────────────────────────────────────────────────────────────┐
// │                      EditableSpeechInput                               │
// │  ┌──────────────────────────────────────────────────────────────────┐ │
// │  │ [Waveform Indicator]                                              │ │
// │  │ ┌──────────────────────────────────────────────────────────────┐ │ │
// │  │ │  "How do I schedule meetings more efficiently?" [Edit Here] │ │ │
// │  │ └──────────────────────────────────────────────────────────────┘ │ │
// │  │                                              [Speak] [Send →]    │ │
// │  └──────────────────────────────────────────────────────────────────┘ │
// └────────────────────────────────────────────────────────────────────────┘
// ```
//
// THREADING: Standard SwiftUI view on MainActor. All state updates
// happen on main thread automatically.
//
// SPEC REFERENCE: TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 4.1.3
// PRD REFERENCE: PRD_BUBBLEVOICE_MAC.md Section 3.2.1 (Voice Input Flow)
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 1.3
//
// ============================================================================

import SwiftUI
import Combine

// ============================================================================
// MARK: - EditableSpeechInput
// ============================================================================
/// Editable text field for speech transcription with send functionality.
///
/// TECHNICAL: This view displays real-time speech transcription from
/// SpeechRecognitionService and allows the user to edit before sending.
/// Uses binding for two-way text synchronization.
///
/// PRODUCT CONTEXT: Users speak and see their words appear. They can:
/// - Watch real-time transcription
/// - Click to edit any word
/// - Press Enter or click Send to submit
/// - Press Escape to clear and start over
///
/// USAGE:
/// ```swift
/// @State private var inputText = ""
///
/// EditableSpeechInput(
///     text: $inputText,
///     isListening: speechService.isRecognizing,
///     placeholder: "Speak or type...",
///     onSend: { text in
///         // Process the user's message
///     }
/// )
/// ```
///
/// DATE: 2026-01-18
public struct EditableSpeechInput: View {

    // ========================================================================
    // MARK: - Bindings & State
    // ========================================================================

    /// The text content (bound to parent's state).
    /// TECHNICAL: Two-way binding allows both speech recognition updates
    /// and user edits to modify the same text.
    /// PRODUCT: This is the message that will be sent to the AI.
    @Binding public var text: String

    /// Whether speech recognition is currently active.
    /// TECHNICAL: Used to show visual indicator (pulsing microphone).
    /// This is a read-only value from SpeechRecognitionService.
    public var isListening: Bool

    /// Placeholder text when input is empty.
    /// PRODUCT: Guides users on what to do ("Speak or type your message...")
    public var placeholder: String

    /// Whether the input is in "partial" mode (text still being refined).
    /// TECHNICAL: When true, styling indicates text may change.
    /// Set to true while speech recognition is active with partial results.
    public var isPartial: Bool

    /// Callback when user submits the message.
    /// TECHNICAL: Called when user presses Enter or clicks Send.
    /// Receives the final text after any edits.
    public var onSend: ((String) -> Void)?

    /// Callback when user clicks the microphone button.
    /// TECHNICAL: Toggles speech recognition on/off.
    public var onMicrophoneTap: (() -> Void)?

    /// Focus state for the text field.
    /// TECHNICAL: Allows programmatic focus control.
    /// Used to auto-focus when user starts speaking.
    @FocusState private var isFocused: Bool

    /// Internal state for hover effects.
    @State private var isHoveringMic: Bool = false
    @State private var isHoveringSend: Bool = false

    // ========================================================================
    // MARK: - Configuration
    // ========================================================================

    /// Minimum height for the text field.
    /// TECHNICAL: Ensures comfortable tap target on macOS.
    private let minHeight: CGFloat = 36

    /// Maximum height before scrolling.
    /// TECHNICAL: Prevents the input from taking over the screen.
    private let maxHeight: CGFloat = 120

    /// Animation duration for state changes.
    private let animationDuration: Double = 0.2

    // ========================================================================
    // MARK: - Initialization
    // ========================================================================

    /// Initialize an EditableSpeechInput view.
    ///
    /// - Parameters:
    ///   - text: Binding to the text content
    ///   - isListening: Whether speech recognition is active
    ///   - isPartial: Whether text is partial (still being refined)
    ///   - placeholder: Placeholder text when empty
    ///   - onSend: Callback when message is submitted
    ///   - onMicrophoneTap: Callback when microphone button is tapped
    public init(
        text: Binding<String>,
        isListening: Bool = false,
        isPartial: Bool = false,
        placeholder: String = "Speak or type...",
        onSend: ((String) -> Void)? = nil,
        onMicrophoneTap: (() -> Void)? = nil
    ) {
        self._text = text
        self.isListening = isListening
        self.isPartial = isPartial
        self.placeholder = placeholder
        self.onSend = onSend
        self.onMicrophoneTap = onMicrophoneTap
    }

    // ========================================================================
    // MARK: - Body
    // ========================================================================

    public var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            // Microphone button
            microphoneButton

            // Text input area
            textInputArea

            // Send button
            sendButton
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(inputBackground)
        .onSubmit {
            // Handle Enter key
            handleSend()
        }
    }

    // ========================================================================
    // MARK: - Microphone Button
    // ========================================================================

    /// Microphone button to toggle speech recognition.
    ///
    /// TECHNICAL: Shows different states:
    /// - Default: Microphone icon
    /// - Listening: Animated/pulsing microphone
    /// - Hover: Highlighted
    ///
    /// PRODUCT: Provides visual feedback about listening state and
    /// clear affordance for starting/stopping voice input.
    @ViewBuilder
    private var microphoneButton: some View {
        Button(action: {
            onMicrophoneTap?()
        }) {
            ZStack {
                // Background circle
                Circle()
                    .fill(isListening ? Color.red.opacity(0.15) : Color.secondary.opacity(0.1))
                    .frame(width: 32, height: 32)

                // Pulsing ring when listening
                if isListening {
                    Circle()
                        .stroke(Color.red.opacity(0.3), lineWidth: 2)
                        .frame(width: 32, height: 32)
                        .scaleEffect(isListening ? 1.3 : 1.0)
                        .opacity(isListening ? 0 : 1)
                        .animation(
                            Animation.easeOut(duration: 1.0).repeatForever(autoreverses: false),
                            value: isListening
                        )
                }

                // Microphone icon
                Image(systemName: isListening ? "mic.fill" : "mic")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(isListening ? .red : .primary)
            }
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHoveringMic = hovering
        }
        .help(isListening ? "Stop listening" : "Start listening")
        .accessibilityLabel(isListening ? "Stop voice input" : "Start voice input")
    }

    // ========================================================================
    // MARK: - Text Input Area
    // ========================================================================

    /// The main text input area.
    ///
    /// TECHNICAL: Uses TextEditor for multi-line support with custom styling.
    /// Shows placeholder when empty and visual distinction for partial text.
    ///
    /// PRODUCT: This is where users see their speech transcribed and can
    /// make edits before sending.
    @ViewBuilder
    private var textInputArea: some View {
        ZStack(alignment: .topLeading) {
            // Placeholder text
            if text.isEmpty {
                Text(placeholder)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 8)
                    .allowsHitTesting(false)
            }

            // Text editor
            TextField("", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .padding(.horizontal, 4)
                .padding(.vertical, 8)
                .focused($isFocused)
                .foregroundColor(isPartial ? .secondary : .primary)
                .font(.body)
        }
        .frame(minHeight: minHeight, maxHeight: maxHeight)
    }

    // ========================================================================
    // MARK: - Send Button
    // ========================================================================

    /// Send button to submit the message.
    ///
    /// TECHNICAL: Enabled only when text is non-empty and not partial.
    /// Shows different states: disabled, hover, normal.
    ///
    /// PRODUCT: Clear call-to-action for submitting the message.
    /// Users can also press Enter as an alternative.
    @ViewBuilder
    private var sendButton: some View {
        let canSend = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isPartial

        Button(action: {
            handleSend()
        }) {
            ZStack {
                // Background
                Circle()
                    .fill(canSend ? Color.accentColor : Color.secondary.opacity(0.1))
                    .frame(width: 32, height: 32)

                // Arrow icon
                Image(systemName: "arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(canSend ? .white : .secondary)
            }
        }
        .buttonStyle(.plain)
        .disabled(!canSend)
        .onHover { hovering in
            isHoveringSend = hovering
        }
        .help("Send message (⏎)")
        .accessibilityLabel("Send message")
    }

    // ========================================================================
    // MARK: - Background
    // ========================================================================

    /// Background styling for the input container.
    ///
    /// TECHNICAL: Uses macOS-native materials for Liquid Glass aesthetic.
    /// Different border color when listening to provide visual feedback.
    @ViewBuilder
    private var inputBackground: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isListening ? Color.red.opacity(0.5) : Color.primary.opacity(0.1),
                        lineWidth: 1
                    )
            )
    }

    // ========================================================================
    // MARK: - Actions
    // ========================================================================

    /// Handle sending the message.
    ///
    /// TECHNICAL: Validates text, trims whitespace, calls callback, clears input.
    ///
    /// PRODUCT: Provides satisfying "send" experience with clean slate after.
    private func handleSend() {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedText.isEmpty else {
            Log.app("[EditableSpeechInput] Send attempted with empty text, ignoring")
            return
        }

        guard !isPartial else {
            Log.app("[EditableSpeechInput] Send attempted while partial, ignoring")
            return
        }

        Log.app("[EditableSpeechInput] Sending message: \"\(trimmedText.prefix(50))...\"")

        // Call the send callback
        onSend?(trimmedText)

        // Clear the input after sending
        text = ""

        // Keep focus for continuous conversation
        isFocused = true
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================
#if DEBUG
struct EditableSpeechInput_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            // Empty state
            EditableSpeechInput(
                text: .constant(""),
                isListening: false,
                placeholder: "Speak or type your message..."
            )

            // With text
            EditableSpeechInput(
                text: .constant("How do I schedule meetings more efficiently?"),
                isListening: false
            )

            // Listening state
            EditableSpeechInput(
                text: .constant("How do I schedule"),
                isListening: true,
                isPartial: true
            )

            // Long text
            EditableSpeechInput(
                text: .constant("This is a longer message that should wrap to multiple lines when it exceeds the width of the text field."),
                isListening: false
            )
        }
        .padding()
        .frame(width: 400)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}
#endif
