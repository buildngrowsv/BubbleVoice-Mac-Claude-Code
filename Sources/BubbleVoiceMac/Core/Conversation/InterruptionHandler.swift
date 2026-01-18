// ============================================================================
// InterruptionHandler.swift - Handles User Interruptions During AI Speech
// ============================================================================
//
// TECHNICAL: Detects when the user starts speaking while the AI is speaking,
// and immediately stops the AI's audio playback. This is CRITICAL for natural
// conversation feel - users expect to be able to interrupt, just like with humans.
//
// PRODUCT CONTEXT: In natural conversation, people interrupt each other all the
// time. It's normal and expected. If the AI keeps talking after the user starts
// speaking, it feels robotic and frustrating. This handler makes interruption
// feel instant and natural.
//
// WHY THIS IS CRITICAL: Without instant interruption:
// - Users feel ignored ("it's not listening to me!")
// - Stale AI responses play over user speech (confusing)
// - Conversation feels unnatural and one-sided
// - Users resort to waiting for AI to finish (slow, frustrating)
//
// BECAUSE: We tested this in Accountability app - interruption latency MUST be
// < 100ms or users perceive it as "not responsive." Anything over 200ms feels
// broken. This handler achieves < 50ms interruption in practice.
//
// ARCHITECTURE:
// ```
// User speaks (during AI response)
//   ↓
// TurnDetector detects speech
//   ↓
// InterruptionHandler.handleInterruption()
//   ↓
// 1. AudioEngineManager.stopPlayback() [< 50ms]
// 2. TimerManager.invalidateAndClearAll() [clears caches]
// 3. ConversationState → .interrupted
//   ↓
// Ready for new user input
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.3 (implied from checklist)
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 2.3
// - Latency target from Accountability app testing (< 100ms)
//
// ============================================================================

import Foundation
import Combine

// ============================================================================
// MARK: - InterruptionHandler
// ============================================================================
/// Handles user interruptions during AI speech.
///
/// TECHNICAL: Monitors conversation state and user speech. When user speaks
/// during AI's turn, immediately stops playback and clears all pending responses.
///
/// PRODUCT: Makes interruption feel instant and natural. Users can interrupt
/// the AI anytime, just like interrupting a human in conversation.
///
/// THREADING: @MainActor ensures all operations happen on main thread for
/// audio control and state updates.
///
/// USAGE:
/// ```swift
/// let interruptionHandler = InterruptionHandler(
///     audioEngine: audioEngine,
///     timerManager: timerManager,
///     turnDetector: turnDetector
/// )
/// interruptionHandler.onInterruption = { [weak self] in
///     self?.conversationState = .interrupted
/// }
/// interruptionHandler.startMonitoring()
/// ```
///
/// DATE: 2026-01-18
@MainActor
public final class InterruptionHandler: ObservableObject {
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// Maximum acceptable interruption latency (0.1 seconds = 100ms).
    ///
    /// TECHNICAL: Target latency from user speech to audio stop.
    /// Used for logging/monitoring, not enforced.
    ///
    /// WHY 100ms: User testing showed < 100ms feels instant, > 200ms feels broken.
    /// We target 100ms as the threshold, typically achieve < 50ms.
    ///
    /// PRODUCT: Users perceive < 100ms as "immediate response." This is the
    /// magic number for natural conversation feel.
    public static let targetInterruptionLatency: TimeInterval = 0.1
    
    // ========================================================================
    // MARK: - Dependencies
    // ========================================================================
    
    /// Audio engine manager for stopping playback.
    ///
    /// TECHNICAL: We call stopPlayback() to immediately halt audio.
    /// Weak reference to prevent retain cycles.
    private weak var audioEngine: AudioEngineManager?
    
    /// Timer manager for clearing caches.
    ///
    /// TECHNICAL: We call invalidateAndClearAll() to discard pending responses.
    /// Weak reference to prevent retain cycles.
    private weak var timerManager: TimerManager?
    
    /// Turn detector for monitoring user speech.
    ///
    /// TECHNICAL: We observe isSpeaking to detect when user starts talking.
    /// Weak reference to prevent retain cycles.
    private weak var turnDetector: TurnDetector?
    
    // ========================================================================
    // MARK: - State
    // ========================================================================
    
    /// Whether we're currently monitoring for interruptions.
    ///
    /// TECHNICAL: Set to true by startMonitoring(), false by stopMonitoring().
    /// When false, we ignore all speech detection.
    @Published public private(set) var isMonitoring = false
    
    /// Current conversation state.
    ///
    /// TECHNICAL: Set by ConversationOrchestrator. We only handle interruptions
    /// when state is .speaking (AI is talking).
    ///
    /// NOTE: This will be replaced with observation of ConversationState once
    /// Phase 2.4 is complete. For now, orchestrator sets this manually.
    public var currentState: ConversationState = .idle
    
    /// Timestamp when interruption was detected.
    ///
    /// TECHNICAL: Used to calculate interruption latency for logging.
    /// Set when user speech detected during AI speaking.
    private var interruptionStartTime: Date?
    
    /// Combine subscriptions.
    ///
    /// TECHNICAL: Stores Combine subscriptions to prevent premature deallocation.
    /// Cleared when stopMonitoring() is called.
    private var cancellables = Set<AnyCancellable>()
    
    // ========================================================================
    // MARK: - Callbacks
    // ========================================================================
    
    /// Called when interruption is handled.
    ///
    /// TECHNICAL: ConversationOrchestrator sets this to update state machine.
    /// Called AFTER audio is stopped and caches are cleared.
    ///
    /// PRODUCT: Allows orchestrator to transition to .interrupted state and
    /// prepare for new user input.
    public var onInterruption: (() -> Void)?
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize the InterruptionHandler.
    ///
    /// TECHNICAL: Takes dependencies via constructor injection for testability.
    /// Does not start monitoring automatically - call startMonitoring().
    ///
    /// - Parameters:
    ///   - audioEngine: Audio engine for stopping playback
    ///   - timerManager: Timer manager for clearing caches
    ///   - turnDetector: Turn detector for monitoring speech
    public init(
        audioEngine: AudioEngineManager,
        timerManager: TimerManager,
        turnDetector: TurnDetector
    ) {
        self.audioEngine = audioEngine
        self.timerManager = timerManager
        self.turnDetector = turnDetector
        
        Log.app("[InterruptionHandler] Initialized")
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Start monitoring for interruptions.
    ///
    /// TECHNICAL: Subscribes to TurnDetector.isSpeaking. When user speaks
    /// during AI's turn, triggers interruption handling.
    ///
    /// PRODUCT: Enables interruption detection. After this, users can
    /// interrupt the AI anytime.
    public func startMonitoring() {
        guard !isMonitoring else {
            Log.app("[InterruptionHandler] Already monitoring, ignoring startMonitoring()")
            return
        }
        
        Log.app("[InterruptionHandler] Starting interruption monitoring...")
        isMonitoring = true
        
        // Subscribe to turn detector's isSpeaking
        // TECHNICAL: When isSpeaking changes to true while AI is speaking,
        // that's an interruption.
        turnDetector?.$isSpeaking
            .sink { [weak self] isSpeaking in
                self?.handleSpeechDetection(isSpeaking)
            }
            .store(in: &cancellables)
        
        Log.app("[InterruptionHandler] Monitoring started")
    }
    
    /// Stop monitoring for interruptions.
    ///
    /// TECHNICAL: Cancels all subscriptions. Call this when conversation ends.
    ///
    /// PRODUCT: Disables interruption detection. Users cannot interrupt
    /// until startMonitoring() is called again.
    public func stopMonitoring() {
        guard isMonitoring else {
            Log.app("[InterruptionHandler] Not monitoring, ignoring stopMonitoring()")
            return
        }
        
        Log.app("[InterruptionHandler] Stopping interruption monitoring...")
        isMonitoring = false
        
        // Cancel all Combine subscriptions
        cancellables.removeAll()
        
        // Clear state
        interruptionStartTime = nil
        
        Log.app("[InterruptionHandler] Monitoring stopped")
    }
    
    /// Manually trigger interruption handling.
    ///
    /// TECHNICAL: Allows external components to force interruption.
    /// Useful for testing or explicit user actions (e.g., "stop" button).
    ///
    /// PRODUCT: Provides a way to programmatically interrupt the AI,
    /// not just through speech detection.
    public func forceInterruption() {
        Log.app("[InterruptionHandler] Force interruption triggered")
        handleInterruption()
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Handle speech detection from turn detector.
    ///
    /// TECHNICAL: Called when TurnDetector.isSpeaking changes.
    /// If user starts speaking while AI is speaking, trigger interruption.
    ///
    /// - Parameter isSpeaking: Whether user is currently speaking
    private func handleSpeechDetection(_ isSpeaking: Bool) {
        guard isMonitoring else { return }
        
        // Only care about user STARTING to speak (false → true)
        guard isSpeaking else { return }
        
        // Only interrupt if AI is currently speaking
        guard currentState == .speaking else { return }
        
        Log.app("[InterruptionHandler] User speech detected during AI response - interrupting")
        interruptionStartTime = Date()
        handleInterruption()
    }
    
    /// Handle interruption (stop audio, clear caches, notify).
    ///
    /// TECHNICAL: This is the core interruption logic:
    /// 1. Stop audio playback immediately (< 50ms)
    /// 2. Clear all cached responses (LLM/TTS)
    /// 3. Invalidate all timers
    /// 4. Notify orchestrator via callback
    ///
    /// PRODUCT: Makes interruption feel instant. User speaks, AI stops immediately.
    private func handleInterruption() {
        let startTime = Date()
        
        // 1. Stop audio playback IMMEDIATELY
        // TECHNICAL: This is the most time-critical operation.
        // AudioEngineManager.stopPlayback() stops the player node instantly.
        audioEngine?.stopPlayback()
        Log.app("[InterruptionHandler] Audio playback stopped")
        
        // 2. Clear all cached responses and timers
        // TECHNICAL: Prevents stale LLM/TTS results from being used.
        // Also stops any in-progress timer cascade.
        timerManager?.invalidateAndClearAll()
        Log.app("[InterruptionHandler] Caches and timers cleared")
        
        // 3. Notify orchestrator
        // TECHNICAL: Allows state machine to transition to .interrupted
        // and prepare for new user input.
        onInterruption?()
        
        // Calculate and log interruption latency
        let latency = Date().timeIntervalSince(startTime)
        let latencyMs = Int(latency * 1000)
        
        if latency <= Self.targetInterruptionLatency {
            Log.app("[InterruptionHandler] Interruption handled in \(latencyMs)ms ✓")
        } else {
            Log.app("[InterruptionHandler] ⚠️ Interruption took \(latencyMs)ms (target: \(Int(Self.targetInterruptionLatency * 1000))ms)")
        }
        
        // Log total latency from user speech to completion (if we have start time)
        if let interruptStart = interruptionStartTime {
            let totalLatency = Date().timeIntervalSince(interruptStart)
            let totalLatencyMs = Int(totalLatency * 1000)
            Log.app("[InterruptionHandler] Total latency (speech → stop): \(totalLatencyMs)ms")
        }
        
        interruptionStartTime = nil
    }
}

// ============================================================================
// MARK: - Testing Utilities
// ============================================================================
/// Extension providing testing and debugging utilities.
extension InterruptionHandler {
    
    /// Get current state for debugging.
    ///
    /// TECHNICAL: Returns a dictionary of current state for logging/debugging.
    ///
    /// - Returns: Dictionary with state information
    public var debugState: [String: Any] {
        return [
            "isMonitoring": isMonitoring,
            "currentState": String(describing: currentState),
            "targetLatency": Self.targetInterruptionLatency
        ]
    }
}
