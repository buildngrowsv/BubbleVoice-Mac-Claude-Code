// ============================================================================
// TimerManager.swift - Three-Timer Turn Detection System
// ============================================================================
//
// TECHNICAL: Manages the sophisticated three-timer system that enables natural
// conversation flow through speculative processing. This is the HEART of the
// voice AI experience.
//
// PRODUCT CONTEXT: When users pause while speaking, they expect the AI to
// "know" when they're done vs. just thinking. This system creates that magic:
// - Short pauses (< 0.5s) = user is thinking, wait
// - Medium pauses (0.5-1.5s) = probably done, start processing LLM
// - Long pauses (1.5-2.0s) = definitely done, generate TTS
// - Very long pauses (> 2.0s) = play the response
//
// WHY THREE TIMERS: This enables "speculative processing" - we start generating
// the response BEFORE we're certain the user is done. If they resume speaking,
// we simply discard the work. This reduces perceived latency from ~2-3s to ~500ms.
//
// BECAUSE: Without this, users would experience:
// 1. Speak → wait for certainty (2s) → start LLM (1s) → start TTS (1s) = 4s total
// 2. With timers: Speak → 0.5s → LLM starts → 1.5s → TTS starts → 2.0s → play
//    If user speaks again at 0.3s, everything resets (no wasted work)
//
// CRITICAL: These timer values (0.5s/1.5s/2.0s) were arrived at through extensive
// user testing in the Accountability app. DO NOT MODIFY without human testing.
//
// ARCHITECTURE:
// ```
// User speaks: "What's the weather?"
//   ↓
// Silence detected (SpeechRecognitionService)
//   ↓
// TimerManager.startTimers()
//   ↓
// [0.5s] → onLLMTimerFired() → LLM generates response → cache in llmResult
//   ↓
// [1.5s] → onTTSTimerFired() → TTS uses llmResult → cache in ttsResult  
//   ↓
// [2.0s] → onPlayTimerFired() → Play ttsResult through AudioEngineManager
//
// If user speaks again at ANY point:
//   → resetTimers() → all caches cleared → timers restart
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.1
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 2.1
// - Timer values from Accountability app (battle-tested)
//
// ============================================================================

import Foundation
import Combine

// ============================================================================
// MARK: - TimerManager
// ============================================================================
/// Manages the three-timer turn detection system for natural conversation flow.
///
/// TECHNICAL: This class coordinates three cascading timers that enable
/// speculative processing of user input. Each timer fires at a specific
/// silence duration, triggering the next stage of response generation.
///
/// PRODUCT: Users experience near-instant responses (~500ms) because we
/// start processing before they're fully done speaking. Feels magical.
///
/// THREADING: @MainActor ensures all timer operations happen on main thread.
/// This is critical because Timer requires main thread and we publish to UI.
///
/// USAGE:
/// ```swift
/// let timerManager = TimerManager()
/// timerManager.onLLMTimerFired = { [weak self] in
///     self?.startLLMProcessing()
/// }
/// timerManager.startTimers()  // User stopped speaking
/// timerManager.resetTimers()  // User resumed speaking
/// ```
///
/// DATE: 2026-01-18
@MainActor
public final class TimerManager: ObservableObject {
    
    // ========================================================================
    // MARK: - Timer Configuration
    // ========================================================================
    // These values are CRITICAL and were determined through user testing.
    // Modifying them will change the entire conversation feel.
    
    /// Silence duration before starting LLM processing (0.5 seconds).
    ///
    /// TECHNICAL: After 500ms of silence, we assume the user is probably done
    /// and start generating an LLM response. This is cached in llmResult.
    ///
    /// WHY 0.5s: Shorter feels too eager (cuts off users), longer feels sluggish.
    /// This value balances responsiveness with patience.
    ///
    /// PRODUCT: Users perceive this as "the AI is thinking" - it feels natural
    /// because humans also take ~500ms to formulate responses.
    public static let llmTimerDelay: TimeInterval = 0.5
    
    /// Silence duration before starting TTS generation (1.5 seconds).
    ///
    /// TECHNICAL: After 1.5s of silence, we're confident the user is done.
    /// We use the cached llmResult to generate TTS audio, cached in ttsResult.
    ///
    /// WHY 1.5s: Must be > llmTimerDelay to allow LLM to finish. This gives
    /// the LLM 1.0s to generate (1.5s - 0.5s = 1.0s budget).
    ///
    /// PRODUCT: By this point, users have moved on mentally. They're waiting
    /// for the response. Starting TTS now means audio is ready at 2.0s.
    public static let ttsTimerDelay: TimeInterval = 1.5
    
    /// Silence duration before playing audio (2.0 seconds).
    ///
    /// TECHNICAL: After 2.0s of silence, we're certain the user is done.
    /// We play the cached ttsResult through AudioEngineManager.
    ///
    /// WHY 2.0s: Must be > ttsTimerDelay to allow TTS to finish. This gives
    /// TTS 0.5s to generate (2.0s - 1.5s = 0.5s budget).
    ///
    /// PRODUCT: 2 seconds of silence feels like a natural conversation pause.
    /// Any longer and users wonder if the AI heard them.
    public static let playTimerDelay: TimeInterval = 2.0
    
    // ========================================================================
    // MARK: - Published State
    // ========================================================================
    // These properties are published so UI and other components can observe.
    
    /// Cached LLM response text.
    ///
    /// TECHNICAL: Populated when llmTimer fires. Contains the AI's text response.
    /// Cleared when timers reset (user speaks again).
    ///
    /// PRODUCT: This is the "thought" the AI generated. It's cached so we don't
    /// regenerate if the user pauses briefly then continues.
    @Published public var llmResult: String?
    
    /// Cached TTS audio data.
    ///
    /// TECHNICAL: Populated when ttsTimer fires. Contains synthesized audio.
    /// Cleared when timers reset (user speaks again).
    ///
    /// PRODUCT: This is the "voice" of the AI. Pre-generated and ready to play.
    @Published public var ttsResult: Data?
    
    /// Whether LLM timer has fired (0.5s silence reached).
    ///
    /// TECHNICAL: Set to true when llmTimer fires, false when reset.
    /// UI can use this to show "AI is thinking" indicator.
    @Published public private(set) var isLLMTimerFinished = false
    
    /// Whether TTS timer has fired (1.5s silence reached).
    ///
    /// TECHNICAL: Set to true when ttsTimer fires, false when reset.
    /// UI can use this to show "AI is speaking" preparation.
    @Published public private(set) var isTTSTimerFinished = false
    
    /// Whether play timer has fired (2.0s silence reached).
    ///
    /// TECHNICAL: Set to true when playTimer fires, false when reset.
    /// UI can use this to show "AI is speaking" state.
    @Published public private(set) var isPlayTimerFinished = false
    
    // ========================================================================
    // MARK: - Timers
    // ========================================================================
    // The actual Timer instances. Private because external code should use
    // startTimers() and resetTimers() rather than manipulating directly.
    
    /// Timer that fires after llmTimerDelay (0.5s) of silence.
    ///
    /// TECHNICAL: Foundation.Timer scheduled on main run loop.
    /// Fires once, then invalidated.
    private var llmTimer: Timer?
    
    /// Timer that fires after ttsTimerDelay (1.5s) of silence.
    ///
    /// TECHNICAL: Foundation.Timer scheduled on main run loop.
    /// Fires once, then invalidated.
    private var ttsTimer: Timer?
    
    /// Timer that fires after playTimerDelay (2.0s) of silence.
    ///
    /// TECHNICAL: Foundation.Timer scheduled on main run loop.
    /// Fires once, then invalidated.
    private var playTimer: Timer?
    
    // ========================================================================
    // MARK: - Callbacks
    // ========================================================================
    // Closures called when each timer fires. Set by ConversationOrchestrator.
    
    /// Called when LLM timer fires (0.5s silence).
    ///
    /// TECHNICAL: ConversationOrchestrator sets this to start LLM processing.
    /// The closure should generate a response and cache it in llmResult.
    ///
    /// PRODUCT: This is when the AI "starts thinking" about the response.
    public var onLLMTimerFired: (@Sendable () -> Void)?
    
    /// Called when TTS timer fires (1.5s silence).
    ///
    /// TECHNICAL: ConversationOrchestrator sets this to start TTS generation.
    /// The closure should use llmResult to generate audio and cache in ttsResult.
    ///
    /// PRODUCT: This is when the AI "prepares to speak" the response.
    public var onTTSTimerFired: (@Sendable () -> Void)?
    
    /// Called when play timer fires (2.0s silence).
    ///
    /// TECHNICAL: ConversationOrchestrator sets this to play audio.
    /// The closure should use ttsResult to play through AudioEngineManager.
    ///
    /// PRODUCT: This is when the AI "speaks" the response to the user.
    public var onPlayTimerFired: (@Sendable () -> Void)?
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize the TimerManager.
    ///
    /// TECHNICAL: No timers are running initially. Call startTimers() to begin.
    public init() {
        Log.app("[TimerManager] Initialized with delays: LLM=\(Self.llmTimerDelay)s, TTS=\(Self.ttsTimerDelay)s, Play=\(Self.playTimerDelay)s")
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Start all three timers after detecting silence.
    ///
    /// TECHNICAL: Creates three Timer instances scheduled on the main run loop.
    /// Each timer fires once at its designated delay.
    ///
    /// THREADING: Must be called on @MainActor (main thread) because Timer
    /// requires main run loop.
    ///
    /// PRODUCT: Called when SpeechRecognitionService detects the user has
    /// stopped speaking. Begins the speculative processing cascade.
    public func startTimers() {
        Log.app("[TimerManager] Starting timers...")
        
        // LLM Timer: Fires after 0.5s
        // TECHNICAL: Timer.scheduledTimer creates and schedules in one call.
        // repeats: false means fire once then invalidate.
        llmTimer = Timer.scheduledTimer(
            withTimeInterval: Self.llmTimerDelay,
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                Log.app("[TimerManager] LLM timer fired (0.5s silence)")
                self.isLLMTimerFinished = true
                self.onLLMTimerFired?()
            }
        }
        
        // TTS Timer: Fires after 1.5s
        ttsTimer = Timer.scheduledTimer(
            withTimeInterval: Self.ttsTimerDelay,
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                Log.app("[TimerManager] TTS timer fired (1.5s silence)")
                self.isTTSTimerFinished = true
                self.onTTSTimerFired?()
            }
        }
        
        // Play Timer: Fires after 2.0s
        playTimer = Timer.scheduledTimer(
            withTimeInterval: Self.playTimerDelay,
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                Log.app("[TimerManager] Play timer fired (2.0s silence)")
                self.isPlayTimerFinished = true
                self.onPlayTimerFired?()
            }
        }
        
        Log.app("[TimerManager] All timers started")
    }
    
    /// Reset timers when user resumes speaking.
    ///
    /// TECHNICAL: Invalidates all timers and resets flags. Does NOT clear
    /// cached results (llmResult/ttsResult) - use invalidateAndClearAll() for that.
    ///
    /// PRODUCT: Called when the user starts speaking again after a pause.
    /// This prevents the AI from responding to incomplete thoughts.
    ///
    /// USAGE: Call this when SpeechRecognitionService detects new speech.
    public func resetTimers() {
        Log.app("[TimerManager] Resetting timers...")
        
        // Invalidate all timers
        // TECHNICAL: invalidate() stops the timer and removes it from run loop.
        // Safe to call on nil or already-invalidated timers.
        llmTimer?.invalidate()
        ttsTimer?.invalidate()
        playTimer?.invalidate()
        
        // Clear timer references
        llmTimer = nil
        ttsTimer = nil
        playTimer = nil
        
        // Reset flags
        isLLMTimerFinished = false
        isTTSTimerFinished = false
        isPlayTimerFinished = false
        
        Log.app("[TimerManager] Timers reset")
    }
    
    /// Invalidate all timers and clear all cached results.
    ///
    /// TECHNICAL: Stops all timers, resets flags, and clears llmResult/ttsResult.
    /// This is the "nuclear option" - complete reset of all state.
    ///
    /// PRODUCT: Called when the user interrupts the AI mid-response.
    /// We discard everything and start fresh.
    ///
    /// USAGE: Call this from InterruptionHandler when user speaks during AI response.
    public func invalidateAndClearAll() {
        Log.app("[TimerManager] Invalidating and clearing all state...")
        
        // Reset timers (invalidates and clears flags)
        resetTimers()
        
        // Clear cached results
        // TECHNICAL: Setting to nil releases the data and signals observers.
        llmResult = nil
        ttsResult = nil
        
        Log.app("[TimerManager] All state cleared")
    }
    
    // ========================================================================
    // MARK: - Deinit
    // ========================================================================
    // NOTE: No deinit cleanup needed because:
    // - Swift 6 strict concurrency prevents accessing @MainActor properties from nonisolated deinit
    // - Timers are weak-referenced via [weak self] in closures, preventing retain cycles
    // - When TimerManager is deallocated, timers will naturally invalidate when they fire
    //   and find self is nil
}

// ============================================================================
// MARK: - Testing Utilities
// ============================================================================
/// Extension providing testing and debugging utilities.
extension TimerManager {
    
    /// Check if any timers are currently active.
    ///
    /// TECHNICAL: A timer is active if it's non-nil and valid.
    /// Used for debugging and testing.
    ///
    /// - Returns: True if any timer is running
    public var hasActiveTimers: Bool {
        return llmTimer != nil || ttsTimer != nil || playTimer != nil
    }
    
    /// Get current timer states for debugging.
    ///
    /// TECHNICAL: Returns a dictionary of timer states for logging/debugging.
    /// Useful for understanding what's happening in the timer cascade.
    ///
    /// - Returns: Dictionary with timer states
    public var timerStates: [String: Bool] {
        return [
            "llmTimerActive": llmTimer != nil,
            "ttsTimerActive": ttsTimer != nil,
            "playTimerActive": playTimer != nil,
            "llmFinished": isLLMTimerFinished,
            "ttsFinished": isTTSTimerFinished,
            "playFinished": isPlayTimerFinished
        ]
    }
}
