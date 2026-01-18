// ============================================================================
// ConversationState.swift - Conversation State Machine
// ============================================================================
//
// TECHNICAL: Defines the conversation state machine with valid states and
// transitions. This ensures the conversation flow is always in a valid state
// and prevents impossible transitions (e.g., can't go from idle to speaking).
//
// PRODUCT CONTEXT: Conversations have a natural flow: idle → listening → 
// processing → speaking → back to listening. This state machine enforces
// that flow and makes the system predictable and debuggable.
//
// WHY A STATE MACHINE: Without explicit states:
// - Hard to debug ("why isn't it responding?")
// - Race conditions (user speaks while AI speaks)
// - Unclear UI (what should we show?)
// - Unpredictable behavior (what happens if X during Y?)
//
// BECAUSE: State machines make complex systems simple by:
// - Explicit states (always know where we are)
// - Explicit transitions (always know how we got here)
// - Invalid transitions rejected (prevents bugs)
// - Easy to visualize and reason about
//
// STATE DIAGRAM:
// ```
//                    ┌─────────┐
//                    │  idle   │ (initial state)
//                    └────┬────┘
//                         │ startListening()
//                         ↓
//                  ┌──────────────┐
//            ┌────→│  listening   │←────┐
//            │     └──────┬───────┘     │
//            │            │             │
//            │            │ userDoneSpeaking()
//            │            ↓             │
//            │     ┌─────────────┐     │
//            │     │ processing  │     │
//            │     └──────┬──────┘     │
//            │            │            │
//            │            │ startSpeaking()
//            │            ↓            │
//            │     ┌─────────────┐    │
//            │     │  speaking   │    │
//            │     └──────┬──────┘    │
//            │            │           │
//            │            │ finishSpeaking()
//            │            └───────────┘
//            │
//            │ userInterrupted()
//            │     ┌──────────────┐
//            └─────│ interrupted  │
//                  └──────┬───────┘
//                         │ resumeListening()
//                         ↓
//                  (back to listening)
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.4 (implied from checklist)
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 2.4
// - State transitions from Accountability app patterns
//
// ============================================================================

import Foundation

// ============================================================================
// MARK: - ConversationState
// ============================================================================
/// Represents the current state of the conversation.
///
/// TECHNICAL: This enum defines all possible conversation states.
/// Each state has a clear meaning and purpose.
///
/// PRODUCT: These states map directly to user-visible behavior:
/// - idle: Nothing happening, waiting for user to start
/// - listening: Microphone active, transcribing user speech
/// - processing: User done speaking, AI generating response
/// - speaking: AI playing response audio
/// - interrupted: User interrupted AI, preparing to listen again
///
/// DATE: 2026-01-18
public enum ConversationState: String, Codable, CaseIterable {
    
    /// No conversation active, waiting for user to start.
    ///
    /// TECHNICAL: Initial state. No audio capture, no processing.
    /// Transitions to: listening (via startListening)
    ///
    /// PRODUCT: UI shows "Press to start" or similar.
    /// Microphone is off, AI is idle.
    case idle
    
    /// Actively listening to user speech.
    ///
    /// TECHNICAL: Audio capture active, speech recognition running.
    /// Transcription being displayed in real-time.
    /// Transitions to: processing (via userDoneSpeaking)
    ///
    /// PRODUCT: UI shows "Listening..." with waveform.
    /// User sees their speech transcribed as they speak.
    case listening
    
    /// User done speaking, AI generating response.
    ///
    /// TECHNICAL: Timers fired, LLM generating, TTS generating.
    /// No audio capture (user is silent).
    /// Transitions to: speaking (via startSpeaking), listening (via userResumedSpeaking)
    ///
    /// PRODUCT: UI shows "Thinking..." or loading indicator.
    /// Brief state (usually < 1s with speculative processing).
    case processing
    
    /// AI playing response audio.
    ///
    /// TECHNICAL: Audio playback active, no capture.
    /// Can be interrupted by user speech.
    /// Transitions to: listening (via finishSpeaking), interrupted (via userInterrupted)
    ///
    /// PRODUCT: UI shows "Speaking..." with AI avatar animation.
    /// User hears AI response through speakers.
    case speaking
    
    /// User interrupted AI mid-response.
    ///
    /// TECHNICAL: Audio playback stopped, caches cleared.
    /// Brief transitional state before returning to listening.
    /// Transitions to: listening (via resumeListening)
    ///
    /// PRODUCT: UI briefly shows "Interrupted" then returns to listening.
    /// Feels instant to user (< 100ms).
    case interrupted
}

// ============================================================================
// MARK: - ConversationStateError
// ============================================================================
/// Errors that can occur during state transitions.
///
/// TECHNICAL: Thrown when attempting invalid state transitions.
/// Helps catch bugs during development.
public enum ConversationStateError: Error, LocalizedError {
    
    /// Attempted an invalid state transition.
    ///
    /// TECHNICAL: The requested transition is not allowed from current state.
    /// Example: Can't go from idle to speaking (must go through listening/processing).
    case invalidTransition(from: ConversationState, to: ConversationState)
    
    /// Already in the target state.
    ///
    /// TECHNICAL: Attempted to transition to current state (no-op).
    /// Not necessarily an error, but logged for debugging.
    case alreadyInState(ConversationState)
    
    public var errorDescription: String? {
        switch self {
        case .invalidTransition(let from, let to):
            return "Invalid conversation state transition: \(from.rawValue) → \(to.rawValue)"
        case .alreadyInState(let state):
            return "Already in conversation state: \(state.rawValue)"
        }
    }
}

// ============================================================================
// MARK: - ConversationStateMachine
// ============================================================================
/// Manages conversation state transitions with validation.
///
/// TECHNICAL: Wraps ConversationState with transition validation logic.
/// Ensures only valid transitions are allowed, logs all changes.
///
/// PRODUCT: Provides a safe, predictable conversation flow.
/// Prevents bugs from invalid state combinations.
///
/// THREADING: @MainActor ensures state changes happen on main thread
/// for UI updates and consistency.
///
/// USAGE:
/// ```swift
/// let stateMachine = ConversationStateMachine()
/// try stateMachine.transition(to: .listening)  // OK
/// try stateMachine.transition(to: .speaking)   // Error: must process first
/// ```
///
/// DATE: 2026-01-18
@MainActor
public final class ConversationStateMachine: ObservableObject {
    
    // ========================================================================
    // MARK: - Published State
    // ========================================================================
    
    /// Current conversation state.
    ///
    /// TECHNICAL: Published so UI and other components can observe.
    /// Changes trigger view updates automatically.
    ///
    /// PRODUCT: UI binds to this to show appropriate indicators
    /// (listening, thinking, speaking, etc.).
    @Published public private(set) var currentState: ConversationState = .idle
    
    /// History of state transitions for debugging.
    ///
    /// TECHNICAL: Stores last N transitions with timestamps.
    /// Useful for debugging conversation flow issues.
    ///
    /// PRODUCT: Not user-visible, but helps diagnose issues.
    @Published public private(set) var stateHistory: [(state: ConversationState, timestamp: Date)] = []
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// Maximum number of state transitions to keep in history.
    ///
    /// TECHNICAL: Prevents unbounded memory growth.
    /// 50 transitions is enough for debugging without being excessive.
    public var maxHistorySize: Int = 50
    
    /// Whether to throw errors on invalid transitions.
    ///
    /// TECHNICAL: If false, invalid transitions are logged but not thrown.
    /// Useful for production where we want graceful degradation.
    ///
    /// PRODUCT: In development, we want to catch bugs (throw).
    /// In production, we want to continue (log and ignore).
    public var throwOnInvalidTransition: Bool = true
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize the state machine.
    ///
    /// TECHNICAL: Starts in .idle state with empty history.
    ///
    /// - Parameter initialState: Starting state (default: .idle)
    public init(initialState: ConversationState = .idle) {
        self.currentState = initialState
        self.stateHistory = [(initialState, Date())]
        
        Log.app("[ConversationStateMachine] Initialized in state: \(initialState.rawValue)")
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Transition to a new state with validation.
    ///
    /// TECHNICAL: Validates the transition is allowed, updates state,
    /// adds to history, and logs the change.
    ///
    /// PRODUCT: Ensures conversation flow is always valid.
    ///
    /// - Parameter newState: Target state
    /// - Throws: ConversationStateError if transition is invalid
    public func transition(to newState: ConversationState) throws {
        // Check if already in target state
        guard newState != currentState else {
            let error = ConversationStateError.alreadyInState(newState)
            Log.app("[ConversationStateMachine] \(error.localizedDescription)")
            if throwOnInvalidTransition {
                throw error
            }
            return
        }
        
        // Validate transition
        guard isValidTransition(from: currentState, to: newState) else {
            let error = ConversationStateError.invalidTransition(from: currentState, to: newState)
            Log.app("[ConversationStateMachine] ❌ \(error.localizedDescription)")
            if throwOnInvalidTransition {
                throw error
            }
            return
        }
        
        // Perform transition
        let oldState = currentState
        currentState = newState
        
        // Add to history
        stateHistory.append((newState, Date()))
        if stateHistory.count > maxHistorySize {
            stateHistory.removeFirst()
        }
        
        Log.app("[ConversationStateMachine] State: \(oldState.rawValue) → \(newState.rawValue)")
    }
    
    /// Check if a transition is valid.
    ///
    /// TECHNICAL: Defines the valid state transition rules.
    /// This is the core of the state machine logic.
    ///
    /// - Parameters:
    ///   - from: Current state
    ///   - to: Target state
    /// - Returns: True if transition is allowed
    public func isValidTransition(from: ConversationState, to: ConversationState) -> Bool {
        switch (from, to) {
        // From idle
        case (.idle, .listening):
            return true  // Start conversation
            
        // From listening
        case (.listening, .processing):
            return true  // User stopped speaking
        case (.listening, .idle):
            return true  // Cancel/stop conversation
            
        // From processing
        case (.processing, .speaking):
            return true  // AI starts speaking
        case (.processing, .listening):
            return true  // User resumed speaking (before AI started)
        case (.processing, .idle):
            return true  // Cancel/stop conversation
            
        // From speaking
        case (.speaking, .listening):
            return true  // AI finished speaking, ready for user
        case (.speaking, .interrupted):
            return true  // User interrupted AI
        case (.speaking, .idle):
            return true  // End conversation after AI speaks
            
        // From interrupted
        case (.interrupted, .listening):
            return true  // Resume listening after interruption
        case (.interrupted, .idle):
            return true  // End conversation after interruption
            
        // All other transitions are invalid
        default:
            return false
        }
    }
    
    /// Reset to idle state.
    ///
    /// TECHNICAL: Forces state to idle without validation.
    /// Used for emergency reset or conversation end.
    ///
    /// PRODUCT: Allows clean conversation termination from any state.
    public func reset() {
        Log.app("[ConversationStateMachine] Resetting to idle")
        currentState = .idle
        stateHistory.append((.idle, Date()))
        if stateHistory.count > maxHistorySize {
            stateHistory.removeFirst()
        }
    }
    
    /// Get formatted state history for debugging.
    ///
    /// TECHNICAL: Returns human-readable string of recent transitions.
    ///
    /// - Parameter count: Number of recent transitions to include (default: 10)
    /// - Returns: Formatted string with timestamps and states
    public func formattedHistory(count: Int = 10) -> String {
        let recentHistory = stateHistory.suffix(count)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        
        return recentHistory.map { (state, timestamp) in
            let timeString = formatter.string(from: timestamp)
            return "[\(timeString)] \(state.rawValue)"
        }.joined(separator: "\n")
    }
}

// ============================================================================
// MARK: - Convenience Transition Methods
// ============================================================================
/// Extension providing semantic transition methods.
///
/// TECHNICAL: These methods wrap transition(to:) with semantic names.
/// Makes calling code more readable and self-documenting.
extension ConversationStateMachine {
    
    /// Start listening for user speech.
    public func startListening() throws {
        try transition(to: .listening)
    }
    
    /// User done speaking, start processing.
    public func startProcessing() throws {
        try transition(to: .processing)
    }
    
    /// AI starts speaking response.
    public func startSpeaking() throws {
        try transition(to: .speaking)
    }
    
    /// User interrupted AI.
    public func userInterrupted() throws {
        try transition(to: .interrupted)
    }
    
    /// Resume listening after interruption or AI finish.
    public func resumeListening() throws {
        try transition(to: .listening)
    }
    
    /// End conversation, return to idle.
    public func endConversation() {
        reset()
    }
}

// ============================================================================
// MARK: - State Queries
// ============================================================================
/// Extension providing state query methods.
///
/// TECHNICAL: Convenience methods for checking current state.
/// More readable than comparing currentState directly.
extension ConversationStateMachine {
    
    /// Whether conversation is active (not idle).
    public var isActive: Bool {
        return currentState != .idle
    }
    
    /// Whether currently listening to user.
    public var isListening: Bool {
        return currentState == .listening
    }
    
    /// Whether currently processing user input.
    public var isProcessing: Bool {
        return currentState == .processing
    }
    
    /// Whether AI is currently speaking.
    public var isSpeaking: Bool {
        return currentState == .speaking
    }
    
    /// Whether in interrupted state.
    public var isInterrupted: Bool {
        return currentState == .interrupted
    }
}
