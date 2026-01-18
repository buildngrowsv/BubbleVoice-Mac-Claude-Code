// ============================================================================
// AudioEngineManager.swift - Core Audio Engine for Voice Pipeline
// ============================================================================
//
// TECHNICAL: Manages AVAudioEngine for audio capture (microphone input) and
// playback (TTS output). This is the foundation of the entire voice pipeline.
// All audio flows through this manager.
//
// PRODUCT CONTEXT: BubbleVoice is a voice-first AI assistant. This manager
// enables the "always listening" capability where users can speak naturally
// and the app transcribes in real-time. It also handles TTS audio playback
// so the AI can "speak back" to the user.
//
// WHY AVAudioEngine: We use AVAudioEngine (not AudioUnit or AVCaptureDevice)
// because:
// 1. AVAudioEngine provides a high-level graph-based API
// 2. Supports simultaneous input and output (full duplex)
// 3. Native integration with SFSpeechRecognizer (expects AVAudioPCMBuffer)
// 4. Handles audio routing automatically on macOS
// 5. Built-in format conversion between nodes
//
// BECAUSE: We tried AVCaptureDevice first but it's optimized for video capture
// scenarios. AVAudioEngine is specifically designed for real-time audio apps
// like music apps and voice assistants.
//
// ARCHITECTURE:
// ```
// ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
// │ Microphone  │───►│ Input Node  │───►│ Audio Tap   │───► Speech Recognition
// └─────────────┘    └─────────────┘    │ (callback)  │
//                                       └─────────────┘
//
// ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
// │ TTS Audio   │───►│ Player Node │───►│ Output Node │───► Speakers
// └─────────────┘    └─────────────┘    └─────────────┘
// ```
//
// THREADING: This class is @MainActor to ensure thread-safe UI updates.
// Audio callbacks happen on a high-priority audio thread and we dispatch
// results to main actor for publishing.
//
// SPEC REFERENCE: TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 4.1.1
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 1
//
// ============================================================================

import Foundation
@preconcurrency import AVFoundation
import Combine

// ============================================================================
// MARK: - AudioEngineError
// ============================================================================
/// Errors that can occur during audio engine operations.
///
/// TECHNICAL: Custom error type for better error handling and debugging.
/// Each case provides specific context about what went wrong.
///
/// WHY Custom Errors: AVFoundation errors are often generic. Custom errors
/// let us provide more specific guidance for debugging voice pipeline issues.
public enum AudioEngineError: Error, LocalizedError {
    /// Failed to start the audio engine
    case engineStartFailed(underlying: Error)
    
    /// No audio input device available
    case noInputDevice
    
    /// Failed to create audio format
    case invalidFormat
    
    /// Microphone permission denied
    case permissionDenied
    
    /// Engine is not running when operation requires it
    case engineNotRunning
    
    /// Failed to convert audio data to playable buffer
    case dataConversionFailed
    
    /// Tap is already installed (can only have one tap per bus)
    case tapAlreadyInstalled
    
    public var errorDescription: String? {
        switch self {
        case .engineStartFailed(let error):
            return "Failed to start audio engine: \(error.localizedDescription)"
        case .noInputDevice:
            return "No microphone found. Please connect a microphone."
        case .invalidFormat:
            return "Failed to create audio format for 16kHz mono."
        case .permissionDenied:
            return "Microphone permission denied. Please enable in System Settings."
        case .engineNotRunning:
            return "Audio engine is not running."
        case .dataConversionFailed:
            return "Failed to convert audio data for playback."
        case .tapAlreadyInstalled:
            return "Audio tap is already installed. Call stopCapture() first."
        }
    }
}

// ============================================================================
// MARK: - AudioEngineManager
// ============================================================================
/// Manages the AVAudioEngine for microphone input and audio output.
///
/// TECHNICAL: This is the foundation of the voice pipeline. It handles:
/// - Microphone capture with configurable sample rate (default 16kHz for speech)
/// - Audio buffer processing for speech recognition
/// - TTS audio playback through player node
/// - Audio level calculation for visualization (waveform)
///
/// ARCHITECTURE NOTES:
/// - Uses AVAudioEngine (not AVAudioSession on macOS)
/// - Supports simultaneous input/output (full duplex)
/// - Buffers are 1024 samples for low latency (~64ms at 16kHz)
/// - Sample rate is 16kHz for speech recognition compatibility
///
/// USAGE:
/// ```swift
/// let audioManager = AudioEngineManager()
/// try audioManager.start()
/// try audioManager.startCapture { buffer, time in
///     // Send buffer to speech recognition
/// }
/// // Later...
/// audioManager.stopCapture()
/// audioManager.stop()
/// ```
///
/// PRODUCT CONTEXT: Users activate BubbleVoice via Cmd+Shift+Space and
/// immediately start speaking. The AudioEngineManager must start quickly
/// and begin capturing audio with minimal latency.
///
/// DATE: 2026-01-18
@MainActor
public final class AudioEngineManager: ObservableObject, @unchecked Sendable {
    
    // ========================================================================
    // MARK: - Published State
    // ========================================================================
    // These properties are @Published so SwiftUI views can observe changes.
    // For example, the waveform visualization subscribes to audioLevel.
    
    /// Whether the audio engine is currently running.
    /// TECHNICAL: True after start() succeeds, false after stop().
    /// UI can use this to show "ready" state.
    @Published public private(set) var isRunning = false
    
    /// Whether microphone input is actively being captured.
    /// TECHNICAL: True after startCapture() succeeds, false after stopCapture().
    /// UI can use this to show "listening" indicator.
    @Published public private(set) var isCapturing = false
    
    /// Current audio level (0.0-1.0) for visualization.
    /// TECHNICAL: Calculated from RMS of recent audio buffer.
    /// Updated on every buffer callback (~60fps at 1024 samples/16kHz).
    /// UI binds this to waveform view for real-time visualization.
    @Published public private(set) var audioLevel: Float = 0.0
    
    /// Whether audio is currently playing through playerNode.
    /// TECHNICAL: True while TTS audio is playing, false otherwise.
    /// Used by InterruptionHandler to know if AI is "speaking".
    @Published public private(set) var isPlaying = false
    
    // ========================================================================
    // MARK: - Audio Components
    // ========================================================================
    // Core AVAudioEngine components that make up the audio graph.
    
    /// The main audio engine instance.
    /// TECHNICAL: AVAudioEngine manages the audio processing graph.
    /// We create a single engine and reuse it for the app lifetime.
    private let audioEngine = AVAudioEngine()
    
    /// Player node for TTS audio playback.
    /// TECHNICAL: AVAudioPlayerNode schedules audio buffers for playback.
    /// Connected to mainMixerNode which routes to speakers.
    /// WHY separate node: Allows us to stop playback instantly without
    /// affecting the input capture tap.
    private let playerNode = AVAudioPlayerNode()
    
    /// Input node accessor (convenience).
    /// TECHNICAL: The input node represents the microphone.
    /// We install a tap on this node to capture audio.
    private var inputNode: AVAudioInputNode { audioEngine.inputNode }
    
    /// Output node accessor (convenience).
    /// TECHNICAL: The output node represents the speakers.
    /// Player node audio flows through mainMixerNode to this.
    private var outputNode: AVAudioOutputNode { audioEngine.outputNode }
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    // Audio format and buffer settings optimized for speech recognition.
    
    /// Target sample rate for speech recognition (16kHz).
    /// TECHNICAL: SFSpeechRecognizer works best with 16kHz audio.
    /// Higher rates waste bandwidth; lower rates lose quality.
    /// WHY 16kHz: This is the standard for speech recognition ML models.
    /// Most STT models (Whisper, DeepSpeech) are trained on 16kHz audio.
    public let targetSampleRate: Double = 16000.0
    
    /// Buffer size in frames.
    /// TECHNICAL: 1024 samples at 16kHz = ~64ms of audio per buffer.
    /// This is a good balance between:
    /// - Latency (smaller = lower latency)
    /// - CPU efficiency (larger = fewer callbacks)
    /// - Speech recognition accuracy (needs enough audio context)
    /// WHY 1024: Standard buffer size that works well with speech.
    /// Apple's own voice apps use similar sizes.
    public let bufferSize: AVAudioFrameCount = 1024
    
    /// Audio format for capture (16kHz mono Float32).
    /// TECHNICAL: Float32 is the native format for AVAudioEngine.
    /// Mono because speech doesn't need stereo.
    /// Interleaved=false because that's what SFSpeechRecognizer expects.
    ///
    /// LAZY INITIALIZATION: Format is created lazily because AVAudioFormat
    /// can fail if the system doesn't support the settings.
    private lazy var captureFormat: AVAudioFormat? = {
        AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: targetSampleRate,
            channels: 1,
            interleaved: false
        )
    }()
    
    /// Flag to track if tap is installed (can only have one per bus).
    /// TECHNICAL: AVAudioEngine crashes if you try to install multiple taps.
    /// We track this to prevent crashes and provide clear error messages.
    private var isTapInstalled = false
    
    /// Continuation for playback completion callback.
    /// TECHNICAL: We use this to notify when playback finishes.
    /// Stored so we can call it from the playback completion handler.
    private var playbackCompletion: (() -> Void)?
    
    // ========================================================================
    // MARK: - Audio Level Smoothing
    // ========================================================================
    // Smoothing parameters for audio level visualization.
    
    /// Smoothing factor for audio level (0.0-1.0).
    /// TECHNICAL: Higher = smoother but more lag.
    /// We use 0.3 for responsive but not jittery visualization.
    /// PRODUCT: Users see their voice level in real-time; too jittery
    /// is distracting, too smooth feels unresponsive.
    private let audioLevelSmoothingFactor: Float = 0.3
    
    /// Previous audio level for smoothing calculation.
    private var previousAudioLevel: Float = 0.0
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize the AudioEngineManager.
    /// TECHNICAL: Sets up the audio graph but doesn't start capture.
    /// Call start() to prepare the engine, then startCapture() to begin.
    public init() {
        Log.audio("[AudioEngineManager] Initializing...", level: .info)
        setupAudioGraph()
        Log.audio("[AudioEngineManager] Initialization complete", level: .info)
    }
    
    // ========================================================================
    // MARK: - Setup
    // ========================================================================
    
    /// Set up the audio processing graph.
    /// TECHNICAL: Attaches player node to the engine and connects it to
    /// the main mixer. The input node doesn't need explicit setup.
    ///
    /// GRAPH STRUCTURE:
    /// ```
    /// inputNode ──► (tap callback) ──► Speech Recognition
    ///
    /// playerNode ──► mainMixerNode ──► outputNode ──► Speakers
    /// ```
    private func setupAudioGraph() {
        Log.audio("[AudioEngineManager] Setting up audio graph...")
        
        // Attach player node to engine.
        // TECHNICAL: Node must be attached before it can be connected.
        audioEngine.attach(playerNode)
        
        // Connect player node to main mixer (which routes to speakers).
        // TECHNICAL: Using standard stereo format for playback.
        // TTS audio is typically mono but we play in stereo for compatibility.
        let mainMixer = audioEngine.mainMixerNode
        audioEngine.connect(
            playerNode,
            to: mainMixer,
            format: mainMixer.outputFormat(forBus: 0)
        )
        
        Log.audio("[AudioEngineManager] Audio graph setup complete")
    }
    
    // ========================================================================
    // MARK: - Public Methods - Engine Control
    // ========================================================================
    
    /// Start the audio engine and prepare for capture/playback.
    ///
    /// TECHNICAL: Prepares the engine and starts the audio hardware.
    /// Must be called before startCapture() or play().
    ///
    /// THREADING: Safe to call from main actor. The engine runs on a
    /// separate high-priority audio thread internally.
    ///
    /// - Throws: AudioEngineError if engine fails to start
    public func start() throws {
        guard !isRunning else {
            Log.audio("[AudioEngineManager] Already running, skipping start")
            return
        }
        
        Log.audio("[AudioEngineManager] Starting audio engine...")
        
        // Check for input device.
        // TECHNICAL: On macOS, inputNode.inputFormat can indicate no device.
        // We check the hardware format to see if a mic is connected.
        let hwFormat = inputNode.inputFormat(forBus: 0)
        guard hwFormat.channelCount > 0 else {
            Log.audio("[AudioEngineManager] No input device found")
            throw AudioEngineError.noInputDevice
        }
        
        do {
            // Prepare the engine (allocates resources).
            // TECHNICAL: prepare() is optional but improves start latency.
            audioEngine.prepare()
            
            // Start the engine (begins audio hardware).
            try audioEngine.start()
            
            isRunning = true
            Log.audio("[AudioEngineManager] Engine started successfully")
            Log.audio(
                "[AudioEngineManager] Hardware format: \(hwFormat.sampleRate)Hz, \(hwFormat.channelCount) channels"
            )
        } catch {
            Log.audio("[AudioEngineManager] Failed to start engine: \(error.localizedDescription)")
            throw AudioEngineError.engineStartFailed(underlying: error)
        }
    }
    
    /// Stop the audio engine completely.
    ///
    /// TECHNICAL: Stops all audio processing and releases hardware.
    /// Safe to call multiple times.
    ///
    /// PRODUCT: Called when user closes the app or switches away.
    /// We want to release the microphone so other apps can use it.
    public func stop() {
        guard isRunning else {
            Log.audio("[AudioEngineManager] Not running, skipping stop")
            return
        }
        
        Log.audio("[AudioEngineManager] Stopping audio engine...")
        
        // Stop capture first if active.
        if isCapturing {
            stopCapture()
        }
        
        // Stop playback if active.
        if isPlaying {
            stopPlayback()
        }
        
        // Stop the engine.
        audioEngine.stop()
        isRunning = false
        
        Log.audio("[AudioEngineManager] Engine stopped")
    }
    
    // ========================================================================
    // MARK: - Public Methods - Capture
    // ========================================================================
    
    /// Begin capturing microphone input.
    ///
    /// TECHNICAL: Installs a tap on the input node to receive audio buffers.
    /// The handler is called on a background thread for each buffer.
    ///
    /// - Parameter handler: Called with each audio buffer and timestamp.
    ///   The buffer is in 16kHz mono Float32 format suitable for speech recognition.
    /// - Throws: AudioEngineError if capture cannot start
    ///
    /// PRODUCT: This enables the "listening" state. User speaks and we
    /// capture their audio for transcription.
    public func startCapture(
        handler: @escaping @Sendable (AVAudioPCMBuffer, AVAudioTime) -> Void
    ) throws {
        guard isRunning else {
            Log.audio("[AudioEngineManager] Cannot start capture: engine not running")
            throw AudioEngineError.engineNotRunning
        }
        
        guard !isTapInstalled else {
            Log.audio("[AudioEngineManager] Tap already installed")
            throw AudioEngineError.tapAlreadyInstalled
        }
        
        guard let format = captureFormat else {
            Log.audio("[AudioEngineManager] Invalid capture format")
            throw AudioEngineError.invalidFormat
        }
        
        Log.audio("[AudioEngineManager] Starting capture at \(format.sampleRate)Hz...")
        
        // Get the hardware format and create a converter if needed.
        // TECHNICAL: Mac microphones often run at 44.1kHz or 48kHz.
        // We need to convert to our target 16kHz for speech recognition.
        let hwFormat = inputNode.outputFormat(forBus: 0)
        Log.audio(
            "[AudioEngineManager] Hardware input format: \(hwFormat.sampleRate)Hz, \(hwFormat.channelCount) channels"
        )
        
        // Create format converter if sample rates differ.
        // TECHNICAL: AVAudioConverter handles resampling efficiently.
        let converter: AVAudioConverter?
        if hwFormat.sampleRate != format.sampleRate {
            converter = AVAudioConverter(from: hwFormat, to: format)
            Log.audio("[AudioEngineManager] Created converter: \(hwFormat.sampleRate) -> \(format.sampleRate)")
        } else {
            converter = nil
        }
        
        // Install tap on input node.
        // TECHNICAL: The tap receives buffers in the hardware format.
        // We convert to our target format before calling the handler.
        //
        // WHY on outputFormat: The inputNode's outputFormat is what it
        // produces to the rest of the graph (confusing naming, but correct).
        //
        // BUFFER SIZE: We request our target buffer size, but the system
        // may provide different sizes based on hardware.
        inputNode.installTap(
            onBus: 0,
            bufferSize: bufferSize,
            format: hwFormat
        ) { [weak self] buffer, time in
            guard let self = self else { return }
            
            // Calculate audio level for visualization.
            // TECHNICAL: RMS (root mean square) gives perceived loudness.
            let level = self.calculateRMSLevel(buffer: buffer)
            
            // Smooth the level for better visualization.
            let smoothedLevel = self.smoothAudioLevel(level)
            
            // Update published property on main actor.
            // TECHNICAL: We're in an audio thread callback, so we dispatch.
            Task { @MainActor in
                self.audioLevel = smoothedLevel
            }
            
            // Convert buffer to target format if needed.
            if let converter = converter {
                // Create output buffer in target format.
                // TECHNICAL: Calculate frame count based on sample rate ratio.
                let ratio = format.sampleRate / hwFormat.sampleRate
                let frameCount = AVAudioFrameCount(Double(buffer.frameLength) * ratio)
                
                guard let convertedBuffer = AVAudioPCMBuffer(
                    pcmFormat: format,
                    frameCapacity: frameCount
                ) else {
                    Log.audio("[AudioEngineManager] Failed to create conversion buffer")
                    return
                }
                
                // Perform conversion.
                var error: NSError?
                let inputBlock: AVAudioConverterInputBlock = { _, outStatus in
                    outStatus.pointee = .haveData
                    return buffer
                }
                
                converter.convert(
                    to: convertedBuffer,
                    error: &error,
                    withInputFrom: inputBlock
                )
                
                if let error = error {
                    Log.audio("[AudioEngineManager] Conversion error: \(error.localizedDescription)")
                    return
                }
                
                // Call handler with converted buffer.
                handler(convertedBuffer, time)
            } else {
                // No conversion needed, pass original buffer.
                handler(buffer, time)
            }
        }
        
        isTapInstalled = true
        isCapturing = true
        Log.audio("[AudioEngineManager] Capture started")
    }
    
    /// Stop capturing microphone input.
    ///
    /// TECHNICAL: Removes the tap from the input node.
    /// Safe to call multiple times.
    ///
    /// PRODUCT: Called when user stops talking or switches modes.
    public func stopCapture() {
        guard isTapInstalled else {
            Log.audio("[AudioEngineManager] No tap installed, skipping stopCapture")
            return
        }
        
        Log.audio("[AudioEngineManager] Stopping capture...")
        
        inputNode.removeTap(onBus: 0)
        isTapInstalled = false
        isCapturing = false
        audioLevel = 0.0
        previousAudioLevel = 0.0
        
        Log.audio("[AudioEngineManager] Capture stopped")
    }
    
    // ========================================================================
    // MARK: - Public Methods - Playback
    // ========================================================================
    
    /// Play audio data through the speaker.
    ///
    /// TECHNICAL: Converts audio data to AVAudioPCMBuffer and schedules
    /// for playback through the player node.
    ///
    /// - Parameters:
    ///   - data: Audio data (must be in PCM format matching the provided format)
    ///   - format: Audio format of the data
    ///   - completion: Called when playback completes (not called if interrupted)
    ///
    /// PRODUCT: Used to play TTS audio (AI speaking to user).
    /// The completion handler allows chaining multiple audio segments.
    public func play(
        data: Data,
        format: AVAudioFormat,
        completion: @escaping @Sendable () -> Void
    ) {
        guard isRunning else {
            Log.audio("[AudioEngineManager] Cannot play: engine not running")
            return
        }
        
        Log.audio("[AudioEngineManager] Preparing to play \(data.count) bytes...")
        
        // Convert data to audio buffer.
        // TECHNICAL: We assume data is raw PCM matching the format.
        // For compressed formats (MP3, AAC), additional decoding would be needed.
        guard let buffer = createPCMBuffer(from: data, format: format) else {
            Log.audio("[AudioEngineManager] Failed to create buffer from data")
            return
        }
        
        // Store completion for later.
        playbackCompletion = completion
        
        // Schedule buffer for playback.
        // TECHNICAL: scheduleBuffer is async and returns immediately.
        // The completion handler fires when playback finishes.
        playerNode.scheduleBuffer(buffer, completionHandler: { [weak self] in
            guard let self = self else { return }
            
            Task { @MainActor in
                self.isPlaying = false
                Log.audio("[AudioEngineManager] Playback completed")
                self.playbackCompletion?()
                self.playbackCompletion = nil
            }
        })
        
        // Start the player node if not already playing.
        // TECHNICAL: play() must be called after scheduling or nothing plays.
        if !playerNode.isPlaying {
            playerNode.play()
        }
        
        isPlaying = true
        Log.audio("[AudioEngineManager] Playback started")
    }
    
    /// Stop current playback immediately.
    ///
    /// TECHNICAL: Stops the player node which halts audio output.
    /// Must be fast (<100ms) for interruption handling.
    ///
    /// PRODUCT: Called when user interrupts the AI by speaking.
    /// The AI should stop talking immediately so user can speak.
    public func stopPlayback() {
        guard isPlaying else {
            Log.audio("[AudioEngineManager] Not playing, skipping stopPlayback")
            return
        }
        
        Log.audio("[AudioEngineManager] Stopping playback immediately...")
        
        // Stop the player node (stops audio immediately).
        // TECHNICAL: stop() clears any scheduled buffers.
        playerNode.stop()
        
        // Reset state.
        isPlaying = false
        
        // Note: We don't call playbackCompletion here because the user
        // interrupted - completion is only for natural finish.
        playbackCompletion = nil
        
        Log.audio("[AudioEngineManager] Playback stopped")
    }
    
    // ========================================================================
    // MARK: - Private Helpers
    // ========================================================================
    
    /// Calculate RMS (root mean square) audio level from buffer.
    ///
    /// TECHNICAL: RMS gives a better approximation of perceived loudness
    /// than peak level. We iterate through the samples and calculate:
    /// RMS = sqrt(sum(sample^2) / count)
    ///
    /// - Parameter buffer: Audio buffer to analyze
    /// - Returns: RMS level (0.0 to ~1.0, can exceed 1.0 for loud signals)
    private func calculateRMSLevel(buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData else { return 0.0 }
        
        let channelCount = Int(buffer.format.channelCount)
        let frameLength = Int(buffer.frameLength)
        
        guard frameLength > 0 else { return 0.0 }
        
        var sum: Float = 0.0
        
        // Sum squares across all channels and frames.
        // TECHNICAL: For mono, there's only one channel.
        // For stereo, we average both channels.
        for channel in 0..<channelCount {
            let samples = channelData[channel]
            for frame in 0..<frameLength {
                let sample = samples[frame]
                sum += sample * sample
            }
        }
        
        // Calculate RMS.
        let rms = sqrt(sum / Float(frameLength * channelCount))
        
        // Clamp to reasonable range.
        // TECHNICAL: RMS can exceed 1.0 for very loud signals.
        // We clamp for consistent visualization.
        return min(rms * 2.0, 1.0)  // Scale up for better visibility
    }
    
    /// Smooth audio level for visualization.
    ///
    /// TECHNICAL: Uses exponential moving average (EMA) for smooth transitions.
    /// Formula: smoothed = alpha * new + (1 - alpha) * previous
    ///
    /// - Parameter newLevel: New audio level to incorporate
    /// - Returns: Smoothed audio level
    private func smoothAudioLevel(_ newLevel: Float) -> Float {
        // Apply exponential smoothing.
        let smoothed = audioLevelSmoothingFactor * newLevel +
                      (1.0 - audioLevelSmoothingFactor) * previousAudioLevel
        previousAudioLevel = smoothed
        return smoothed
    }
    
    /// Create AVAudioPCMBuffer from raw Data.
    ///
    /// TECHNICAL: Assumes data is raw PCM samples in the specified format.
    /// Copies data into a new buffer for playback.
    ///
    /// - Parameters:
    ///   - data: Raw audio data
    ///   - format: Format of the audio data
    /// - Returns: Buffer ready for playback, or nil if creation failed
    private func createPCMBuffer(from data: Data, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        // Calculate frame count based on data size and format.
        // TECHNICAL: For Float32 mono, each frame is 4 bytes.
        let bytesPerFrame = format.streamDescription.pointee.mBytesPerFrame
        guard bytesPerFrame > 0 else { return nil }
        
        let frameCount = AVAudioFrameCount(data.count) / AVAudioFrameCount(bytesPerFrame)
        
        // Create buffer with calculated capacity.
        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: format,
            frameCapacity: frameCount
        ) else {
            return nil
        }
        
        buffer.frameLength = frameCount
        
        // Copy data into buffer.
        // TECHNICAL: We need to copy into the buffer's audio channel data.
        data.withUnsafeBytes { (rawBuffer: UnsafeRawBufferPointer) in
            guard let baseAddress = rawBuffer.baseAddress else { return }
            
            if let channelData = buffer.floatChannelData {
                // Copy to first channel (mono or left channel of stereo).
                memcpy(channelData[0], baseAddress, data.count)
            }
        }
        
        return buffer
    }
    
    // ========================================================================
    // MARK: - Deinit
    // ========================================================================
    
    deinit {
        // Clean up resources.
        // TECHNICAL: Stop engine to release audio hardware.
        // We directly call stop() without checking isRunning to avoid actor isolation.
        audioEngine.stop()
        print("[AudioEngineManager] Deinitialized")
    }
}

// ============================================================================
// MARK: - Convenience Extension for Testing
// ============================================================================
/// Extension providing testing utilities for AudioEngineManager.
///
/// TECHNICAL: These methods help with unit testing audio functionality
/// without requiring actual hardware.
extension AudioEngineManager {
    
    /// Check if microphone permission is granted.
    ///
    /// TECHNICAL: Uses AVCaptureDevice authorization status.
    /// On macOS, this is separate from speech recognition permission.
    ///
    /// - Returns: True if permission is granted
    public static func hasMicrophonePermission() -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return true
        case .notDetermined, .restricted, .denied:
            return false
        @unknown default:
            return false
        }
    }
    
    /// Request microphone permission.
    ///
    /// TECHNICAL: Shows system permission dialog if not yet determined.
    /// Returns immediately with current status if already determined.
    ///
    /// - Returns: True if permission was granted
    public static func requestMicrophonePermission() async -> Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        
        switch status {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .audio)
        case .restricted, .denied:
            return false
        @unknown default:
            return false
        }
    }
}
