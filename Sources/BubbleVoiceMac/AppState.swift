// ============================================================================
// AppState.swift - Global Application State
// ============================================================================
//
// **Technical**: ObservableObject containing global application state that is
// shared across all views via @EnvironmentObject. Uses @MainActor for thread-safe
// UI updates.
//
// **Dependencies**:
// - SwiftUI: For ObservableObject and @Published property wrappers
// - Combine: Implicitly used by ObservableObject for change publishing
// - Future: Will be injected into ConversationOrchestrator, LLMRouter, etc.
//
// **Why single AppState**: Centralizing global state in one object:
// 1. Makes state easy to inject via @EnvironmentObject
// 2. Provides single source of truth for app-wide settings
// 3. Simplifies state persistence (save one object)
// 4. Enables easy testing (inject mock state)
//
// **What belongs here**: Only truly global state that multiple unrelated views need:
// - User preferences (LLM provider selection, voice settings)
// - Authentication state (API keys availability)
// - App lifecycle state (is ready, is processing)
//
// **What doesn't belong here**: Component-specific state should live in dedicated
// managers (ConversationOrchestrator, TimerManager, etc.) to keep AppState lean.
//
// **Product Context**: AppState represents the user's configuration and current
// session. It persists preferences between launches and coordinates high-level
// app behavior like provider selection and feature toggles.
//
// **Thread Safety**: @MainActor ensures all published property changes happen
// on main thread, preventing SwiftUI update crashes.
//
// **History**:
// - 2026-01-18: Initial creation for Phase 0 project setup
//
// **Spec Reference**: TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 3.3
// ============================================================================

import SwiftUI
import Combine

// ============================================================================
// MARK: - AppState
// ============================================================================

/// **Technical**: Global application state container using ObservableObject.
/// Views subscribe to changes via @EnvironmentObject or @ObservedObject.
///
/// **Why @MainActor**: All @Published properties trigger SwiftUI view updates,
/// which must happen on main thread. @MainActor enforces this at compile time.
///
/// **Why class**: ObservableObject requires reference semantics. Using a class
/// ensures all views see the same state instance.
///
/// **Dependencies**:
/// - Created by BubbleVoiceMacApp and passed via .environmentObject()
/// - Will be consumed by: ContentView, SettingsView, ConversationView, etc.
@MainActor
final class AppState: ObservableObject {

    // ------------------------------------------------------------------------
    // MARK: - Application Lifecycle State
    // ------------------------------------------------------------------------

    /// **Technical**: Indicates whether the app has completed initialization.
    /// Used to show loading state on first launch.
    ///
    /// **When false**: App is loading models, checking permissions, etc.
    /// **When true**: App is ready for voice input and conversation.
    ///
    /// **Product Context**: User sees initialization progress on first launch
    /// while models download and permissions are verified.
    @Published var isReady: Bool = false

    /// **Technical**: Current error message to display to user, if any.
    /// Nil means no error. Setting a value triggers error UI.
    ///
    /// **Product Context**: Friendly error messages help users understand
    /// and resolve issues (e.g., "Microphone permission required").
    @Published var currentError: String? = nil

    // ------------------------------------------------------------------------
    // MARK: - LLM Provider Configuration
    // ------------------------------------------------------------------------

    /// **Technical**: Currently selected LLM provider for conversation.
    /// Determines which backend generates AI responses.
    ///
    /// **Options**: .local (MLX), .openai, .anthropic
    /// **Default**: .openai for initial setup (works without model download)
    ///
    /// **Product Context**: Users can choose between local inference (private,
    /// offline) or cloud APIs (faster, more capable). Selection persists.
    @Published var selectedLLMProvider: LLMProviderType = .openai

    /// **Technical**: Whether local MLX model is available for inference.
    /// Requires model to be downloaded and enough RAM to load it.
    ///
    /// **When false**: Local option is disabled in settings, uses cloud.
    /// **When true**: User can select local inference.
    @Published var isLocalModelAvailable: Bool = false

    /// **Technical**: Model download progress (0.0 to 1.0).
    /// Used to show progress bar during initial model download.
    @Published var modelDownloadProgress: Double = 0.0

    // ------------------------------------------------------------------------
    // MARK: - API Key Status
    // ------------------------------------------------------------------------

    /// **Technical**: Whether OpenAI API key is configured in Keychain.
    /// Checked on app launch and updated when user changes key in settings.
    ///
    /// **Product Context**: Without API key, cloud LLM providers are unavailable.
    /// UI should guide user to settings to enter key.
    @Published var hasOpenAIKey: Bool = false

    /// **Technical**: Whether Anthropic API key is configured in Keychain.
    @Published var hasAnthropicKey: Bool = false

    // ------------------------------------------------------------------------
    // MARK: - Voice Settings
    // ------------------------------------------------------------------------

    /// **Technical**: Currently selected TTS voice for AI responses.
    /// Stored as voice identifier string.
    ///
    /// **Default**: System default voice (nil means use system default).
    ///
    /// **Product Context**: Users can personalize the AI voice to their
    /// preference - different voices for different use cases.
    @Published var selectedVoice: String? = nil

    /// **Technical**: TTS speaking rate multiplier (0.5 to 2.0).
    /// 1.0 is normal speed, <1.0 is slower, >1.0 is faster.
    ///
    /// **Default**: 1.0 (normal speed)
    ///
    /// **Product Context**: Some users prefer faster speech for efficiency,
    /// others prefer slower for better comprehension.
    @Published var speechRate: Double = 1.0

    // ------------------------------------------------------------------------
    // MARK: - Conversation Settings
    // ------------------------------------------------------------------------

    /// **Technical**: Timer values for turn detection (in seconds).
    /// These control the three-timer system that determines when user is done speaking.
    ///
    /// **LLM Timer**: Delay before starting LLM inference (default 0.5s)
    /// **TTS Timer**: Delay before starting TTS synthesis (default 1.5s)
    /// **Play Timer**: Delay before starting audio playback (default 2.0s)
    ///
    /// **Why configurable**: Human checkpoint HC-2A will tune these values
    /// based on real user testing. Making them configurable enables iteration.
    ///
    /// **Product Context**: These timers are CRITICAL for natural conversation
    /// feel. Too short = AI cuts user off. Too long = awkward pauses.
    @Published var llmTimerDelay: Double = 0.5
    @Published var ttsTimerDelay: Double = 1.5
    @Published var playTimerDelay: Double = 2.0

    // ------------------------------------------------------------------------
    // MARK: - Memory/RAG Settings
    // ------------------------------------------------------------------------

    /// **Technical**: Whether conversation memory (RAG) is enabled.
    /// When false, AI doesn't remember past conversations.
    ///
    /// **Default**: true (memory enabled)
    ///
    /// **Product Context**: Some users may prefer "fresh start" conversations
    /// without AI referencing past discussions. Privacy-conscious users may
    /// prefer this.
    @Published var isMemoryEnabled: Bool = true

    /// **Technical**: Number of context chunks to retrieve for RAG.
    /// More chunks = more context but higher latency and token usage.
    ///
    /// **Default**: 5 chunks for auto-retrieve
    ///
    /// **Product Context**: Balances context richness vs response speed.
    @Published var ragChunkCount: Int = 5

    // ------------------------------------------------------------------------
    // MARK: - Bubble Settings
    // ------------------------------------------------------------------------

    /// **Technical**: Whether afterthought bubbles are enabled.
    /// When false, only main response shows - no proactive suggestions.
    ///
    /// **Default**: true (bubbles enabled)
    ///
    /// **Product Context**: Bubbles are our novel UX feature. Some users may
    /// find them distracting and prefer to disable.
    @Published var areBubblesEnabled: Bool = true

    /// **Technical**: Number of bubbles to generate per response (1-7).
    ///
    /// **Default**: 4 bubbles
    ///
    /// **Product Context**: More bubbles = more suggestions but potentially
    /// overwhelming. Less bubbles = cleaner UI but fewer conversation starters.
    @Published var bubbleCount: Int = 4

    // ------------------------------------------------------------------------
    // MARK: - Window Settings
    // ------------------------------------------------------------------------

    /// **Technical**: Whether app should start in floating window mode.
    /// Floating mode = smaller, always-on-top window.
    ///
    /// **Default**: false (start with full window)
    @Published var startInFloatingMode: Bool = false

    /// **Technical**: Whether to hide dock icon (menu bar only mode).
    /// When true, app doesn't appear in Cmd+Tab switcher.
    ///
    /// **Default**: false (dock icon visible)
    @Published var hideFromDock: Bool = false

    // ------------------------------------------------------------------------
    // MARK: - Initialization
    // ------------------------------------------------------------------------

    /// **Technical**: Initialize AppState and load persisted settings.
    ///
    /// **Why async setup**: Loading from Keychain and UserDefaults should
    /// happen asynchronously to not block app launch.
    init() {
        // Initial state set by property defaults above

        // Start async initialization
        Task {
            await initializeState()
        }
    }

    /// **Technical**: Async initialization that loads persisted state.
    /// Checks API keys, loads preferences, verifies model availability.
    ///
    /// **Why separate method**: Keeps init synchronous while doing heavy
    /// lifting asynchronously. Prevents main thread blocking.
    private func initializeState() async {
        print("[AppState] Initializing application state...")

        // TODO: Check Keychain for API keys (Phase 9)
        // For now, mark as not available
        hasOpenAIKey = false
        hasAnthropicKey = false

        // TODO: Load user preferences from UserDefaults (Phase 9)
        // For now, use defaults

        // TODO: Check if local model is downloaded (Phase 3)
        isLocalModelAvailable = false

        // Mark initialization complete
        isReady = true
        print("[AppState] Initialization complete")
    }

    // ------------------------------------------------------------------------
    // MARK: - Public Methods
    // ------------------------------------------------------------------------

    /// **Technical**: Updates the error state and optionally auto-clears after delay.
    ///
    /// **Parameters**:
    /// - message: Error message to display. Nil to clear current error.
    /// - autoClear: If true, error auto-clears after 5 seconds.
    ///
    /// **Product Context**: Transient errors (network timeout) should auto-clear.
    /// Persistent errors (missing API key) should stay until resolved.
    func setError(_ message: String?, autoClear: Bool = false) {
        currentError = message

        if autoClear, message != nil {
            Task {
                try? await Task.sleep(for: .seconds(5))
                // Only clear if the error hasn't changed
                if currentError == message {
                    currentError = nil
                }
            }
        }
    }

    /// **Technical**: Resets all timer values to defaults.
    /// Useful when user wants to undo timer tuning.
    func resetTimersToDefaults() {
        llmTimerDelay = 0.5
        ttsTimerDelay = 1.5
        playTimerDelay = 2.0
        print("[AppState] Timer values reset to defaults")
    }

    /// **Technical**: Persists current state to UserDefaults.
    /// Called when user changes settings or before app terminates.
    ///
    /// **TODO**: Implement in Phase 9 with proper UserDefaults integration.
    func saveState() {
        print("[AppState] Saving state (TODO: implement in Phase 9)")
        // TODO: Save to UserDefaults
    }
}

// ============================================================================
// MARK: - Supporting Types
// ============================================================================

/// **Technical**: Enum defining available LLM provider types.
/// Used for provider selection in settings and routing.
///
/// **Why enum**: Type-safe selection prevents invalid provider values.
/// Codable conformance enables persistence.
public enum LLMProviderType: String, CaseIterable, Codable, Sendable {
    /// **Technical**: Local on-device inference using MLX framework.
    /// Requires downloaded model and sufficient RAM (16GB+ recommended).
    ///
    /// **Product Context**: Maximum privacy - data never leaves device.
    /// Works offline. May be slower than cloud on older hardware.
    case local = "local"

    /// **Technical**: OpenAI API (GPT-4, GPT-4o, etc.)
    /// Requires API key. Fast, high quality, costs money per token.
    case openai = "openai"

    /// **Technical**: Anthropic API (Claude)
    /// Requires API key. Alternative cloud option.
    case anthropic = "anthropic"
    
    /// **Technical**: Google Gemini API (Gemini 2.5 Flash-Lite)
    /// Requires API key. Fastest, most cost-effective option.
    case gemini = "gemini"
    
    /// **Technical**: Human-readable name for UI display.
    var displayName: String {
        switch self {
        case .local: return "Local (MLX)"
        case .openai: return "OpenAI"
        case .anthropic: return "Anthropic (Claude)"
        case .gemini: return "Google Gemini"
        }
    }
    
    /// **Technical**: Description for settings UI.
    var description: String {
        switch self {
        case .local:
            return "Private, offline AI using your Mac's GPU"
        case .openai:
            return "Fast, powerful cloud AI (requires API key)"
        case .anthropic:
            return "Claude AI from Anthropic (requires API key)"
        case .gemini:
            return "Fastest, most cost-effective (requires API key)"
        }
    }
}

// ============================================================================
// MARK: - Debug / Preview Support
// ============================================================================

#if DEBUG
extension AppState {
    /// **Technical**: Creates AppState with specific configuration for previews.
    /// Allows testing different states in SwiftUI previews.
    static func preview(
        isReady: Bool = true,
        provider: LLMProviderType = .openai,
        hasOpenAIKey: Bool = true
    ) -> AppState {
        let state = AppState()
        state.isReady = isReady
        state.selectedLLMProvider = provider
        state.hasOpenAIKey = hasOpenAIKey
        return state
    }
}
#endif
