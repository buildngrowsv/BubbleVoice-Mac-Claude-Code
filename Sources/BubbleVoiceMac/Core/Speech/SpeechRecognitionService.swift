// ============================================================================
// SpeechRecognitionService.swift - Core Speech Recognition for Voice Pipeline
// ============================================================================
//
// TECHNICAL: Wraps Apple's SFSpeechRecognizer for continuous speech-to-text.
// This service receives audio buffers from AudioEngineManager and converts
// speech to text in real-time with partial and final results.
//
// PRODUCT CONTEXT: BubbleVoice is a voice-first AI assistant. This service
// enables real-time transcription so users can see what they're saying as
// they speak, and the AI can process their speech for responses.
//
// WHY SFSpeechRecognizer: We use Apple's Speech framework (not Whisper) because:
// 1. Native integration with AVAudioEngine (expects AVAudioPCMBuffer)
// 2. On-device processing available (privacy-first, no network required)
// 3. Streaming partial results for real-time display
// 4. Optimized for Apple Silicon with low latency
// 5. No additional model files to bundle/download
//
// BECAUSE: We evaluated Whisper.cpp but it:
// - Requires 1-2 second audio chunks for accurate transcription
// - Does not provide streaming partial results
// - Requires downloading model files (74MB-1.5GB)
// - Has higher latency on short utterances
//
// ARCHITECTURE:
// ```
// AudioEngineManager ───► SpeechRecognitionService ───► ConversationOrchestrator
//     (buffers)              (transcription)              (processing)
//
// ┌────────────────────────────────────────────────────────────────────────┐
// │                    SpeechRecognitionService                            │
// │                                                                         │
// │  ┌───────────────┐    ┌──────────────────┐    ┌─────────────────────┐ │
// │  │ AVAudioPCM    │───►│ SFSpeechAudio    │───►│ SFSpeech            │ │
// │  │ Buffer        │    │ BufferRecognition│    │ RecognitionResult   │ │
// │  │ (from         │    │ Request          │    │ - partialTranscript │ │
// │  │  AudioEngine) │    │ (append buffers) │    │ - finalTranscript   │ │
// │  └───────────────┘    └──────────────────┘    │ - confidence        │ │
// │                                                │ - segments          │ │
// │                                                └─────────────────────┘ │
// └────────────────────────────────────────────────────────────────────────┘
// ```
//
// THREADING: This class is @MainActor to ensure thread-safe UI updates.
// The recognizer callbacks happen on internal queues, and we dispatch
// results to main actor for publishing.
//
// KNOWN LIMITATIONS:
// 1. 60-second recognition limit (Apple restriction on recognition tasks)
//    - We auto-restart at 55 seconds to prevent cutoff
// 2. On-device mode has lower accuracy than server-based
//    - Trade-off for privacy and offline capability
// 3. Recognition can fail if audio quality is poor
//    - Handled with automatic retry logic
//
// SPEC REFERENCE: TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 4.1.2
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 1.2
//
// ============================================================================

import Foundation
@preconcurrency import Speech
@preconcurrency import AVFoundation
import Combine

// ============================================================================
// MARK: - SpeechRecognitionError
// ============================================================================
/// Errors that can occur during speech recognition operations.
///
/// TECHNICAL: Custom error type for better error handling and debugging.
/// Each case provides specific context about what went wrong in the
/// speech recognition pipeline.
///
/// WHY Custom Errors: Apple's Speech framework errors are often generic.
/// Custom errors let us provide more specific guidance for debugging
/// transcription issues and user-facing error messages.
///
/// PRODUCT CONTEXT: These errors map to user-visible states:
/// - notAuthorized → "Microphone permission needed"
/// - notAvailable → "Speech recognition unavailable"
/// - recognitionFailed → "Could not understand speech"
public enum SpeechRecognitionError: Error, LocalizedError {

    /// User denied speech recognition permission.
    /// TECHNICAL: SFSpeechRecognizer.authorizationStatus() == .denied
    /// PRODUCT: User must enable in System Settings > Privacy > Speech Recognition
    case notAuthorized

    /// Speech recognition is not available on this device.
    /// TECHNICAL: SFSpeechRecognizer.isAvailable == false
    /// This can happen if the system is out of disk space or during
    /// OS updates. Usually temporary.
    case notAvailable

    /// Speech recognizer is not configured.
    /// TECHNICAL: SFSpeechRecognizer(locale:) returned nil
    /// Happens if the locale is not supported.
    case notConfigured

    /// Recognition request failed to start.
    /// TECHNICAL: recognitionTask(with:) failed
    /// Could be due to microphone being used by another app.
    case recognitionStartFailed(underlying: Error)

    /// Recognition was cancelled (not an error, but a state).
    /// TECHNICAL: User or system cancelled the recognition task.
    /// This is normal when stopping recognition.
    case recognitionCancelled

    /// Recognition task failed during processing.
    /// TECHNICAL: The recognition task callback received an error.
    /// Could be network error (if using server-based) or audio error.
    case recognitionFailed(underlying: Error)

    /// Audio format is incompatible with recognizer.
    /// TECHNICAL: The AVAudioFormat doesn't match what recognizer expects.
    /// Usually means sample rate or channel count mismatch.
    case invalidAudioFormat

    /// Recognition timed out (hit 60-second limit).
    /// TECHNICAL: Apple limits recognition tasks to 60 seconds.
    /// We should auto-restart before this happens.
    case recognitionTimeout

    /// Localized description for user-facing error messages.
    public var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Speech recognition permission denied. Please enable in System Settings > Privacy & Security > Speech Recognition."
        case .notAvailable:
            return "Speech recognition is temporarily unavailable. Please try again later."
        case .notConfigured:
            return "Speech recognizer could not be configured for your language."
        case .recognitionStartFailed(let error):
            return "Failed to start speech recognition: \(error.localizedDescription)"
        case .recognitionCancelled:
            return "Speech recognition was cancelled."
        case .recognitionFailed(let error):
            return "Speech recognition error: \(error.localizedDescription)"
        case .invalidAudioFormat:
            return "Audio format not compatible with speech recognition."
        case .recognitionTimeout:
            return "Speech recognition timed out. Please try again."
        }
    }
}

// ============================================================================
// MARK: - SpeechRecognitionResult
// ============================================================================
/// Result from speech recognition, containing text and metadata.
///
/// TECHNICAL: Encapsulates all relevant data from a recognition result,
/// including partial vs final status, confidence scores, and timing.
///
/// WHY This Struct: Rather than passing raw SFSpeechRecognitionResult
/// throughout the app, we create a clean model that:
/// 1. Hides Apple framework details from the rest of the app
/// 2. Provides consistent interface for testing
/// 3. Includes only the fields we actually need
///
/// PRODUCT CONTEXT: This feeds into:
/// - EditableSpeechInput view (shows partial text as user speaks)
/// - ConversationOrchestrator (processes final text)
/// - TimerManager (uses confidence for turn detection)
public struct SpeechRecognitionResult: Sendable {

    /// The transcribed text.
    /// TECHNICAL: For partial results, this grows as more speech is recognized.
    /// For final results, this is the complete utterance.
    public let text: String

    /// Whether this is a final result (user finished speaking) or partial.
    /// TECHNICAL: isFinal=true means the recognizer has committed to this text.
    /// Partial results may change as more context is gathered.
    /// PRODUCT: Final results trigger LLM processing; partials update UI only.
    public let isFinal: Bool

    /// Confidence score (0.0-1.0) for the recognition.
    /// TECHNICAL: Derived from SFTranscriptionSegment.confidence.
    /// -1.0 means confidence not available (partial results).
    /// PRODUCT: Used by turn detection to filter low-confidence "noise".
    public let confidence: Float

    /// Timestamp when this result was generated.
    /// TECHNICAL: Used for logging and latency measurement.
    public let timestamp: Date

    /// Individual segments with per-segment confidence.
    /// TECHNICAL: Each segment represents a word or phrase.
    /// Useful for highlighting recognized words in UI.
    public let segments: [SpeechSegment]

    /// Initialize a new recognition result.
    public init(
        text: String,
        isFinal: Bool,
        confidence: Float,
        timestamp: Date = Date(),
        segments: [SpeechSegment] = []
    ) {
        self.text = text
        self.isFinal = isFinal
        self.confidence = confidence
        self.timestamp = timestamp
        self.segments = segments
    }
}

// ============================================================================
// MARK: - SpeechSegment
// ============================================================================
/// A single segment (word/phrase) from speech recognition.
///
/// TECHNICAL: Maps to SFTranscriptionSegment from Apple's framework.
/// Contains individual word-level data for advanced UI rendering.
///
/// WHY This Struct: Segment-level data enables:
/// 1. Per-word confidence highlighting (uncertain words in different color)
/// 2. Word-level timing for karaoke-style highlighting
/// 3. Segment-level editing in EditableSpeechInput
public struct SpeechSegment: Sendable {

    /// The text of this segment (usually a word).
    public let text: String

    /// Confidence for this specific segment (0.0-1.0).
    /// TECHNICAL: Low confidence words might be wrong.
    /// PRODUCT: Could highlight low-confidence words for user review.
    public let confidence: Float

    /// Duration of this segment in seconds.
    /// TECHNICAL: How long the user took to speak this word.
    /// Useful for pacing analysis.
    public let duration: TimeInterval

    /// Start time offset within the recognition session.
    /// TECHNICAL: Relative to when recognition started.
    public let startTime: TimeInterval

    /// Initialize a new speech segment.
    public init(
        text: String,
        confidence: Float,
        duration: TimeInterval,
        startTime: TimeInterval = 0
    ) {
        self.text = text
        self.confidence = confidence
        self.duration = duration
        self.startTime = startTime
    }
}

// ============================================================================
// MARK: - SpeechRecognitionService
// ============================================================================
/// Service for continuous speech-to-text using Apple's Speech framework.
///
/// TECHNICAL: Wraps SFSpeechRecognizer with:
/// - Authorization handling
/// - On-device recognition (privacy-first)
/// - Buffer appending for streaming recognition
/// - Auto-restart for 60-second limit
/// - Comprehensive error handling
///
/// ARCHITECTURE NOTES:
/// - Uses SFSpeechAudioBufferRecognitionRequest for streaming
/// - Single recognizer instance reused across recognition sessions
/// - Recognition task recreated for each session
/// - Publishes results via @Published properties for SwiftUI binding
///
/// USAGE:
/// ```swift
/// let speechService = SpeechRecognitionService()
///
/// // Request permission first
/// let authorized = await speechService.requestAuthorization()
/// guard authorized else { return }
///
/// // Start recognition
/// try await speechService.startRecognition()
///
/// // Feed audio buffers (from AudioEngineManager)
/// speechService.append(buffer)
///
/// // Observe results via published properties
/// speechService.$partialTranscript.sink { text in
///     print("Partial: \(text)")
/// }
///
/// // Stop when done
/// speechService.stopRecognition()
/// ```
///
/// PRODUCT CONTEXT: This enables the core "voice input" feature where
/// users speak and see their words appear in real-time. The confidence
/// scores help determine when the user has finished speaking.
///
/// THREADING: @MainActor ensures all published properties update on main thread.
/// Buffer appending is called from audio thread but internally dispatches safely.
///
/// DATE: 2026-01-18
@MainActor
public final class SpeechRecognitionService: NSObject, ObservableObject, @unchecked Sendable {

    // ========================================================================
    // MARK: - Published State
    // ========================================================================
    // These properties are @Published so SwiftUI views can observe changes.
    // EditableSpeechInput binds to partialTranscript for real-time display.

    /// Current partial transcription (updates in real-time as user speaks).
    /// TECHNICAL: This changes frequently as the recognizer refines its guess.
    /// It may "rewrite" previous words as more context is gathered.
    /// UI should display this but not rely on it being stable.
    @Published public private(set) var partialTranscript: String = ""

    /// Most recent final transcription segment.
    /// TECHNICAL: Set when isFinal=true in recognition result.
    /// This is the committed text that won't change.
    /// PRODUCT: This is what gets sent to the LLM for processing.
    @Published public private(set) var finalTranscript: String = ""

    /// Whether recognition is currently active.
    /// TECHNICAL: True after startRecognition() succeeds, false after stop.
    /// UI can use this to show "listening" indicator.
    @Published public private(set) var isRecognizing = false

    /// Confidence of last recognized segment (0.0-1.0).
    /// TECHNICAL: Updated on each recognition result.
    /// -1.0 means confidence not available.
    /// PRODUCT: Used for turn detection thresholding.
    @Published public private(set) var confidence: Float = -1.0

    /// Authorization status for speech recognition.
    /// TECHNICAL: Cached from SFSpeechRecognizer.authorizationStatus().
    /// UI can observe this to show permission prompts.
    @Published public private(set) var authorizationStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined

    /// Whether recognition is available (device capability + authorization).
    /// TECHNICAL: Combines isAvailable and authorizationStatus checks.
    @Published public private(set) var isAvailable: Bool = false

    // ========================================================================
    // MARK: - Callbacks
    // ========================================================================
    // Delegate-style callbacks for more complex integrations.

    /// Callback for each recognition result.
    /// TECHNICAL: Called for both partial and final results.
    /// Alternative to observing published properties.
    public var onResult: ((SpeechRecognitionResult) -> Void)?

    /// Callback when recognition encounters an error.
    /// TECHNICAL: Called when recognition fails or times out.
    public var onError: ((SpeechRecognitionError) -> Void)?

    /// Callback when recognition task ends (normal or error).
    /// TECHNICAL: Called after stopRecognition() or on error.
    public var onRecognitionEnd: (() -> Void)?

    // ========================================================================
    // MARK: - Speech Recognition Components
    // ========================================================================
    // Core Apple Speech framework components.

    /// The speech recognizer instance.
    /// TECHNICAL: Created once with the default locale.
    /// We require on-device recognition for privacy.
    ///
    /// WHY Lazy: SFSpeechRecognizer can fail if locale unsupported.
    /// Lazy initialization lets us handle this gracefully.
    private lazy var speechRecognizer: SFSpeechRecognizer? = {
        // Create recognizer with default locale (user's system language)
        // BECAUSE: Users expect speech recognition in their system language.
        // We could support custom locales later via settings.
        let recognizer = SFSpeechRecognizer(locale: Locale.current)

        // Require on-device recognition for privacy.
        // TECHNICAL: supportsOnDeviceRecognition was added in iOS 13/macOS 10.15.
        // If not supported, recognition will fall back to server-based.
        // We set requiresOnDeviceRecognition to fail rather than use server.
        //
        // WHY: BubbleVoice is privacy-first. Users should know their speech
        // stays on device. Server-based recognition sends audio to Apple.
        if let recognizer = recognizer {
            recognizer.defaultTaskHint = .dictation

            // Check if on-device is supported
            if recognizer.supportsOnDeviceRecognition {
                Log.speech("[SpeechRecognitionService] On-device recognition supported")
            } else {
                Log.speech(
                    "[SpeechRecognitionService] On-device recognition NOT supported, will use server",
                    level: .default
                )
            }
        }

        return recognizer
    }()

    /// Current recognition request (for streaming buffers).
    /// TECHNICAL: SFSpeechAudioBufferRecognitionRequest allows appending buffers.
    /// Created when recognition starts, nil when stopped.
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?

    /// Current recognition task.
    /// TECHNICAL: Represents an active recognition session.
    /// Cancel this to stop recognition.
    private var recognitionTask: SFSpeechRecognitionTask?

    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    // Settings that control recognition behavior.

    /// Whether to require on-device recognition (vs server-based).
    /// TECHNICAL: If true, recognition fails if on-device not available.
    /// If false, falls back to server-based (sends audio to Apple).
    ///
    /// PRODUCT: Default true for privacy. User could toggle in settings
    /// if they prefer accuracy over privacy.
    public var requiresOnDeviceRecognition: Bool = true

    /// Maximum recognition duration before auto-restart (seconds).
    /// TECHNICAL: Apple limits tasks to 60 seconds. We restart at 55
    /// to provide seamless experience without cutoff.
    ///
    /// WHY 55: Gives 5 seconds buffer to finish restart before limit.
    /// If we restart at 59.9s, user might notice a gap.
    private let maxRecognitionDuration: TimeInterval = 55.0

    /// Timer for tracking recognition duration (for auto-restart).
    private var recognitionTimer: Timer?

    /// Start time of current recognition session (for duration tracking).
    private var recognitionStartTime: Date?

    /// Flag to track if we should auto-restart after current task ends.
    /// TECHNICAL: Set to true when hitting duration limit.
    private var shouldRestartRecognition: Bool = false

    // ========================================================================
    // MARK: - Audio Format
    // ========================================================================
    // Audio format settings matching AudioEngineManager output.

    /// Expected audio format for buffers.
    /// TECHNICAL: Must match AudioEngineManager.captureFormat.
    /// 16kHz mono Float32 is standard for speech recognition.
    private lazy var expectedAudioFormat: AVAudioFormat? = {
        AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: 16000,
            channels: 1,
            interleaved: false
        )
    }()

    // ========================================================================
    // MARK: - Initialization
    // ========================================================================

    /// Initialize the SpeechRecognitionService.
    ///
    /// TECHNICAL: Sets up the service but doesn't start recognition.
    /// Call requestAuthorization() first, then startRecognition().
    ///
    /// PRODUCT: Initialize early in app lifecycle so we can request
    /// permissions during onboarding, not during first conversation.
    public override init() {
        // Must call super.init() since we inherit from NSObject.
        // TECHNICAL: NSObject inheritance required for SFSpeechRecognizerDelegate.
        super.init()

        Log.speech("[SpeechRecognitionService] Initializing...")

        // Check current authorization status.
        // TECHNICAL: This doesn't prompt - just checks current state.
        updateAuthorizationStatus()

        Log.speech("[SpeechRecognitionService] Initialization complete. Status: \(authorizationStatus.rawValue)")
    }

    // ========================================================================
    // MARK: - Authorization
    // ========================================================================

    /// Request speech recognition authorization from the user.
    ///
    /// TECHNICAL: Shows system permission dialog if status is .notDetermined.
    /// Returns immediately if already authorized or denied.
    ///
    /// - Returns: True if authorization was granted, false otherwise.
    ///
    /// PRODUCT: Call during onboarding to get permission before first use.
    /// Better UX than interrupting first conversation with permission dialog.
    public func requestAuthorization() async -> Bool {
        Log.speech("[SpeechRecognitionService] Requesting authorization...")

        // Check current status first.
        let currentStatus = SFSpeechRecognizer.authorizationStatus()

        switch currentStatus {
        case .authorized:
            Log.speech("[SpeechRecognitionService] Already authorized")
            await MainActor.run {
                self.authorizationStatus = .authorized
                self.updateAvailability()
            }
            return true

        case .denied:
            Log.speech("[SpeechRecognitionService] Authorization denied", level: .default)
            await MainActor.run {
                self.authorizationStatus = .denied
                self.isAvailable = false
            }
            return false

        case .restricted:
            Log.speech("[SpeechRecognitionService] Authorization restricted", level: .default)
            await MainActor.run {
                self.authorizationStatus = .restricted
                self.isAvailable = false
            }
            return false

        case .notDetermined:
            Log.speech("[SpeechRecognitionService] Requesting authorization from user...")

            // Request authorization (shows system dialog).
            // TECHNICAL: This call blocks until user responds.
            return await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { [weak self] status in
                    Task { @MainActor in
                        Log.speech("[SpeechRecognitionService] Authorization result: \(status.rawValue)")
                        self?.authorizationStatus = status
                        self?.updateAvailability()
                        continuation.resume(returning: status == .authorized)
                    }
                }
            }

        @unknown default:
            Log.speech("[SpeechRecognitionService] Unknown authorization status", level: .error)
            return false
        }
    }

    /// Update the cached authorization status.
    ///
    /// TECHNICAL: Refreshes from system. Call after app becomes active
    /// in case user changed setting in System Settings.
    private func updateAuthorizationStatus() {
        let status = SFSpeechRecognizer.authorizationStatus()
        self.authorizationStatus = status
        updateAvailability()
        Log.speech("[SpeechRecognitionService] Updated authorization status: \(status.rawValue)")
    }

    /// Update the isAvailable flag based on authorization and recognizer state.
    private func updateAvailability() {
        let authorized = authorizationStatus == .authorized
        let recognizerAvailable = speechRecognizer?.isAvailable ?? false
        let onDeviceOk = !requiresOnDeviceRecognition || (speechRecognizer?.supportsOnDeviceRecognition ?? false)

        isAvailable = authorized && recognizerAvailable && onDeviceOk

        Log.speech(
            "[SpeechRecognitionService] Availability: \(isAvailable) " +
            "(authorized=\(authorized), recognizer=\(recognizerAvailable), onDevice=\(onDeviceOk))"
        )
    }

    // ========================================================================
    // MARK: - Recognition Control
    // ========================================================================

    /// Start speech recognition.
    ///
    /// TECHNICAL: Creates a new recognition request and task.
    /// Buffers can be appended via append() after this call.
    ///
    /// - Throws: SpeechRecognitionError if recognition cannot start.
    ///
    /// PRODUCT: Called when user activates BubbleVoice (Cmd+Shift+Space).
    /// Should start quickly (<100ms) for responsive feel.
    public func startRecognition() async throws {
        Log.speech("[SpeechRecognitionService] Starting recognition...")

        // Check prerequisites.
        guard authorizationStatus == .authorized else {
            Log.speech("[SpeechRecognitionService] Not authorized", level: .error)
            throw SpeechRecognitionError.notAuthorized
        }

        guard let recognizer = speechRecognizer else {
            Log.speech("[SpeechRecognitionService] Recognizer not configured", level: .error)
            throw SpeechRecognitionError.notConfigured
        }

        guard recognizer.isAvailable else {
            Log.speech("[SpeechRecognitionService] Recognizer not available", level: .error)
            throw SpeechRecognitionError.notAvailable
        }

        // Stop any existing recognition.
        if isRecognizing {
            Log.speech("[SpeechRecognitionService] Stopping existing recognition first")
            stopRecognition()
        }

        // Create new recognition request.
        // TECHNICAL: SFSpeechAudioBufferRecognitionRequest allows streaming.
        // Buffers are appended via append() method.
        let request = SFSpeechAudioBufferRecognitionRequest()

        // Configure request.
        // TECHNICAL: shouldReportPartialResults enables real-time updates.
        // Without this, we only get final result when user stops speaking.
        request.shouldReportPartialResults = true

        // Set on-device preference.
        // TECHNICAL: If requiresOnDeviceRecognition=true and device doesn't
        // support it, recognition will fail. This is intentional for privacy.
        request.requiresOnDeviceRecognition = requiresOnDeviceRecognition

        // Set task hint for better accuracy.
        // TECHNICAL: .dictation is best for conversational speech.
        // Other options: .search, .confirmation, .unspecified
        request.taskHint = .dictation

        // Store request for appending buffers.
        self.recognitionRequest = request

        // Create recognition task.
        // TECHNICAL: The task processes the request and calls resultHandler.
        // resultHandler is called multiple times (partial results).
        // Note: recognitionTask(with:) doesn't throw; errors are delivered via the callback.
        let task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                self?.handleRecognitionResult(result: result, error: error)
            }
        }

        self.recognitionTask = task
        self.isRecognizing = true
        self.shouldRestartRecognition = false
        self.recognitionStartTime = Date()

        // Start timer for auto-restart at 55 seconds.
        // TECHNICAL: Apple limits recognition to 60 seconds.
        // We restart at 55s to provide seamless experience.
        startRecognitionTimer()

        Log.speech("[SpeechRecognitionService] Recognition started successfully")
    }

    /// Stop speech recognition.
    ///
    /// TECHNICAL: Cancels the recognition task and cleans up resources.
    /// Safe to call multiple times.
    ///
    /// PRODUCT: Called when user finishes speaking (turn detected) or
    /// explicitly deactivates BubbleVoice.
    public func stopRecognition() {
        Log.speech("[SpeechRecognitionService] Stopping recognition...")

        // Don't auto-restart if explicitly stopped.
        shouldRestartRecognition = false

        // Stop the recognition timer.
        stopRecognitionTimer()

        // End the audio buffer stream.
        // TECHNICAL: endAudio() tells the recognizer no more buffers coming.
        // This triggers final result processing.
        recognitionRequest?.endAudio()

        // Cancel the task.
        // TECHNICAL: cancel() stops the task and calls resultHandler with
        // an error indicating cancellation.
        recognitionTask?.cancel()

        // Clean up.
        cleanupRecognition()

        Log.speech("[SpeechRecognitionService] Recognition stopped")
    }

    /// Finish recognition and get final result.
    ///
    /// TECHNICAL: Calls endAudio() without cancelling, allowing the
    /// recognizer to finalize results. Use this when you want the
    /// final result before stopping (vs stopRecognition which cancels).
    ///
    /// PRODUCT: Called when turn detection triggers - user stopped speaking
    /// and we want to process their final statement.
    public func finishRecognition() {
        Log.speech("[SpeechRecognitionService] Finishing recognition (waiting for final result)...")

        // Stop the recognition timer.
        stopRecognitionTimer()

        // End the audio buffer stream.
        // TECHNICAL: This triggers final result processing without cancelling.
        recognitionRequest?.endAudio()

        // Note: We don't clean up here - let the result handler do it
        // when it receives the final result.

        Log.speech("[SpeechRecognitionService] Recognition finishing...")
    }

    // ========================================================================
    // MARK: - Buffer Appending
    // ========================================================================

    /// Append an audio buffer to the recognition request.
    ///
    /// TECHNICAL: Called from AudioEngineManager's capture callback.
    /// The buffer should be in 16kHz mono Float32 format.
    ///
    /// - Parameter buffer: Audio buffer to process.
    ///
    /// THREADING: Called on main actor to avoid concurrency issues.
    /// AudioEngineManager should dispatch to main before calling this.
    ///
    /// PRODUCT: This is the "hot path" - called ~60 times per second during
    /// voice capture. Must be fast to avoid audio glitches.
    ///
    /// WHY @MainActor: We changed from nonisolated to MainActor because Swift 6
    /// strict concurrency doesn't allow passing AVAudioPCMBuffer (non-Sendable)
    /// across actor boundaries. The performance impact is minimal since
    /// MainActor.run is very fast for small operations.
    public func append(_ buffer: AVAudioPCMBuffer) {
        guard let request = recognitionRequest else {
            // Recognition not active, ignore buffer.
            return
        }

        // Append buffer to request.
        // TECHNICAL: SFSpeechAudioBufferRecognitionRequest.append is thread-safe.
        // The recognizer processes buffers as they arrive.
        request.append(buffer)
    }

    // ========================================================================
    // MARK: - Result Handling
    // ========================================================================

    /// Handle recognition result from the task callback.
    ///
    /// TECHNICAL: Called for each partial and final result.
    /// Updates published properties and calls delegates.
    ///
    /// - Parameters:
    ///   - result: Recognition result (may be nil if error)
    ///   - error: Error if recognition failed
    private func handleRecognitionResult(
        result: SFSpeechRecognitionResult?,
        error: Error?
    ) {
        // Handle error case.
        if let error = error {
            handleRecognitionError(error)
            return
        }

        // Handle result.
        guard let result = result else {
            // No result and no error is unusual but not an error.
            Log.speech("[SpeechRecognitionService] Result callback with no result or error")
            return
        }

        // Extract data from result.
        // TECHNICAL: bestTranscription is the most likely interpretation.
        // There may be alternative transcriptions with lower confidence.
        let transcription = result.bestTranscription
        let text = transcription.formattedString
        let isFinal = result.isFinal

        // Calculate overall confidence.
        // TECHNICAL: Each segment has its own confidence.
        // We average them for overall confidence.
        let segments = transcription.segments
        let avgConfidence: Float
        if segments.isEmpty {
            avgConfidence = -1.0
        } else {
            let totalConfidence = segments.reduce(0.0) { $0 + $1.confidence }
            avgConfidence = totalConfidence / Float(segments.count)
        }

        // Create speech segments.
        let speechSegments = segments.map { segment -> SpeechSegment in
            SpeechSegment(
                text: segment.substring,
                confidence: segment.confidence,
                duration: segment.duration,
                startTime: segment.timestamp
            )
        }

        // Create result object.
        let recognitionResult = SpeechRecognitionResult(
            text: text,
            isFinal: isFinal,
            confidence: avgConfidence,
            timestamp: Date(),
            segments: speechSegments
        )

        // Update published properties.
        if isFinal {
            finalTranscript = text
            Log.speech(
                "[SpeechRecognitionService] Final: \"\(text)\" (confidence: \(String(format: "%.2f", avgConfidence)))"
            )
        } else {
            partialTranscript = text
            // Only log partial results occasionally to avoid spam.
            if text.count % 20 == 0 || text.count < 5 {
                Log.speech(
                    "[SpeechRecognitionService] Partial: \"\(text)\" (confidence: \(String(format: "%.2f", avgConfidence)))",
                    level: .debug
                )
            }
        }

        confidence = avgConfidence

        // Call delegate.
        onResult?(recognitionResult)

        // If final result, clean up.
        // TECHNICAL: Final result means recognizer is done with this task.
        if isFinal {
            handleRecognitionTaskEnd()
        }
    }

    /// Handle recognition error.
    ///
    /// TECHNICAL: Maps system errors to our custom error type.
    /// Handles cancellation specially (not a real error).
    ///
    /// - Parameter error: The error from recognition task.
    private func handleRecognitionError(_ error: Error) {
        // Check for cancellation (not a real error).
        let nsError = error as NSError
        if nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 216 {
            // Code 216 is "cancelled"
            Log.speech("[SpeechRecognitionService] Recognition cancelled (normal)")
            handleRecognitionTaskEnd()
            return
        }

        // Check for "no speech detected" (not a real error for us).
        if nsError.code == 1110 {
            Log.speech("[SpeechRecognitionService] No speech detected (silence)")
            handleRecognitionTaskEnd()
            return
        }

        // Real error.
        Log.speech("[SpeechRecognitionService] Recognition error: \(error)", level: .error)

        // Map to our error type.
        let recognitionError = SpeechRecognitionError.recognitionFailed(underlying: error)

        // Call delegate.
        onError?(recognitionError)

        // Clean up.
        handleRecognitionTaskEnd()
    }

    /// Handle end of recognition task (normal or error).
    private func handleRecognitionTaskEnd() {
        Log.speech("[SpeechRecognitionService] Recognition task ended")

        // Check if we should auto-restart (hit 55s limit).
        let shouldRestart = shouldRestartRecognition

        // Clean up current task.
        cleanupRecognition()

        // Call delegate.
        onRecognitionEnd?()

        // Auto-restart if needed.
        if shouldRestart {
            Log.speech("[SpeechRecognitionService] Auto-restarting recognition...")
            Task {
                do {
                    try await startRecognition()
                    Log.speech("[SpeechRecognitionService] Auto-restart successful")
                } catch {
                    Log.speech("[SpeechRecognitionService] Auto-restart failed: \(error)", level: .error)
                    onError?(SpeechRecognitionError.recognitionStartFailed(underlying: error))
                }
            }
        }
    }

    // ========================================================================
    // MARK: - Recognition Timer (Auto-Restart)
    // ========================================================================

    /// Start the timer for auto-restart at 55 seconds.
    ///
    /// TECHNICAL: Apple limits recognition tasks to 60 seconds.
    /// We restart at 55s to provide seamless experience.
    private func startRecognitionTimer() {
        // Invalidate any existing timer.
        recognitionTimer?.invalidate()

        // Create new timer.
        // TECHNICAL: Timer fires at 55 seconds, giving us 5s buffer.
        recognitionTimer = Timer.scheduledTimer(
            withTimeInterval: maxRecognitionDuration,
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleRecognitionTimeout()
            }
        }

        Log.speech("[SpeechRecognitionService] Recognition timer started (\(maxRecognitionDuration)s)")
    }

    /// Stop the recognition timer.
    private func stopRecognitionTimer() {
        recognitionTimer?.invalidate()
        recognitionTimer = nil
    }

    /// Handle recognition timeout (55 second limit).
    ///
    /// TECHNICAL: Called when timer fires. Flags for auto-restart
    /// and finishes current recognition to get final result.
    private func handleRecognitionTimeout() {
        Log.speech("[SpeechRecognitionService] Recognition timeout - triggering auto-restart")

        // Flag for auto-restart.
        shouldRestartRecognition = true

        // Finish current recognition to get final result.
        // TECHNICAL: This calls endAudio() which triggers final result.
        // When that arrives, handleRecognitionTaskEnd() will restart.
        finishRecognition()
    }

    // ========================================================================
    // MARK: - Cleanup
    // ========================================================================

    /// Clean up recognition resources.
    ///
    /// TECHNICAL: Resets all recognition state.
    /// Called after recognition ends (normal or error).
    private func cleanupRecognition() {
        recognitionRequest = nil
        recognitionTask = nil
        isRecognizing = false
        stopRecognitionTimer()
        recognitionStartTime = nil

        Log.speech("[SpeechRecognitionService] Recognition resources cleaned up")
    }

    /// Reset transcripts.
    ///
    /// TECHNICAL: Clears partial and final transcripts.
    /// Call when starting a new conversation.
    public func resetTranscripts() {
        partialTranscript = ""
        finalTranscript = ""
        confidence = -1.0
        Log.speech("[SpeechRecognitionService] Transcripts reset")
    }

    // ========================================================================
    // MARK: - Deinit
    // ========================================================================

    deinit {
        // Clean up resources.
        // TECHNICAL: We cannot access @MainActor-isolated properties from deinit.
        // The recognition task and timer will be cleaned up when the object is
        // deallocated. The task's callback will fail gracefully with weak self.
        //
        // WHY: Swift 6 strict concurrency does not allow accessing non-Sendable
        // properties like SFSpeechRecognitionTask and Timer from nonisolated deinit.
        // This is safe because:
        // 1. The weak self in callbacks prevents retain cycles
        // 2. ARC will deallocate the task and timer when this object is freed
        print("[SpeechRecognitionService] Deinitialized")
    }
}

// ============================================================================
// MARK: - Convenience Extension for Status Checking
// ============================================================================
/// Extension providing status checking utilities for SpeechRecognitionService.
///
/// TECHNICAL: These methods help with checking system capabilities
/// and permission status without creating a full service instance.
extension SpeechRecognitionService {

    /// Check if speech recognition permission is granted (static).
    ///
    /// TECHNICAL: Uses SFSpeechRecognizer.authorizationStatus().
    /// Doesn't prompt - just checks current state.
    ///
    /// - Returns: True if authorized, false otherwise.
    public static func hasPermission() -> Bool {
        let status = SFSpeechRecognizer.authorizationStatus()
        return status == .authorized
    }

    /// Check if speech recognition is available on this device (static).
    ///
    /// TECHNICAL: Creates temporary recognizer to check availability.
    /// This checks both device capability and current state.
    ///
    /// - Returns: True if available, false otherwise.
    public static func isRecognitionAvailable() -> Bool {
        guard let recognizer = SFSpeechRecognizer() else {
            return false
        }
        return recognizer.isAvailable
    }

    /// Check if on-device recognition is supported (static).
    ///
    /// TECHNICAL: On-device recognition requires macOS 10.15+ and
    /// compatible hardware.
    ///
    /// - Returns: True if on-device recognition is supported.
    public static func supportsOnDeviceRecognition() -> Bool {
        guard let recognizer = SFSpeechRecognizer() else {
            return false
        }
        return recognizer.supportsOnDeviceRecognition
    }

    /// Get the current recognition duration in seconds.
    ///
    /// TECHNICAL: Returns time since recognition started.
    /// Useful for UI showing recording duration.
    ///
    /// - Returns: Duration in seconds, or 0 if not recognizing.
    public func currentRecognitionDuration() -> TimeInterval {
        guard let startTime = recognitionStartTime else {
            return 0
        }
        return Date().timeIntervalSince(startTime)
    }
}

// ============================================================================
// MARK: - SpeechRecognizerDelegate Extension
// ============================================================================
/// Extension for handling SFSpeechRecognizerDelegate callbacks.
///
/// TECHNICAL: SFSpeechRecognizerDelegate notifies when availability changes.
/// This can happen if:
/// - Network connectivity changes (for server-based)
/// - System resources become constrained
/// - User changes privacy settings while app is running
extension SpeechRecognitionService: SFSpeechRecognizerDelegate {

    /// Called when speech recognizer availability changes.
    ///
    /// TECHNICAL: This can happen at runtime. We update our state
    /// and notify via published property.
    public nonisolated func speechRecognizer(
        _ speechRecognizer: SFSpeechRecognizer,
        availabilityDidChange available: Bool
    ) {
        Task { @MainActor [weak self] in
            Log.speech("[SpeechRecognitionService] Availability changed: \(available)")
            self?.updateAvailability()

            // If recognition was active and recognizer became unavailable,
            // we need to stop and notify.
            if let self = self, !available && self.isRecognizing {
                Log.speech(
                    "[SpeechRecognitionService] Recognizer became unavailable during recognition",
                    level: .default
                )
                self.stopRecognition()
                self.onError?(SpeechRecognitionError.notAvailable)
            }
        }
    }
}
