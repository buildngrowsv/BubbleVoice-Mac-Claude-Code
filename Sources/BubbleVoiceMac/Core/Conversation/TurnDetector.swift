// ============================================================================
// TurnDetector.swift - Detects User Turn Boundaries in Conversation
// ============================================================================
//
// TECHNICAL: Monitors speech recognition output to detect when the user has
// stopped speaking (silence) vs resumed speaking (new speech). This is the
// "glue" between SpeechRecognitionService and TimerManager.
//
// PRODUCT CONTEXT: In natural conversation, we need to know when it's the AI's
// "turn" to speak. This service watches the user's speech and decides:
// - "They're still talking" → keep listening
// - "They paused" → start timers (maybe they're done)
// - "They resumed" → reset timers (they weren't done)
//
// WHY THIS IS NEEDED: SpeechRecognitionService just gives us transcription.
// It doesn't tell us "the user is done speaking." TurnDetector adds that logic.
//
// BECAUSE: Without this, we'd either:
// 1. Respond too quickly (cutting off the user mid-thought)
// 2. Wait forever (awkward silence)
// 3. Require explicit "done" signal (unnatural, like push-to-talk)
//
// ARCHITECTURE:
// ```
// SpeechRecognitionService
//   ↓ (publishes partialTranscript/finalTranscript)
// TurnDetector (observes via Combine)
//   ↓ (calls timerManager.startTimers() or resetTimers())
// TimerManager
//   ↓ (fires callbacks at 0.5s/1.5s/2.0s)
// ConversationOrchestrator
// ```
//
// HOW IT WORKS:
// 1. Subscribe to SpeechRecognitionService.partialTranscript
// 2. When new transcript arrives → user is speaking → reset timers
// 3. When no new transcript for X seconds → user is silent → start timers
// 4. Use lastTranscriptTime to track "how long since last speech"
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.2 (implied from checklist)
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 2.2
// - Logic derived from Accountability app's turn detection
//
// ============================================================================

import Foundation
import Combine

// ============================================================================
// MARK: - TurnDetector
// ============================================================================
/// Detects turn boundaries by monitoring speech recognition output.
///
/// TECHNICAL: Observes SpeechRecognitionService transcripts and determines
/// when the user has stopped speaking (silence) vs resumed (new speech).
/// Coordinates with TimerManager to start/reset timers appropriately.
///
/// PRODUCT: Creates the "natural pause" feeling in conversation. Users don't
/// need to say "done" or press a button - the AI just knows when to respond.
///
/// THREADING: @MainActor ensures all operations happen on main thread for
/// UI updates and timer coordination.
///
/// USAGE:
/// ```swift
/// let turnDetector = TurnDetector(
///     speechRecognition: speechService,
///     timerManager: timerManager
/// )
/// turnDetector.startMonitoring()
/// ```
///
/// DATE: 2026-01-18
@MainActor
public final class TurnDetector: ObservableObject {
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// Minimum silence duration to consider user "done speaking" (0.3 seconds).
    ///
    /// TECHNICAL: After this duration of no new transcripts, we start timers.
    /// This is SHORTER than the LLM timer (0.5s) to give a buffer.
    ///
    /// WHY 0.3s: Shorter than this feels too eager (false positives on natural
    /// pauses). Longer delays the timer start unnecessarily.
    ///
    /// PRODUCT: Users naturally pause ~200-400ms between words when thinking.
    /// 300ms is the sweet spot where we detect "done" without false positives.
    ///
    /// CONFIGURABLE: Can be adjusted during human testing (Phase 2 checkpoint).
    public var silenceThreshold: TimeInterval = 0.3
    
    /// Minimum new transcript length to consider "resumed speaking" (1 character).
    ///
    /// TECHNICAL: If new transcript is shorter than this, ignore it (noise).
    /// Prevents false "resumed" detection from recognition artifacts.
    ///
    /// WHY 1 char: Even single letters like "I" or "a" indicate user is speaking.
    /// Setting higher might miss short interjections.
    ///
    /// PRODUCT: Users might say short things like "no" or "yes" - we need to catch those.
    public var minimumTranscriptLength: Int = 1
    
    // ========================================================================
    // MARK: - Dependencies
    // ========================================================================
    
    /// Speech recognition service to monitor.
    ///
    /// TECHNICAL: We observe its partialTranscript and finalTranscript publishers.
    /// Weak reference to prevent retain cycles.
    private weak var speechRecognition: SpeechRecognitionService?
    
    /// Timer manager to coordinate with.
    ///
    /// TECHNICAL: We call startTimers() on silence, resetTimers() on speech.
    /// Weak reference to prevent retain cycles.
    private weak var timerManager: TimerManager?
    
    // ========================================================================
    // MARK: - State
    // ========================================================================
    
    /// Whether we're currently monitoring for turn boundaries.
    ///
    /// TECHNICAL: Set to true by startMonitoring(), false by stopMonitoring().
    /// When false, we ignore all speech recognition updates.
    @Published public private(set) var isMonitoring = false
    
    /// Whether user is currently speaking.
    ///
    /// TECHNICAL: True when we've received recent transcripts, false after silence.
    /// Used by UI to show "listening" indicator.
    @Published public private(set) var isSpeaking = false
    
    /// Timestamp of last received transcript.
    ///
    /// TECHNICAL: Updated whenever partialTranscript or finalTranscript changes.
    /// Used to calculate silence duration.
    private var lastTranscriptTime: Date?
    
    /// Last transcript content we saw.
    ///
    /// TECHNICAL: Used to detect if transcript actually changed (not just re-published).
    /// Prevents false "resumed" detection on duplicate publishes.
    private var lastTranscriptContent: String = ""
    
    /// Timer that checks for silence periodically.
    ///
    /// TECHNICAL: Fires every 0.1s to check if silenceThreshold has been exceeded.
    /// More responsive than waiting for next transcript update.
    private var silenceCheckTimer: Timer?
    
    /// Combine subscriptions.
    ///
    /// TECHNICAL: Stores Combine subscriptions to prevent premature deallocation.
    /// Cleared when stopMonitoring() is called.
    private var cancellables = Set<AnyCancellable>()
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize the TurnDetector.
    ///
    /// TECHNICAL: Takes dependencies via constructor injection for testability.
    /// Does not start monitoring automatically - call startMonitoring().
    ///
    /// - Parameters:
    ///   - speechRecognition: Speech recognition service to monitor
    ///   - timerManager: Timer manager to coordinate with
    public init(
        speechRecognition: SpeechRecognitionService,
        timerManager: TimerManager
    ) {
        self.speechRecognition = speechRecognition
        self.timerManager = timerManager
        
        Log.app("[TurnDetector] Initialized with silenceThreshold=\(silenceThreshold)s")
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Start monitoring speech recognition for turn boundaries.
    ///
    /// TECHNICAL: Subscribes to SpeechRecognitionService publishers and starts
    /// the silence check timer. Call this when conversation begins.
    ///
    /// PRODUCT: Enables automatic turn detection. After this, the AI will
    /// respond when the user pauses naturally.
    public func startMonitoring() {
        guard !isMonitoring else {
            Log.app("[TurnDetector] Already monitoring, ignoring startMonitoring()")
            return
        }
        
        Log.app("[TurnDetector] Starting turn detection monitoring...")
        isMonitoring = true
        
        // Subscribe to partial transcripts (real-time updates)
        // TECHNICAL: $partialTranscript is the Combine publisher for the @Published property.
        // This publishes as user speaks, before they're done.
        // This is our primary signal for "user is speaking."
        speechRecognition?.$partialTranscript
            .sink { [weak self] transcript in
                self?.handleNewTranscript(transcript)
            }
            .store(in: &cancellables)
        
        // Subscribe to final transcripts (confirmed segments)
        // TECHNICAL: $finalTranscript is the Combine publisher for the @Published property.
        // This publishes when recognition is confident.
        // Also indicates user is speaking (or just finished).
        speechRecognition?.$finalTranscript
            .sink { [weak self] transcript in
                self?.handleNewTranscript(transcript)
            }
            .store(in: &cancellables)
        
        // Start silence check timer
        // TECHNICAL: Checks every 100ms if silence threshold exceeded.
        // Fires more frequently than threshold for responsive detection.
        startSilenceCheckTimer()
        
        Log.app("[TurnDetector] Monitoring started")
    }
    
    /// Stop monitoring speech recognition.
    ///
    /// TECHNICAL: Cancels all subscriptions and stops silence timer.
    /// Call this when conversation ends or is paused.
    ///
    /// PRODUCT: Disables automatic turn detection. AI will not respond
    /// to speech until startMonitoring() is called again.
    public func stopMonitoring() {
        guard isMonitoring else {
            Log.app("[TurnDetector] Not monitoring, ignoring stopMonitoring()")
            return
        }
        
        Log.app("[TurnDetector] Stopping turn detection monitoring...")
        isMonitoring = false
        isSpeaking = false
        
        // Cancel all Combine subscriptions
        cancellables.removeAll()
        
        // Stop silence check timer
        silenceCheckTimer?.invalidate()
        silenceCheckTimer = nil
        
        // Clear state
        lastTranscriptTime = nil
        lastTranscriptContent = ""
        
        Log.app("[TurnDetector] Monitoring stopped")
    }
    
    /// Force trigger "user is speaking" state.
    ///
    /// TECHNICAL: Manually sets isSpeaking and resets timers.
    /// Used by InterruptionHandler when user speaks during AI response.
    ///
    /// PRODUCT: Allows external components to signal "user started speaking"
    /// even if we haven't received transcripts yet (low latency interruption).
    public func forceUserSpeaking() {
        Log.app("[TurnDetector] Force user speaking state")
        handleUserResumedSpeaking()
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Handle new transcript from speech recognition.
    ///
    /// TECHNICAL: Called when partialTranscript or finalTranscript publishes.
    /// Determines if this is new speech (reset timers) or duplicate (ignore).
    ///
    /// - Parameter transcript: New transcript content
    private func handleNewTranscript(_ transcript: String) {
        guard isMonitoring else { return }
        
        // Check if transcript actually changed
        // TECHNICAL: Publishers might re-emit same value. We only care about changes.
        let trimmedTranscript = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedTranscript.count >= minimumTranscriptLength else {
            // Too short, likely noise or recognition artifact
            return
        }
        
        guard trimmedTranscript != lastTranscriptContent else {
            // Same transcript, not new speech
            return
        }
        
        // New speech detected
        Log.app("[TurnDetector] New transcript: '\(trimmedTranscript.prefix(50))...'")
        lastTranscriptContent = trimmedTranscript
        lastTranscriptTime = Date()
        
        // User is speaking (or just spoke)
        handleUserResumedSpeaking()
    }
    
    /// Handle user resumed speaking (reset timers).
    ///
    /// TECHNICAL: Sets isSpeaking = true and resets TimerManager.
    /// This cancels any in-progress timer cascade.
    private func handleUserResumedSpeaking() {
        if !isSpeaking {
            Log.app("[TurnDetector] User resumed speaking")
            isSpeaking = true
        }
        
        // Reset timers - user is still talking
        // TECHNICAL: This cancels LLM/TTS/Play timers if they were running.
        // Prevents AI from responding to incomplete thoughts.
        timerManager?.resetTimers()
    }
    
    /// Handle user stopped speaking (start timers).
    ///
    /// TECHNICAL: Sets isSpeaking = false and starts TimerManager.
    /// This begins the timer cascade (0.5s → 1.5s → 2.0s).
    private func handleUserStoppedSpeaking() {
        guard isSpeaking else { return }
        
        Log.app("[TurnDetector] User stopped speaking (silence detected)")
        isSpeaking = false
        
        // Start timers - user might be done
        // TECHNICAL: This starts the speculative processing cascade.
        // If user resumes within 0.5s, LLM won't have started yet (minimal waste).
        timerManager?.startTimers()
    }
    
    /// Start the periodic silence check timer.
    ///
    /// TECHNICAL: Creates a repeating timer that checks every 100ms if the
    /// silence threshold has been exceeded since last transcript.
    private func startSilenceCheckTimer() {
        // Stop existing timer if any
        silenceCheckTimer?.invalidate()
        
        // Create new timer (fires every 0.1s)
        // TECHNICAL: 100ms check interval provides responsive detection
        // while not being too CPU-intensive.
        silenceCheckTimer = Timer.scheduledTimer(
            withTimeInterval: 0.1,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in
                self?.checkForSilence()
            }
        }
    }
    
    /// Check if silence threshold has been exceeded.
    ///
    /// TECHNICAL: Called every 100ms by silenceCheckTimer. Compares current
    /// time to lastTranscriptTime to determine if user stopped speaking.
    private func checkForSilence() {
        guard isMonitoring, isSpeaking else { return }
        guard let lastTime = lastTranscriptTime else { return }
        
        // Calculate silence duration
        let silenceDuration = Date().timeIntervalSince(lastTime)
        
        // Check if threshold exceeded
        if silenceDuration >= silenceThreshold {
            // User has been silent long enough
            handleUserStoppedSpeaking()
        }
    }
}

// ============================================================================
// MARK: - Testing Utilities
// ============================================================================
/// Extension providing testing and debugging utilities.
extension TurnDetector {
    
    /// Get current state for debugging.
    ///
    /// TECHNICAL: Returns a dictionary of current state for logging/debugging.
    ///
    /// - Returns: Dictionary with state information
    public var debugState: [String: Any] {
        var state: [String: Any] = [
            "isMonitoring": isMonitoring,
            "isSpeaking": isSpeaking,
            "silenceThreshold": silenceThreshold,
            "lastTranscriptLength": lastTranscriptContent.count
        ]
        
        if let lastTime = lastTranscriptTime {
            state["timeSinceLastTranscript"] = Date().timeIntervalSince(lastTime)
        }
        
        return state
    }
}
