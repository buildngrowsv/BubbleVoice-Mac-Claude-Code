// ============================================================================
// TTSProviderProtocol.swift - Abstraction for TTS Providers
// ============================================================================
//
// TECHNICAL: Defines a protocol that all TTS providers must implement.
// This allows the app to work with macOS say command, cloud TTS services,
// or future local TTS models through a unified interface.
//
// PRODUCT CONTEXT: Users want flexibility in voice selection:
// - Quality (natural vs robotic)
// - Speed (fast generation vs high quality)
// - Cost (local is free, cloud costs money)
// - Availability (local works offline)
//
// WHY A PROTOCOL: Without abstraction:
// - Hard to switch TTS providers
// - Can't compare voice quality
// - Code duplication across implementations
// - Difficult to add new providers
//
// BECAUSE: Protocol-oriented design enables:
// - Swap TTS providers at runtime
// - Easy voice selection
// - Future-proof (new providers just implement protocol)
// - Consistent error handling
//
// ARCHITECTURE:
// ```
// ConversationOrchestrator
//   ↓
// TTSRouter (selects provider)
//   ↓
// TTSProvider (protocol)
//   ↓
// ┌─────────────┬──────────────┬─────────────┐
// │  macOS Say  │  Cloud TTS   │  Local MLX  │
// │  Provider   │   Provider   │  Provider   │
// └─────────────┴──────────────┴─────────────┘
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.4.1
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 4.1
// - Protocol design from Accountability app patterns
//
// ============================================================================

import Foundation
import AVFoundation

// ============================================================================
// MARK: - TTSProvider Protocol
// ============================================================================
/// Protocol that all TTS providers must implement.
///
/// TECHNICAL: Defines the contract for synthesizing speech from text.
/// Returns audio data that can be played through AudioEngineManager.
///
/// PRODUCT: Allows users to choose their preferred voice or let the
/// app automatically select the best available option.
///
/// DATE: 2026-01-18
public protocol TTSProvider: Actor {
    
    // ========================================================================
    // MARK: - Provider Metadata
    // ========================================================================
    
    /// Unique identifier for this provider (e.g., "macos", "elevenlabs").
    ///
    /// TECHNICAL: Used by TTSRouter to select and track providers.
    var id: String { get }
    
    /// Human-readable name (e.g., "macOS Voices", "ElevenLabs").
    ///
    /// PRODUCT: Displayed in settings UI for provider selection.
    var name: String { get }
    
    /// Whether this provider is currently available.
    ///
    /// TECHNICAL: Checks if voices are available, API key is set, etc.
    /// Used by TTSRouter to skip unavailable providers.
    var isAvailable: Bool { get async }
    
    /// Available voices for this provider.
    ///
    /// TECHNICAL: Returns list of voices that can be used for synthesis.
    /// May be cached or fetched dynamically.
    ///
    /// PRODUCT: Allows users to preview and select voices.
    var availableVoices: [TTSVoice] { get async }
    
    // ========================================================================
    // MARK: - Synthesis Methods
    // ========================================================================
    
    /// Synthesize speech from text.
    ///
    /// TECHNICAL: Converts text to audio data. Returns complete audio
    /// that can be played through AudioEngineManager.
    ///
    /// PRODUCT: Used when we need the complete audio before playing
    /// (e.g., for caching in TimerManager).
    ///
    /// - Parameters:
    ///   - text: Text to synthesize
    ///   - voice: Voice to use (optional, uses default if nil)
    ///   - speed: Speech rate (0.5-2.0, 1.0 = normal)
    /// - Returns: TTSResult with audio data and metadata
    /// - Throws: TTSError if synthesis fails
    func synthesize(
        text: String,
        voice: TTSVoice?,
        speed: Double
    ) async throws -> TTSResult
}

// ============================================================================
// MARK: - TTSVoice
// ============================================================================
/// Represents a TTS voice.
///
/// TECHNICAL: Describes a voice that can be used for synthesis.
/// Contains metadata for display and selection.
///
/// PRODUCT: Users can browse and select voices in settings.
///
/// DATE: 2026-01-18
public struct TTSVoice: Codable, Identifiable, Hashable, Sendable {
    
    /// Unique identifier for this voice.
    ///
    /// TECHNICAL: Provider-specific ID (e.g., "com.apple.voice.compact.en-US.Samantha").
    public let id: String
    
    /// Human-readable name (e.g., "Samantha", "Alloy").
    ///
    /// PRODUCT: Displayed in voice selection UI.
    public let name: String
    
    /// Language code (e.g., "en-US", "es-ES").
    ///
    /// TECHNICAL: ISO 639-1 language code with optional region.
    public let language: String
    
    /// Gender (optional, e.g., "male", "female", "neutral").
    ///
    /// PRODUCT: Helps users find voices they prefer.
    public let gender: String?
    
    /// Voice quality description (optional, e.g., "premium", "standard").
    ///
    /// PRODUCT: Indicates voice quality tier.
    public let quality: String?
    
    /// Initialize a TTS voice.
    public init(
        id: String,
        name: String,
        language: String,
        gender: String? = nil,
        quality: String? = nil
    ) {
        self.id = id
        self.name = name
        self.language = language
        self.gender = gender
        self.quality = quality
    }
}

// ============================================================================
// MARK: - TTSResult
// ============================================================================
/// Result of TTS synthesis.
///
/// TECHNICAL: Contains audio data and metadata needed for playback.
/// Audio data is in a format compatible with AudioEngineManager.
///
/// DATE: 2026-01-18
public struct TTSResult: Sendable {
    
    /// Audio data (PCM or compressed format).
    ///
    /// TECHNICAL: Can be PCM data or compressed (MP3, AAC, etc.).
    /// AudioEngineManager will handle format conversion if needed.
    public let audioData: Data
    
    /// Audio format description.
    ///
    /// TECHNICAL: Describes sample rate, channels, bit depth, etc.
    /// Used by AudioEngineManager to configure playback.
    public let format: AVAudioFormat
    
    /// Duration of audio in seconds.
    ///
    /// TECHNICAL: Calculated from audio data length and format.
    /// Used for UI progress indicators.
    public let duration: TimeInterval
    
    /// Voice used for synthesis.
    ///
    /// TECHNICAL: Records which voice was actually used.
    /// Useful for logging and debugging.
    public let voice: TTSVoice
    
    /// Initialize a TTS result.
    public init(
        audioData: Data,
        format: AVAudioFormat,
        duration: TimeInterval,
        voice: TTSVoice
    ) {
        self.audioData = audioData
        self.format = format
        self.duration = duration
        self.voice = voice
    }
}

// ============================================================================
// MARK: - TTSError
// ============================================================================
/// Errors that can occur during TTS operations.
///
/// TECHNICAL: Standardized error types across all providers.
/// Makes error handling consistent.
public enum TTSError: Error, LocalizedError {
    
    /// Provider is not available (no voices, API key missing, etc.).
    case providerUnavailable(provider: String, reason: String)
    
    /// Voice not found or not supported.
    case voiceNotFound(provider: String, voiceId: String)
    
    /// Text is too long for synthesis.
    case textTooLong(provider: String, maxLength: Int)
    
    /// API authentication failed.
    case authenticationFailed(provider: String)
    
    /// API rate limit exceeded.
    case rateLimitExceeded(provider: String, retryAfter: TimeInterval?)
    
    /// Request timed out.
    case timeout(provider: String)
    
    /// Network error.
    case networkError(provider: String, underlying: Error)
    
    /// API returned an error.
    case apiError(provider: String, statusCode: Int, message: String)
    
    /// Audio format not supported.
    case unsupportedFormat(provider: String, format: String)
    
    /// Synthesis failed.
    case synthesisFailed(provider: String, reason: String)
    
    /// Unknown error.
    case unknown(provider: String, underlying: Error)
    
    public var errorDescription: String? {
        switch self {
        case .providerUnavailable(let provider, let reason):
            return "\(provider) TTS is unavailable: \(reason)"
        case .voiceNotFound(let provider, let voiceId):
            return "\(provider) voice '\(voiceId)' not found"
        case .textTooLong(let provider, let maxLength):
            return "Text too long for \(provider) (max: \(maxLength) characters)"
        case .authenticationFailed(let provider):
            return "\(provider) TTS authentication failed. Please check your API key."
        case .rateLimitExceeded(let provider, let retryAfter):
            if let retry = retryAfter {
                return "\(provider) TTS rate limit exceeded. Retry after \(Int(retry)) seconds."
            }
            return "\(provider) TTS rate limit exceeded. Please try again later."
        case .timeout(let provider):
            return "\(provider) TTS request timed out. Please try again."
        case .networkError(let provider, let error):
            return "\(provider) TTS network error: \(error.localizedDescription)"
        case .apiError(let provider, let code, let message):
            return "\(provider) TTS API error (\(code)): \(message)"
        case .unsupportedFormat(let provider, let format):
            return "\(provider) does not support audio format: \(format)"
        case .synthesisFailed(let provider, let reason):
            return "\(provider) TTS synthesis failed: \(reason)"
        case .unknown(let provider, let error):
            return "\(provider) TTS error: \(error.localizedDescription)"
        }
    }
}

// ============================================================================
// MARK: - Default Parameter Values
// ============================================================================
/// Extension providing default parameter values for convenience.
extension TTSProvider {
    
    /// Synthesize with default parameters.
    public func synthesize(text: String) async throws -> TTSResult {
        return try await synthesize(
            text: text,
            voice: nil,
            speed: 1.0
        )
    }
    
    /// Synthesize with specific voice.
    public func synthesize(text: String, voice: TTSVoice) async throws -> TTSResult {
        return try await synthesize(
            text: text,
            voice: voice,
            speed: 1.0
        )
    }
}
