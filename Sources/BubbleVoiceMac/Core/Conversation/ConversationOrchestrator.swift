// ============================================================================
// ConversationOrchestrator.swift - Central Conversation Coordinator
// ============================================================================
//
// TECHNICAL: Orchestrates all conversation components (AudioEngine, Speech
// Recognition, TimerManager, TurnDetector, InterruptionHandler, StateMachine)
// into a cohesive conversation flow. This is the "conductor" that makes
// everything work together.
//
// PRODUCT CONTEXT: This is the brain of the voice AI. It coordinates:
// - Listening to user speech
// - Detecting when user is done speaking
// - Generating AI responses (LLM + TTS)
// - Playing responses
// - Handling interruptions
// - Managing conversation state
//
// WHY THIS IS NEEDED: Each component (AudioEngine, SpeechRecognition, etc.)
// is focused and single-purpose. The orchestrator connects them into a
// complete conversation system.
//
// BECAUSE: Without orchestration:
// - Components don't know about each other
// - No coordination of timing (when to start LLM?)
// - No error recovery (what if TTS fails?)
// - No state management (what state are we in?)
//
// ARCHITECTURE:
// ```
//                    ConversationOrchestrator
//                            │
//        ┌───────────────────┼───────────────────┐
//        │                   │                   │
//        ↓                   ↓                   ↓
//  AudioEngine        SpeechRecognition    TimerManager
//        │                   │                   │
//        └───────────────────┼───────────────────┘
//                            │
//        ┌───────────────────┼───────────────────┐
//        │                   │                   │
//        ↓                   ↓                   ↓
//  TurnDetector      InterruptionHandler  StateMachine
//
// Flow:
// 1. User speaks → AudioEngine captures → SpeechRecognition transcribes
// 2. TurnDetector detects silence → TimerManager starts timers
// 3. 0.5s → LLM generates response (cached)
// 4. 1.5s → TTS generates audio (cached)
// 5. 2.0s → AudioEngine plays audio
// 6. If user speaks during playback → InterruptionHandler stops audio
// 7. StateMachine tracks state throughout
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.2.5 (implied from checklist)
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 2.5
// - Orchestration pattern from Accountability app
//
// ============================================================================

import Foundation
import Combine
@preconcurrency import AVFoundation

// ============================================================================
// MARK: - ConversationOrchestrator
// ============================================================================
/// Orchestrates all conversation components into a cohesive system.
///
/// TECHNICAL: Central coordinator that wires together AudioEngine,
/// SpeechRecognition, TimerManager, TurnDetector, InterruptionHandler,
/// and StateMachine. Implements the main conversation loop.
///
/// PRODUCT: This is the "brain" of the voice AI. It makes all the
/// components work together to create natural conversation.
///
/// THREADING: @MainActor ensures all coordination happens on main thread
/// for consistency and UI updates.
///
/// USAGE:
/// ```swift
/// let orchestrator = ConversationOrchestrator()
/// orchestrator.startConversation()
/// // ... conversation happens ...
/// orchestrator.stopConversation()
/// ```
///
/// DATE: 2026-01-18
@MainActor
public final class ConversationOrchestrator: ObservableObject {
    
    // ========================================================================
    // MARK: - Components
    // ========================================================================
    
    /// Audio engine for capture and playback.
    ///
    /// TECHNICAL: Manages AVAudioEngine for microphone input and speaker output.
    /// Created and owned by orchestrator.
    public let audioEngine: AudioEngineManager
    
    /// Speech recognition service.
    ///
    /// TECHNICAL: Converts audio buffers to text transcription.
    /// Created and owned by orchestrator.
    public let speechRecognition: SpeechRecognitionService
    
    /// Timer manager for turn detection.
    ///
    /// TECHNICAL: Manages three-timer system (0.5s/1.5s/2.0s).
    /// Created and owned by orchestrator.
    public let timerManager: TimerManager
    
    /// Turn detector for silence/speech detection.
    ///
    /// TECHNICAL: Monitors speech recognition to detect turn boundaries.
    /// Created and owned by orchestrator.
    public let turnDetector: TurnDetector
    
    /// Interruption handler for user interruptions.
    ///
    /// TECHNICAL: Detects and handles user speech during AI response.
    /// Created and owned by orchestrator.
    public let interruptionHandler: InterruptionHandler
    
    /// Conversation state machine.
    ///
    /// TECHNICAL: Tracks and validates conversation state transitions.
    /// Created and owned by orchestrator.
    public let stateMachine: ConversationStateMachine
    
    // ========================================================================
    // MARK: - Published State
    // ========================================================================
    
    /// Whether conversation is currently active.
    ///
    /// TECHNICAL: True between startConversation() and stopConversation().
    /// Published for UI binding.
    @Published public private(set) var isActive = false
    
    /// Current user transcript (partial or final).
    ///
    /// TECHNICAL: Forwarded from SpeechRecognitionService for UI display.
    /// Published for UI binding.
    @Published public private(set) var currentTranscript = ""
    
    /// Current audio level (0.0-1.0).
    ///
    /// TECHNICAL: Forwarded from AudioEngineManager for waveform display.
    /// Published for UI binding.
    @Published public private(set) var audioLevel: Float = 0.0
    
    // ========================================================================
    // MARK: - Combine Subscriptions
    // ========================================================================
    
    /// Combine subscriptions storage.
    ///
    /// TECHNICAL: Stores subscriptions to prevent premature deallocation.
    /// Cleared when conversation stops.
    private var cancellables = Set<AnyCancellable>()
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize the orchestrator with all components.
    ///
    /// TECHNICAL: Creates all components and wires them together.
    /// Does not start conversation automatically - call startConversation().
    public init() {
        Log.app("[ConversationOrchestrator] Initializing...")
        
        // Create components
        // TECHNICAL: Order matters - some components depend on others.
        self.audioEngine = AudioEngineManager()
        self.speechRecognition = SpeechRecognitionService()
        self.timerManager = TimerManager()
        self.stateMachine = ConversationStateMachine()
        
        // TurnDetector depends on speechRecognition and timerManager
        self.turnDetector = TurnDetector(
            speechRecognition: speechRecognition,
            timerManager: timerManager
        )
        
        // InterruptionHandler depends on audioEngine, timerManager, turnDetector
        self.interruptionHandler = InterruptionHandler(
            audioEngine: audioEngine,
            timerManager: timerManager,
            turnDetector: turnDetector
        )
        
        // Wire up callbacks and subscriptions
        setupCallbacks()
        setupSubscriptions()
        
        Log.app("[ConversationOrchestrator] Initialized successfully")
    }
    
    // ========================================================================
    // MARK: - Public Methods
    // ========================================================================
    
    /// Start the conversation system.
    ///
    /// TECHNICAL: Initializes all components, starts audio capture,
    /// begins speech recognition, and transitions to listening state.
    ///
    /// PRODUCT: After this, the AI is actively listening and ready to respond.
    ///
    /// THROWS: Errors if audio or speech recognition fail to start.
    public func startConversation() async throws {
        guard !isActive else {
            Log.app("[ConversationOrchestrator] Already active, ignoring startConversation()")
            return
        }
        
        Log.app("[ConversationOrchestrator] Starting conversation...")
        
        // 1. Request speech recognition authorization
        // TECHNICAL: Must happen before starting recognition.
        // May prompt user for permission on first run.
        Log.app("[ConversationOrchestrator] Requesting speech recognition authorization...")
        let isAuthorized = await speechRecognition.requestAuthorization()
        guard isAuthorized else {
            Log.app("[ConversationOrchestrator] ❌ Speech recognition not authorized")
            throw SpeechRecognitionError.notAuthorized
        }
        Log.app("[ConversationOrchestrator] ✓ Speech recognition authorized")
        
        // 2. Start audio engine
        // TECHNICAL: Must happen before speech recognition (provides audio buffers).
        Log.app("[ConversationOrchestrator] Starting audio engine...")
        do {
            try audioEngine.start()
            Log.app("[ConversationOrchestrator] ✓ Audio engine started")
        } catch {
            Log.app("[ConversationOrchestrator] ❌ Failed to start audio engine: \(error)")
            throw error
        }
        
        // 3. Start audio capture
        // TECHNICAL: Begins capturing microphone input.
        Log.app("[ConversationOrchestrator] Starting audio capture...")
        do {
            try audioEngine.startCapture { [weak self] buffer, time in
                // Forward audio buffers to speech recognition
                // TECHNICAL: This is the audio pipeline: mic → engine → recognition
                // time parameter is available but not needed for speech recognition
                // NOTE: append() is @MainActor but called from audio thread.
                // This is intentional - SFSpeechAudioBufferRecognitionRequest.append is thread-safe.
                Task { @MainActor [weak self, buffer] in
                    self?.speechRecognition.append(buffer)
                }
            }
            Log.app("[ConversationOrchestrator] ✓ Audio capture started")
        } catch {
            Log.app("[ConversationOrchestrator] ❌ Failed to start audio capture: \(error)")
            audioEngine.stop()
            throw error
        }
        
        // 4. Start speech recognition
        // TECHNICAL: Begins processing audio buffers into text.
        Log.app("[ConversationOrchestrator] Starting speech recognition...")
        do {
            try await speechRecognition.startRecognition()
            Log.app("[ConversationOrchestrator] ✓ Speech recognition started")
        } catch {
            Log.app("[ConversationOrchestrator] ❌ Failed to start speech recognition: \(error)")
            audioEngine.stopCapture()
            audioEngine.stop()
            throw error
        }
        
        // 5. Start turn detection
        // TECHNICAL: Begins monitoring speech for silence/resumption.
        Log.app("[ConversationOrchestrator] Starting turn detection...")
        turnDetector.startMonitoring()
        Log.app("[ConversationOrchestrator] ✓ Turn detection started")
        
        // 6. Start interruption monitoring
        // TECHNICAL: Begins watching for user speech during AI responses.
        Log.app("[ConversationOrchestrator] Starting interruption monitoring...")
        interruptionHandler.startMonitoring()
        Log.app("[ConversationOrchestrator] ✓ Interruption monitoring started")
        
        // 7. Transition to listening state
        // TECHNICAL: State machine tracks that we're now listening.
        do {
            try stateMachine.startListening()
            Log.app("[ConversationOrchestrator] ✓ Transitioned to listening state")
        } catch {
            Log.app("[ConversationOrchestrator] ⚠️ State transition failed: \(error)")
            // Continue anyway - state machine errors are not fatal
        }
        
        // Mark as active
        isActive = true
        
        Log.app("[ConversationOrchestrator] ✅ Conversation started successfully")
    }
    
    /// Stop the conversation system.
    ///
    /// TECHNICAL: Stops all components, cleans up resources,
    /// and transitions to idle state.
    ///
    /// PRODUCT: After this, the AI stops listening and responding.
    public func stopConversation() {
        guard isActive else {
            Log.app("[ConversationOrchestrator] Not active, ignoring stopConversation()")
            return
        }
        
        Log.app("[ConversationOrchestrator] Stopping conversation...")
        
        // Stop monitoring
        interruptionHandler.stopMonitoring()
        turnDetector.stopMonitoring()
        
        // Stop audio and recognition
        speechRecognition.stopRecognition()
        audioEngine.stopCapture()
        audioEngine.stopPlayback()
        audioEngine.stop()
        
        // Clear timers
        timerManager.invalidateAndClearAll()
        
        // Reset state machine
        stateMachine.reset()
        
        // Mark as inactive
        isActive = false
        
        Log.app("[ConversationOrchestrator] ✅ Conversation stopped")
    }
    
    // ========================================================================
    // MARK: - Private Setup Methods
    // ========================================================================
    
    /// Set up callbacks between components.
    ///
    /// TECHNICAL: Wires component callbacks to orchestrator methods.
    /// This is where the coordination logic lives.
    private func setupCallbacks() {
        // Timer callbacks
        // TECHNICAL: When timers fire, we trigger LLM/TTS/playback.
        timerManager.onLLMTimerFired = { [weak self] in
            Task { @MainActor in
                self?.handleLLMTimerFired()
            }
        }
        
        timerManager.onTTSTimerFired = { [weak self] in
            Task { @MainActor in
                self?.handleTTSTimerFired()
            }
        }
        
        timerManager.onPlayTimerFired = { [weak self] in
            Task { @MainActor in
                self?.handlePlayTimerFired()
            }
        }
        
        // Interruption callback
        // TECHNICAL: When user interrupts, we transition state and resume listening.
        interruptionHandler.onInterruption = { [weak self] in
            Task { @MainActor in
                self?.handleInterruption()
            }
        }
    }
    
    /// Set up Combine subscriptions for state forwarding.
    ///
    /// TECHNICAL: Forwards component state to orchestrator's published properties.
    /// This allows UI to bind to orchestrator instead of individual components.
    private func setupSubscriptions() {
        // Forward speech recognition transcript
        // TECHNICAL: Combines partial and final transcripts into one stream.
        Publishers.Merge(
            speechRecognition.$partialTranscript,
            speechRecognition.$finalTranscript
        )
        .sink { [weak self] transcript in
            self?.currentTranscript = transcript
        }
        .store(in: &cancellables)
        
        // Forward audio level
        // TECHNICAL: For waveform visualization in UI.
        audioEngine.$audioLevel
            .sink { [weak self] level in
                self?.audioLevel = level
            }
            .store(in: &cancellables)
        
        // Monitor turn detector state changes
        // TECHNICAL: When user stops/resumes speaking, update conversation state.
        turnDetector.$isSpeaking
            .sink { [weak self] isSpeaking in
                self?.handleSpeakingStateChange(isSpeaking)
            }
            .store(in: &cancellables)
    }
    
    // ========================================================================
    // MARK: - Event Handlers
    // ========================================================================
    
    /// Handle LLM timer fired (0.5s silence).
    ///
    /// TECHNICAL: User has been silent for 0.5s. Start generating LLM response.
    /// This is speculative - user might resume speaking.
    ///
    /// PRODUCT: AI starts "thinking" about response. If user resumes,
    /// we'll discard this work (minimal waste).
    private func handleLLMTimerFired() {
        Log.app("[ConversationOrchestrator] LLM timer fired - generating response...")
        
        // Transition to processing state
        do {
            try stateMachine.startProcessing()
        } catch {
            Log.app("[ConversationOrchestrator] ⚠️ State transition failed: \(error)")
        }
        
        // TODO: Phase 3 - Call LLM provider to generate response
        // For now, just log and cache a placeholder
        Log.app("[ConversationOrchestrator] TODO: Generate LLM response")
        timerManager.llmResult = "Placeholder LLM response"
    }
    
    /// Handle TTS timer fired (1.5s silence).
    ///
    /// TECHNICAL: User has been silent for 1.5s. Generate TTS audio.
    /// Uses cached LLM result from 0.5s timer.
    ///
    /// PRODUCT: AI is preparing to speak. Audio will be ready at 2.0s.
    private func handleTTSTimerFired() {
        Log.app("[ConversationOrchestrator] TTS timer fired - generating audio...")
        
        // Check if we have LLM result
        guard let llmResult = timerManager.llmResult else {
            Log.app("[ConversationOrchestrator] ⚠️ No LLM result available for TTS")
            return
        }
        
        // TODO: Phase 4 - Call TTS provider to generate audio
        // For now, just log and cache placeholder data
        Log.app("[ConversationOrchestrator] TODO: Generate TTS for: '\(llmResult.prefix(50))...'")
        timerManager.ttsResult = Data() // Placeholder
    }
    
    /// Handle play timer fired (2.0s silence).
    ///
    /// TECHNICAL: User has been silent for 2.0s. Play TTS audio.
    /// Uses cached TTS result from 1.5s timer.
    ///
    /// PRODUCT: AI starts speaking response to user.
    private func handlePlayTimerFired() {
        Log.app("[ConversationOrchestrator] Play timer fired - playing audio...")
        
        // Check if we have TTS result
        guard let ttsResult = timerManager.ttsResult else {
            Log.app("[ConversationOrchestrator] ⚠️ No TTS result available for playback")
            return
        }
        
        // Transition to speaking state
        do {
            try stateMachine.startSpeaking()
        } catch {
            Log.app("[ConversationOrchestrator] ⚠️ State transition failed: \(error)")
        }
        
        // Update interruption handler state
        interruptionHandler.currentState = .speaking
        
        // TODO: Phase 4 - Play TTS audio through AudioEngineManager
        // For now, just log
        Log.app("[ConversationOrchestrator] TODO: Play TTS audio (\(ttsResult.count) bytes)")
        
        // Simulate playback completion after 2 seconds
        Task {
            try? await Task.sleep(for: .seconds(2))
            await handlePlaybackComplete()
        }
    }
    
    /// Handle playback completion.
    ///
    /// TECHNICAL: AI finished speaking. Transition back to listening.
    ///
    /// PRODUCT: AI is done speaking, ready for user's next input.
    private func handlePlaybackComplete() {
        Log.app("[ConversationOrchestrator] Playback complete - resuming listening...")
        
        // Transition back to listening
        do {
            try stateMachine.resumeListening()
        } catch {
            Log.app("[ConversationOrchestrator] ⚠️ State transition failed: \(error)")
        }
        
        // Update interruption handler state
        interruptionHandler.currentState = .listening
    }
    
    /// Handle user interruption.
    ///
    /// TECHNICAL: User spoke during AI response. Audio already stopped
    /// by InterruptionHandler. Transition to interrupted then listening.
    ///
    /// PRODUCT: User interrupted AI. Now listening to user's new input.
    private func handleInterruption() {
        Log.app("[ConversationOrchestrator] Handling interruption...")
        
        // Transition to interrupted state
        do {
            try stateMachine.userInterrupted()
        } catch {
            Log.app("[ConversationOrchestrator] ⚠️ State transition failed: \(error)")
        }
        
        // Immediately resume listening
        // TECHNICAL: Interrupted is a brief transitional state.
        do {
            try stateMachine.resumeListening()
        } catch {
            Log.app("[ConversationOrchestrator] ⚠️ State transition failed: \(error)")
        }
        
        // Update interruption handler state
        interruptionHandler.currentState = .listening
        
        Log.app("[ConversationOrchestrator] Interruption handled - now listening")
    }
    
    /// Handle user speaking state change.
    ///
    /// TECHNICAL: Called when TurnDetector.isSpeaking changes.
    /// Used to log and monitor conversation flow.
    ///
    /// - Parameter isSpeaking: Whether user is currently speaking
    private func handleSpeakingStateChange(_ isSpeaking: Bool) {
        if isSpeaking {
            Log.app("[ConversationOrchestrator] User started speaking")
        } else {
            Log.app("[ConversationOrchestrator] User stopped speaking")
        }
    }
}

// ============================================================================
// MARK: - Testing Utilities
// ============================================================================
/// Extension providing testing and debugging utilities.
extension ConversationOrchestrator {
    
    /// Get current system state for debugging.
    ///
    /// TECHNICAL: Returns a dictionary of all component states.
    ///
    /// - Returns: Dictionary with system state
    public var debugState: [String: Any] {
        return [
            "isActive": isActive,
            "conversationState": stateMachine.currentState.rawValue,
            "isSpeaking": turnDetector.isSpeaking,
            "isMonitoring": turnDetector.isMonitoring,
            "audioLevel": audioLevel,
            "transcriptLength": currentTranscript.count,
            "timerStates": timerManager.timerStates
        ]
    }
}
