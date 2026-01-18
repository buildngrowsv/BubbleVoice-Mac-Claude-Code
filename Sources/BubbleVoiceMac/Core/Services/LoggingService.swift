//
//  LoggingService.swift
//  BubbleVoiceMac
//
//  Created: 2026-01-18
//
//  TECHNICAL: Centralized logging service using Apple's OSLog unified logging system.
//  Provides categorized logging for all major subsystems with consistent formatting
//  and privacy-aware data handling.
//
//  PRODUCT CONTEXT: Logging is critical for debugging voice AI applications where
//  timing, latency, and state transitions are complex. Categories align with the
//  major subsystems defined in TECHNICAL_SPEC Section 3 (High-Level Architecture).
//
//  WHY/BECAUSE: We use OSLog instead of print() or third-party loggers because:
//  1. OSLog integrates with Console.app for powerful filtering and analysis
//  2. OSLog has minimal performance overhead (designed for high-frequency logging)
//  3. OSLog supports privacy redaction for sensitive data (GDPR/privacy compliance)
//  4. OSLog logs persist across app restarts and can be exported for debugging
//
//  HISTORY:
//  - 2026-01-18: Initial implementation with 9 core categories
//  - 2026-01-18: Removed @MainActor - OSLog/Logger are fully thread-safe by design
//
//  SPEC REFERENCE: TECHNICAL_SPEC Section 2.4 - Development Tooling
//

import Foundation
import OSLog

// MARK: - Log Categories

/// **Technical**: Enumeration of all log categories in BubbleVoice Mac.
/// Each category corresponds to a major subsystem in the architecture.
///
/// **Why/Because**: Separate categories allow developers to filter logs in Console.app
/// by subsystem. For example, when debugging voice capture issues, you can filter
/// to only see "audio" category logs without noise from LLM or UI events.
///
/// **Product Context**: These categories map directly to the architecture diagram
/// in TECHNICAL_SPEC Figure 3.1 - System Architecture Overview.
public enum LogCategory: String, CaseIterable, Sendable {

    // ====================================================================
    // AUDIO SUBSYSTEM
    // ====================================================================
    /// Audio capture, processing, and playback operations
    /// - Includes: AVAudioEngine setup, buffer processing, format conversion
    /// - Includes: TTS audio playback, audio session management
    /// - Use for: Debugging "no audio" issues, buffer overflows, format mismatches
    case audio = "audio"

    // ====================================================================
    // SPEECH SUBSYSTEM
    // ====================================================================
    /// Speech recognition and transcription operations
    /// - Includes: Whisper inference, Apple Speech recognition, VAD
    /// - Includes: Transcription results, confidence scores, timing
    /// - Use for: Debugging transcription accuracy, latency issues
    case speech = "speech"

    // ====================================================================
    // LLM SUBSYSTEM
    // ====================================================================
    /// Large Language Model operations
    /// - Includes: Prompt construction, API calls, response streaming
    /// - Includes: Local model loading (MLX), token counting, context management
    /// - Use for: Debugging response quality, API errors, latency
    case llm = "llm"

    // ====================================================================
    // RAG SUBSYSTEM
    // ====================================================================
    /// Retrieval-Augmented Generation and memory operations
    /// - Includes: Embedding generation, vector search, context retrieval
    /// - Includes: Conversation summarization, memory persistence
    /// - Use for: Debugging "AI forgot context" issues, retrieval quality
    case rag = "rag"

    // ====================================================================
    // AGENT SUBSYSTEM
    // ====================================================================
    /// Agent system and tool execution operations
    /// - Includes: Tool registration, permission checks, execution flow
    /// - Includes: Agent state machine, task planning, result aggregation
    /// - Use for: Debugging agent behavior, tool failures, permission issues
    case agent = "agent"

    // ====================================================================
    // ARTIFACT SUBSYSTEM
    // ====================================================================
    /// Artifact generation and bubble UI operations
    /// - Includes: Code generation, markdown rendering, file operations
    /// - Includes: Bubble creation, layout, animations
    /// - Use for: Debugging artifact display, generation errors
    case artifact = "artifact"

    // ====================================================================
    // GENERAL/APP SUBSYSTEM
    // ====================================================================
    /// General application lifecycle and coordination
    /// - Includes: App launch, state changes, hotkey handling
    /// - Includes: Settings, permissions, menu bar
    /// - Use for: Debugging app startup, crashes, state issues
    case app = "app"

    // ====================================================================
    // NETWORK SUBSYSTEM
    // ====================================================================
    /// Network operations and API communication
    /// - Includes: HTTP requests, WebSocket connections, retry logic
    /// - Includes: Authentication, rate limiting, error handling
    /// - Use for: Debugging API failures, connectivity issues, timeouts
    case network = "network"

    // ====================================================================
    // PERFORMANCE SUBSYSTEM
    // ====================================================================
    /// Performance metrics and timing measurements
    /// - Includes: Latency measurements, memory usage, CPU profiling
    /// - Includes: Frame drops, audio glitches, inference time
    /// - Use for: Debugging performance issues, optimizing latency
    case performance = "performance"
}

// MARK: - LoggingService

/// **Technical**: Central logging service providing structured, categorized logging
/// with privacy-aware formatting and signpost integration for performance tracing.
///
/// **Why/Because**: A class with static loggers ensures consistent logging behavior
/// across the app. We use stored Logger instances (one per category) because creating
/// Logger instances has overhead and should be done once at initialization.
///
/// **Product Context**: Good logging is essential for supporting users. When a user
/// reports "the AI stopped responding", we can ask them to export logs from Console.app
/// and quickly diagnose whether it was audio capture, transcription, network, or LLM.
///
/// **Thread Safety**: OSLog and Logger are fully thread-safe by design. All methods
/// can be called from any thread without additional synchronization. We intentionally
/// do NOT use @MainActor because logging must be fast from any context.
///
/// **SPEC REFERENCE**: TECHNICAL_SPEC Section 2.4 - Development Tooling
public final class LoggingService: Sendable {

    // ====================================================================
    // SINGLETON
    // ====================================================================
    /// Shared singleton instance
    /// WHY: Logging should be globally accessible without dependency injection
    /// THREAD SAFETY: The singleton pattern with static let is thread-safe in Swift
    public static let shared = LoggingService()

    // ====================================================================
    // PROPERTIES
    // ====================================================================

    /// Subsystem identifier for all logs (bundle identifier)
    /// WHY: OSLog uses subsystem to group logs from the same app in Console.app
    private let subsystem = "com.bubblevoice.mac"

    /// Dictionary of OSLog instances, one per category
    /// WHY: OSLog instances are cached because creating them has overhead
    /// BECAUSE: We create all of them at init time, dictionary never mutates after
    /// THREAD SAFETY: Dictionary is only written during init, then only read
    private let loggers: [LogCategory: Logger]

    // ====================================================================
    // INITIALIZATION
    // ====================================================================

    /// **Technical**: Private initializer for singleton pattern.
    /// Pre-creates loggers for all categories.
    ///
    /// **Why/Because**: Creating Logger instances has some overhead, so we
    /// pre-create them at startup rather than on first log call.
    private init() {
        // Pre-create loggers for all categories
        var tempLoggers: [LogCategory: Logger] = [:]
        for category in LogCategory.allCases {
            tempLoggers[category] = Logger(subsystem: subsystem, category: category.rawValue)
        }
        self.loggers = tempLoggers
    }

    // ====================================================================
    // CORE LOGGING METHODS
    // ====================================================================

    /// **Technical**: Primary logging method with full control over all parameters.
    ///
    /// **Parameters**:
    /// - category: Which subsystem this log belongs to
    /// - level: Severity level (debug, info, default, error, fault)
    /// - message: The log message (supports string interpolation)
    /// - file: Source file (auto-filled)
    /// - function: Function name (auto-filled)
    /// - line: Line number (auto-filled)
    ///
    /// **Why/Because**: OSLogType determines:
    /// - debug: Verbose, not persisted by default
    /// - info: Helpful for debugging, persisted short-term
    /// - default: Default level, always persisted
    /// - error: Errors that are recoverable
    /// - fault: Critical errors, includes stack trace
    ///
    /// **Thread Safety**: Safe to call from any thread (OSLog is thread-safe)
    public func log(
        _ category: LogCategory,
        level: OSLogType = .info,
        _ message: String,
        file: String = #file,
        function: String = #function,
        line: Int = #line
    ) {
        // Format: [Function:Line] Message
        // WHY: Including function and line helps developers quickly locate log source
        let formattedMessage = "[\(function):\(line)] \(message)"

        // Get logger for this category
        // SAFETY: All loggers are pre-created in init, this should never fail
        guard let logger = loggers[category] else {
            // Fallback: print to console if somehow missing (should never happen)
            print("[BubbleVoice:\(category.rawValue)] \(formattedMessage)")
            return
        }

        // Log with appropriate level
        // WHY: Different levels have different persistence and visibility in Console.app
        // - debug: Only visible when debug mode enabled in Console
        // - info: Visible by default, persisted short-term
        // - default (notice): Always persisted, standard severity
        // - error: Highlighted in Console, for recoverable errors
        // - fault: Highest severity, includes stack trace, for critical failures
        switch level {
        case .debug:
            logger.debug("\(formattedMessage, privacy: .public)")
        case .info:
            logger.info("\(formattedMessage, privacy: .public)")
        case .error:
            logger.error("\(formattedMessage, privacy: .public)")
        case .fault:
            logger.fault("\(formattedMessage, privacy: .public)")
        default:
            // Covers .default and any other cases
            logger.log(level: level, "\(formattedMessage, privacy: .public)")
        }
    }

    // ====================================================================
    // CONVENIENCE METHODS BY CATEGORY
    // ====================================================================
    // WHY: These provide a cleaner API than passing category every time
    // BECAUSE: Most code knows which subsystem it belongs to and can use
    // the appropriate convenience method directly

    /// Log to the audio category
    /// Use for: Audio capture, playback, format conversion, buffer operations
    public func audio(_ message: String, level: OSLogType = .info,
                      file: String = #file, function: String = #function, line: Int = #line) {
        log(.audio, level: level, message, file: file, function: function, line: line)
    }

    /// Log to the speech category
    /// Use for: Transcription, VAD, speech recognition results
    public func speech(_ message: String, level: OSLogType = .info,
                       file: String = #file, function: String = #function, line: Int = #line) {
        log(.speech, level: level, message, file: file, function: function, line: line)
    }

    /// Log to the LLM category
    /// Use for: Prompt construction, model inference, response handling
    public func llm(_ message: String, level: OSLogType = .info,
                    file: String = #file, function: String = #function, line: Int = #line) {
        log(.llm, level: level, message, file: file, function: function, line: line)
    }

    /// Log to the RAG category
    /// Use for: Embeddings, vector search, memory operations
    public func rag(_ message: String, level: OSLogType = .info,
                    file: String = #file, function: String = #function, line: Int = #line) {
        log(.rag, level: level, message, file: file, function: function, line: line)
    }

    /// Log to the agent category
    /// Use for: Tool execution, agent state, permissions
    public func agent(_ message: String, level: OSLogType = .info,
                      file: String = #file, function: String = #function, line: Int = #line) {
        log(.agent, level: level, message, file: file, function: function, line: line)
    }

    /// Log to the artifact category
    /// Use for: Code generation, markdown, bubble UI
    public func artifact(_ message: String, level: OSLogType = .info,
                         file: String = #file, function: String = #function, line: Int = #line) {
        log(.artifact, level: level, message, file: file, function: function, line: line)
    }

    /// Log to the app category
    /// Use for: App lifecycle, settings, general operations
    public func app(_ message: String, level: OSLogType = .info,
                    file: String = #file, function: String = #function, line: Int = #line) {
        log(.app, level: level, message, file: file, function: function, line: line)
    }

    /// Log to the network category
    /// Use for: API calls, connectivity, authentication
    public func network(_ message: String, level: OSLogType = .info,
                        file: String = #file, function: String = #function, line: Int = #line) {
        log(.network, level: level, message, file: file, function: function, line: line)
    }

    /// Log to the performance category
    /// Use for: Latency measurements, profiling, metrics
    public func performance(_ message: String, level: OSLogType = .info,
                            file: String = #file, function: String = #function, line: Int = #line) {
        log(.performance, level: level, message, file: file, function: function, line: line)
    }

    // ====================================================================
    // CONVENIENCE METHODS BY LEVEL
    // ====================================================================
    // WHY: Sometimes you want to log at a specific level regardless of category

    /// Log a debug message (verbose, not persisted by default)
    public func debug(_ category: LogCategory, _ message: String,
                      file: String = #file, function: String = #function, line: Int = #line) {
        log(category, level: .debug, message, file: file, function: function, line: line)
    }

    /// Log an info message (standard logging, persisted short-term)
    public func info(_ category: LogCategory, _ message: String,
                     file: String = #file, function: String = #function, line: Int = #line) {
        log(category, level: .info, message, file: file, function: function, line: line)
    }

    /// Log an error message (recoverable errors)
    public func error(_ category: LogCategory, _ message: String,
                      file: String = #file, function: String = #function, line: Int = #line) {
        log(category, level: .error, message, file: file, function: function, line: line)
    }

    /// Log a fault message (critical errors, includes stack trace)
    public func fault(_ category: LogCategory, _ message: String,
                      file: String = #file, function: String = #function, line: Int = #line) {
        log(category, level: .fault, message, file: file, function: function, line: line)
    }
}

// MARK: - Global Convenience

/// **Technical**: Global shorthand for accessing the shared LoggingService.
///
/// **Why/Because**: Typing `LoggingService.shared.audio("...")` is verbose.
/// This global constant allows `Log.audio("...")` which is much cleaner.
///
/// **Thread Safety**: LoggingService.shared is a static let, safe to access anywhere.
///
/// **Usage**:
/// ```swift
/// Log.audio("Audio engine started")
/// Log.speech("Transcription complete: \(text)", level: .debug)
/// Log.error(.llm, "API request failed: \(error)")
/// ```
public let Log = LoggingService.shared

// MARK: - Performance Tracing

/// **Technical**: Extension providing simple performance timing utilities.
///
/// **Why/Because**: Voice AI latency is critical. These helpers make it easy
/// to measure and log timing for any operation.
///
/// **Product Context**: Our target latencies from PRD:
/// - Speech-to-text: <500ms
/// - LLM first token: <200ms
/// - Interruption response: <100ms
///
/// These utilities help us verify we're meeting those targets.
extension LoggingService {

    /// **Technical**: Measures the execution time of a synchronous closure and logs it.
    ///
    /// **Parameters**:
    /// - name: A name for this measurement (appears in log)
    /// - category: Which category this measurement belongs to
    /// - operation: The closure to measure
    ///
    /// **Returns**: The result of the closure
    ///
    /// **Usage**:
    /// ```swift
    /// let result = Log.measure("inference", category: .llm) {
    ///     model.generate(prompt)
    /// }
    /// ```
    public func measure<T>(
        _ name: String,
        category: LogCategory,
        operation: () throws -> T
    ) rethrows -> T {
        let start = CFAbsoluteTimeGetCurrent()
        let result = try operation()
        let elapsed = (CFAbsoluteTimeGetCurrent() - start) * 1000 // Convert to ms
        log(.performance, level: .info, "\(name) completed in \(String(format: "%.2f", elapsed))ms")
        return result
    }

    /// **Technical**: Async version of measure for async operations.
    ///
    /// **Parameters**:
    /// - name: A name for this measurement (appears in log)
    /// - category: Which category this measurement belongs to
    /// - operation: The async closure to measure
    ///
    /// **Returns**: The result of the closure
    public func measureAsync<T>(
        _ name: String,
        category: LogCategory,
        operation: () async throws -> T
    ) async rethrows -> T {
        let start = CFAbsoluteTimeGetCurrent()
        let result = try await operation()
        let elapsed = (CFAbsoluteTimeGetCurrent() - start) * 1000 // Convert to ms
        log(.performance, level: .info, "\(name) completed in \(String(format: "%.2f", elapsed))ms")
        return result
    }

    /// **Technical**: Simple timing logger for manual start/end timing.
    ///
    /// **Returns**: The current time in seconds (CFAbsoluteTime)
    ///
    /// **Usage**:
    /// ```swift
    /// let start = Log.startTiming()
    /// // ... do work ...
    /// Log.endTiming(start, name: "my operation", category: .speech)
    /// ```
    public func startTiming() -> CFAbsoluteTime {
        return CFAbsoluteTimeGetCurrent()
    }

    /// **Technical**: Logs the elapsed time since startTiming() was called.
    ///
    /// **Parameters**:
    /// - start: The value returned from startTiming()
    /// - name: A name for this measurement
    /// - category: Which category this measurement belongs to
    public func endTiming(_ start: CFAbsoluteTime, name: String, category: LogCategory) {
        let elapsed = (CFAbsoluteTimeGetCurrent() - start) * 1000 // Convert to ms
        log(.performance, level: .info, "\(name) completed in \(String(format: "%.2f", elapsed))ms")
    }
}
