// ============================================================================
// MacOSTTSProvider.swift - macOS Say Command TTS Provider
// ============================================================================
//
// TECHNICAL: Implements TTSProvider protocol using macOS `say` command.
// The `say` command is a built-in macOS utility that provides text-to-speech
// using Apple's high-quality voices.
//
// PRODUCT CONTEXT: macOS TTS offers:
// - Zero cost (built-in, no API fees)
// - Works offline (no internet required)
// - High quality voices (especially newer neural voices)
// - Fast synthesis (local processing)
// - Privacy (data never leaves device)
//
// WHY SAY COMMAND: User specifically requested "say" commands, not NSSpeechSynthesizer.
// The `say` command is simpler, more reliable, and easier to debug than the API.
//
// BECAUSE: `say` command advantages:
// - Direct CLI interface (no complex API)
// - Can output to file (easy audio data capture)
// - Supports all system voices
// - Well-documented and stable
// - Easy to test manually in terminal
//
// USAGE:
// ```bash
// # List voices
// say -v '?'
//
// # Synthesize to file
// say -v Samantha -o output.aiff "Hello world"
//
// # Adjust rate
// say -v Samantha -r 200 "Faster speech"
// ```
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.4.2
//
// HISTORY:
// - 2026-01-18: Initial implementation for Phase 4.2
// - Using macOS `say` command instead of NSSpeechSynthesizer per user request
//
// ============================================================================

import Foundation
import AVFoundation

// ============================================================================
// MARK: - MacOSTTSProvider
// ============================================================================
/// macOS `say` command implementation of TTSProvider.
///
/// TECHNICAL: Uses Process to execute `say` command, captures audio output
/// to temporary file, loads into Data, converts format for AudioEngineManager.
///
/// PRODUCT: Provides free, high-quality, offline TTS using macOS system voices.
///
/// DATE: 2026-01-18
public actor MacOSTTSProvider: TTSProvider {
    
    // ========================================================================
    // MARK: - Configuration
    // ========================================================================
    
    /// Default voice to use if none specified.
    ///
    /// TECHNICAL: "Samantha" is a high-quality US English voice available
    /// on all modern macOS systems.
    ///
    /// PRODUCT: Provides consistent default experience.
    private let defaultVoiceName = "Samantha"
    
    /// Default speech rate (words per minute).
    ///
    /// TECHNICAL: macOS default is 175 WPM. We use 200 for slightly faster,
    /// more natural conversation pace.
    ///
    /// PRODUCT: Faster rate feels more responsive in conversation.
    private let defaultRate: Int = 200
    
    /// Temporary directory for audio files.
    ///
    /// TECHNICAL: `say` outputs to AIFF files. We store them temporarily,
    /// load into memory, then delete.
    private let tempDirectory: URL
    
    // ========================================================================
    // MARK: - State
    // ========================================================================
    
    /// Cached list of available voices.
    ///
    /// TECHNICAL: Fetched once on first access, then cached.
    /// Voices don't change during app lifetime.
    private var cachedVoices: [TTSVoice]?
    
    /// Default voice object.
    ///
    /// TECHNICAL: Lazy-loaded from available voices.
    private var defaultVoice: TTSVoice?
    
    // ========================================================================
    // MARK: - TTSProvider Protocol
    // ========================================================================
    
    public let id = "macos"
    public let name = "macOS Voices"
    
    public var isAvailable: Bool {
        get async {
            // Check if `say` command exists
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
            process.arguments = ["say"]
            
            do {
                try process.run()
                process.waitUntilExit()
                return process.terminationStatus == 0
            } catch {
                return false
            }
        }
    }
    
    public var availableVoices: [TTSVoice] {
        get async {
            if let cached = cachedVoices {
                return cached
            }
            
            // Fetch voices from `say -v '?'`
            let voices = await fetchAvailableVoices()
            cachedVoices = voices
            return voices
        }
    }
    
    // ========================================================================
    // MARK: - Initialization
    // ========================================================================
    
    /// Initialize macOS TTS provider.
    ///
    /// TECHNICAL: Creates temporary directory for audio files.
    public init() {
        // Create temp directory in system temp
        self.tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BubbleVoiceTTS", isDirectory: true)
        
        // Create directory if it doesn't exist
        try? FileManager.default.createDirectory(
            at: tempDirectory,
            withIntermediateDirectories: true
        )
        
        Log.app("[MacOSTTSProvider] Initialized")
    }
    
    // ========================================================================
    // MARK: - Synthesis Methods
    // ========================================================================
    
    public func synthesize(
        text: String,
        voice: TTSVoice? = nil,
        speed: Double = 1.0
    ) async throws -> TTSResult {
        Log.app("[MacOSTTSProvider] Synthesizing \(text.count) characters...")
        
        // Validate text
        guard !text.isEmpty else {
            throw TTSError.synthesisFailed(
                provider: id,
                reason: "Empty text"
            )
        }
        
        // Get voice to use
        let voiceToUse: TTSVoice
        if let providedVoice = voice {
            voiceToUse = providedVoice
        } else {
            voiceToUse = await getDefaultVoice()
        }
        
        // Calculate speech rate
        // TECHNICAL: speed 1.0 = 200 WPM, speed 0.5 = 100 WPM, speed 2.0 = 400 WPM
        let rate = Int(Double(defaultRate) * speed)
        
        // Generate unique filename
        let filename = "tts_\(UUID().uuidString).aiff"
        let outputURL = tempDirectory.appendingPathComponent(filename)
        
        // Execute `say` command
        // TECHNICAL: say -v VoiceName -r Rate -o OutputFile "Text"
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        process.arguments = [
            "-v", voiceToUse.name,
            "-r", String(rate),
            "-o", outputURL.path,
            text
        ]
        
        Log.app("[MacOSTTSProvider] Executing: say -v \(voiceToUse.name) -r \(rate) -o \(filename)")
        
        do {
            try process.run()
            process.waitUntilExit()
            
            guard process.terminationStatus == 0 else {
                throw TTSError.synthesisFailed(
                    provider: id,
                    reason: "say command failed with status \(process.terminationStatus)"
                )
            }
        } catch {
            throw TTSError.synthesisFailed(
                provider: id,
                reason: "Failed to execute say command: \(error.localizedDescription)"
            )
        }
        
        // Load audio file
        guard FileManager.default.fileExists(atPath: outputURL.path) else {
            throw TTSError.synthesisFailed(
                provider: id,
                reason: "Audio file not created"
            )
        }
        
        // Read audio file into AVAudioFile
        let audioFile: AVAudioFile
        do {
            audioFile = try AVAudioFile(forReading: outputURL)
        } catch {
            // Clean up file
            try? FileManager.default.removeItem(at: outputURL)
            throw TTSError.synthesisFailed(
                provider: id,
                reason: "Failed to read audio file: \(error.localizedDescription)"
            )
        }
        
        // Get audio format and duration
        let format = audioFile.processingFormat
        let frameCount = AVAudioFrameCount(audioFile.length)
        let duration = Double(audioFile.length) / format.sampleRate
        
        // Read audio data into buffer
        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: format,
            frameCapacity: frameCount
        ) else {
            try? FileManager.default.removeItem(at: outputURL)
            throw TTSError.synthesisFailed(
                provider: id,
                reason: "Failed to create audio buffer"
            )
        }
        
        do {
            try audioFile.read(into: buffer)
        } catch {
            try? FileManager.default.removeItem(at: outputURL)
            throw TTSError.synthesisFailed(
                provider: id,
                reason: "Failed to read audio data: \(error.localizedDescription)"
            )
        }
        
        // Convert buffer to Data
        // TECHNICAL: We need to convert AVAudioPCMBuffer to Data for storage
        guard let audioData = bufferToData(buffer: buffer) else {
            try? FileManager.default.removeItem(at: outputURL)
            throw TTSError.synthesisFailed(
                provider: id,
                reason: "Failed to convert audio buffer to data"
            )
        }
        
        // Clean up temporary file
        try? FileManager.default.removeItem(at: outputURL)
        
        Log.app("[MacOSTTSProvider] Generated \(duration)s of audio (\(audioData.count) bytes)")
        
        // Create result
        return TTSResult(
            audioData: audioData,
            format: format,
            duration: duration,
            voice: voiceToUse
        )
    }
    
    // ========================================================================
    // MARK: - Private Methods
    // ========================================================================
    
    /// Fetch available voices from `say -v '?'`.
    ///
    /// TECHNICAL: Parses output of `say -v '?'` which lists all system voices.
    /// Format: "VoiceName    language    # Description"
    ///
    /// - Returns: Array of TTSVoice objects
    private func fetchAvailableVoices() async -> [TTSVoice] {
        Log.app("[MacOSTTSProvider] Fetching available voices...")
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        process.arguments = ["-v", "?"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            guard let output = String(data: data, encoding: .utf8) else {
                Log.app("[MacOSTTSProvider] ⚠️ Failed to parse voice list")
                return []
            }
            
            // Parse voice list
            // Format: "Samantha             en_US    # Hello, my name is Samantha. ..."
            var voices: [TTSVoice] = []
            
            for line in output.components(separatedBy: .newlines) {
                guard !line.isEmpty else { continue }
                
                // Split on whitespace
                let components = line.components(separatedBy: .whitespaces)
                    .filter { !$0.isEmpty }
                
                guard components.count >= 2 else { continue }
                
                let name = components[0]
                let language = components[1]
                
                // Determine gender from voice name (heuristic)
                // TECHNICAL: macOS doesn't provide gender info, we infer from common names
                let gender = inferGender(from: name)
                
                let voice = TTSVoice(
                    id: "com.apple.voice.\(language).\(name)",
                    name: name,
                    language: language,
                    gender: gender,
                    quality: "standard"
                )
                
                voices.append(voice)
            }
            
            Log.app("[MacOSTTSProvider] Found \(voices.count) voices")
            return voices
            
        } catch {
            Log.app("[MacOSTTSProvider] ❌ Failed to fetch voices: \(error)")
            return []
        }
    }
    
    /// Get default voice.
    ///
    /// TECHNICAL: Returns cached default voice or finds it from available voices.
    ///
    /// - Returns: Default TTSVoice
    private func getDefaultVoice() async -> TTSVoice {
        if let cached = defaultVoice {
            return cached
        }
        
        let voices = await availableVoices
        
        // Find default voice by name
        if let voice = voices.first(where: { $0.name == defaultVoiceName }) {
            defaultVoice = voice
            return voice
        }
        
        // Fallback to first English voice
        if let voice = voices.first(where: { $0.language.hasPrefix("en") }) {
            defaultVoice = voice
            return voice
        }
        
        // Fallback to any voice
        if let voice = voices.first {
            defaultVoice = voice
            return voice
        }
        
        // Last resort: create a default voice object
        let fallback = TTSVoice(
            id: "com.apple.voice.en_US.Samantha",
            name: defaultVoiceName,
            language: "en_US",
            gender: "female",
            quality: "standard"
        )
        defaultVoice = fallback
        return fallback
    }
    
    /// Infer gender from voice name.
    ///
    /// TECHNICAL: Uses heuristics based on common voice names.
    /// Not perfect but better than nothing.
    ///
    /// - Parameter name: Voice name
    /// - Returns: Gender string or nil
    private func inferGender(from name: String) -> String? {
        let femaleNames = ["Samantha", "Victoria", "Kate", "Susan", "Karen", "Moira", "Fiona", "Tessa", "Veena", "Kyoko", "Mei-Jia", "Sin-ji"]
        let maleNames = ["Alex", "Daniel", "Fred", "Tom", "Ralph", "Bruce", "Jorge", "Diego", "Xander"]
        
        if femaleNames.contains(name) {
            return "female"
        } else if maleNames.contains(name) {
            return "male"
        }
        
        return nil
    }
    
    /// Convert AVAudioPCMBuffer to Data.
    ///
    /// TECHNICAL: Extracts PCM audio data from buffer for storage/transmission.
    ///
    /// - Parameter buffer: Audio buffer
    /// - Returns: Audio data or nil if conversion fails
    private func bufferToData(buffer: AVAudioPCMBuffer) -> Data? {
        guard let channelData = buffer.floatChannelData else {
            return nil
        }
        
        let channelCount = Int(buffer.format.channelCount)
        let frameLength = Int(buffer.frameLength)
        let bytesPerFrame = Int(buffer.format.streamDescription.pointee.mBytesPerFrame)
        
        var data = Data(capacity: frameLength * bytesPerFrame)
        
        // Convert float samples to Data
        // TECHNICAL: AVAudioPCMBuffer uses float samples, we convert to bytes
        for frame in 0..<frameLength {
            for channel in 0..<channelCount {
                let sample = channelData[channel][frame]
                var sampleBytes = sample
                data.append(Data(bytes: &sampleBytes, count: MemoryLayout<Float>.size))
            }
        }
        
        return data
    }
}

// ============================================================================
// MARK: - Cleanup
// ============================================================================
/// Extension for cleanup operations.
extension MacOSTTSProvider {
    
    /// Clean up temporary files.
    ///
    /// TECHNICAL: Removes all temporary audio files from temp directory.
    /// Should be called on app termination.
    public func cleanup() async {
        Log.app("[MacOSTTSProvider] Cleaning up temporary files...")
        
        do {
            let files = try FileManager.default.contentsOfDirectory(
                at: tempDirectory,
                includingPropertiesForKeys: nil
            )
            
            for file in files where file.pathExtension == "aiff" {
                try? FileManager.default.removeItem(at: file)
            }
            
            Log.app("[MacOSTTSProvider] Cleaned up \(files.count) files")
        } catch {
            Log.app("[MacOSTTSProvider] ⚠️ Cleanup failed: \(error)")
        }
    }
}
