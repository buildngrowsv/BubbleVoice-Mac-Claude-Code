// ============================================================================
// AccessibilityIdentifiers.swift - UI Automation Test Identifiers
// ============================================================================
//
// **Technical**: Centralized constants for all accessibility identifiers used
// throughout the BubbleVoice Mac app. These identifiers enable XCUITest and
// macOS-UI-Automation-MCP to locate and interact with UI elements.
//
// **Why Centralized Constants**: Having all identifiers in one place:
// - Prevents typos between production code and test code
// - Makes it easy to see all testable UI elements at a glance
// - Enables autocomplete in both SwiftUI views and XCUITests
// - Documents the UI element hierarchy
//
// **Because**: We needed Playwright-like UI automation for a native macOS app.
// Accessibility identifiers are the macOS equivalent of CSS selectors or
// data-testid attributes in web apps. XCUITest uses these to find elements.
//
// **Usage in SwiftUI**:
// ```swift
// Button("Voice") { ... }
//     .accessibilityIdentifier(AccessibilityIdentifiers.voiceActivationButton)
// ```
//
// **Usage in XCUITest**:
// ```swift
// let voiceButton = app.buttons[AccessibilityIdentifiers.voiceActivationButton]
// voiceButton.click()
// ```
//
// **Reference**: See UI_TESTING_INFRASTRUCTURE.md for full testing setup.
// **Spec Reference**: BUILD_CHECKLIST.md Section 8.9
//
// DATE: 2026-01-19
// ============================================================================

import Foundation

// ============================================================================
// AccessibilityIdentifiers - Central Repository of UI Element Identifiers
// ============================================================================
//
// **Naming Convention**: We use descriptive camelCase names that indicate:
// 1. The element type (button, field, view, panel, etc.)
// 2. The feature area (voice, history, settings, etc.)
// 3. The specific element purpose
//
// **Example**: `voiceActivationButton` = button + voice feature + activation purpose
//
// **Why Not Use Raw Strings**: Typos in identifiers cause silent test failures.
// Using constants with autocomplete eliminates this class of bugs entirely.
// ============================================================================

public enum AccessibilityIdentifiers {
    
    // ========================================================================
    // MARK: - Main Window & App-Level Elements
    // ========================================================================
    //
    // **Technical**: Top-level app elements that exist across all states.
    // These are used for basic smoke tests (app launches, window appears).
    // ========================================================================
    
    /// The main application window containing all panels.
    /// **XCUITest**: `app.windows[mainWindow]`
    public static let mainWindow = "mainWindow"
    
    /// The menu bar status item (tray icon).
    /// **XCUITest**: `app.menuBarItems[menuBarStatusItem]`
    public static let menuBarStatusItem = "menuBarStatusItem"
    
    /// The floating/compact window mode.
    /// **XCUITest**: `app.windows[floatingWindow]`
    public static let floatingWindow = "floatingWindow"
    
    // ========================================================================
    // MARK: - Voice Activation & Recording
    // ========================================================================
    //
    // **Technical**: Elements related to voice input and recording state.
    // These are critical for testing the core voice interaction flow.
    //
    // **Test Flow**: voiceActivationButton → listeningIndicator → 
    //               processingIndicator → responseTextView
    // ========================================================================
    
    /// Main voice activation button (microphone icon).
    /// **XCUITest**: `app.buttons[voiceActivationButton]`
    /// **States**: idle (gray), listening (red pulse), processing (spinner)
    public static let voiceActivationButton = "voiceActivationButton"
    
    /// Indicator shown when actively listening to user speech.
    /// **XCUITest**: `app.staticTexts[listeningIndicator]` or `app.images[listeningIndicator]`
    public static let listeningIndicator = "listeningIndicator"
    
    /// Indicator shown when processing user input (thinking).
    /// **XCUITest**: `app.progressIndicators[processingIndicator]`
    public static let processingIndicator = "processingIndicator"
    
    /// Indicator shown when AI is speaking response.
    /// **XCUITest**: `app.images[speakingIndicator]`
    public static let speakingIndicator = "speakingIndicator"
    
    /// Stop/cancel button to interrupt AI response.
    /// **XCUITest**: `app.buttons[stopButton]`
    public static let stopButton = "stopButton"
    
    // ========================================================================
    // MARK: - Waveform & Audio Visualization
    // ========================================================================
    //
    // **Technical**: Elements for audio level visualization.
    // Used to verify animations are running during speech.
    // ========================================================================
    
    /// The waveform visualization view.
    /// **XCUITest**: `app.otherElements[waveformView]`
    /// **Animation Test**: Capture multiple frames, verify they differ
    public static let waveformView = "waveformView"
    
    /// Audio level indicator (may be same as waveform or separate meter).
    /// **XCUITest**: `app.progressIndicators[audioLevelIndicator]`
    public static let audioLevelIndicator = "audioLevelIndicator"
    
    // ========================================================================
    // MARK: - Conversation Panel
    // ========================================================================
    //
    // **Technical**: Elements in the main conversation/chat area.
    // Right panel in the three-panel layout.
    // ========================================================================
    
    /// The entire conversation panel container.
    /// **XCUITest**: `app.groups[conversationPanel]`
    public static let conversationPanel = "conversationPanel"
    
    /// The scrollable transcript view showing message history.
    /// **XCUITest**: `app.scrollViews[transcriptView]`
    public static let transcriptView = "transcriptView"
    
    /// Individual message bubbles use format: `message_<index>`
    /// **XCUITest**: `app.groups["message_0"]`, `app.groups["message_1"]`
    /// **Note**: Index is 0-based from oldest to newest
    public static func messageItem(at index: Int) -> String {
        "message_\(index)"
    }
    
    /// User message bubble (sent by user).
    /// **XCUITest**: `app.groups["userMessage_0"]`
    public static func userMessage(at index: Int) -> String {
        "userMessage_\(index)"
    }
    
    /// Assistant message bubble (AI response).
    /// **XCUITest**: `app.groups["assistantMessage_0"]`
    public static func assistantMessage(at index: Int) -> String {
        "assistantMessage_\(index)"
    }
    
    /// The text view displaying AI's current/latest response.
    /// **XCUITest**: `app.textViews[responseTextView]`
    public static let responseTextView = "responseTextView"
    
    /// Editable text field for user to type/edit speech input.
    /// **XCUITest**: `app.textFields[userInputField]`
    public static let userInputField = "userInputField"
    
    /// Send button for typed messages.
    /// **XCUITest**: `app.buttons[sendButton]`
    public static let sendButton = "sendButton"
    
    // ========================================================================
    // MARK: - Bubble System (Proactive Suggestions)
    // ========================================================================
    //
    // **Technical**: Floating bubble elements for proactive AI suggestions.
    // These appear contextually during conversations.
    //
    // **Test Note**: Bubbles may not always be visible. Tests should handle
    // the case where no bubbles are present.
    // ========================================================================
    
    /// Container holding all visible bubbles.
    /// **XCUITest**: `app.groups[bubbleContainer]`
    public static let bubbleContainer = "bubbleContainer"
    
    /// Individual bubbles use format: `bubble_<index>`
    /// **XCUITest**: `app.buttons["bubble_0"]`
    /// **Note**: Max 5 bubbles visible at once per spec
    public static func bubble(at index: Int) -> String {
        "bubble_\(index)"
    }
    
    /// Convenience identifiers for first few bubbles.
    public static let bubble0 = "bubble_0"
    public static let bubble1 = "bubble_1"
    public static let bubble2 = "bubble_2"
    public static let bubble3 = "bubble_3"
    public static let bubble4 = "bubble_4"
    
    // ========================================================================
    // MARK: - History Panel
    // ========================================================================
    //
    // **Technical**: Elements in the conversation history sidebar.
    // Left panel in the three-panel layout.
    // ========================================================================
    
    /// The entire history panel container.
    /// **XCUITest**: `app.groups[historyPanel]`
    public static let historyPanel = "historyPanel"
    
    /// Search field for filtering history.
    /// **XCUITest**: `app.searchFields[historySearchField]`
    public static let historySearchField = "historySearchField"
    
    /// The scrollable list of past conversations.
    /// **XCUITest**: `app.tables[historyList]` or `app.outlines[historyList]`
    public static let historyList = "historyList"
    
    /// Individual history items use format: `historyItem_<conversationId>`
    /// **XCUITest**: `app.cells["historyItem_abc123"]`
    public static func historyItem(conversationId: String) -> String {
        "historyItem_\(conversationId)"
    }
    
    /// New conversation button.
    /// **XCUITest**: `app.buttons[newConversationButton]`
    public static let newConversationButton = "newConversationButton"
    
    // ========================================================================
    // MARK: - Artifact Viewer Panel
    // ========================================================================
    //
    // **Technical**: Elements in the artifact display area.
    // Center panel in the three-panel layout.
    // ========================================================================
    
    /// The entire artifact viewer container.
    /// **XCUITest**: `app.groups[artifactViewer]`
    public static let artifactViewer = "artifactViewer"
    
    /// Tab bar for switching between artifacts.
    /// **XCUITest**: `app.tabBars[artifactTabBar]`
    public static let artifactTabBar = "artifactTabBar"
    
    /// Individual artifact tabs use format: `artifactTab_<index>`
    /// **XCUITest**: `app.buttons["artifactTab_0"]`
    public static func artifactTab(at index: Int) -> String {
        "artifactTab_\(index)"
    }
    
    /// The content area displaying the current artifact.
    /// **XCUITest**: `app.groups[artifactContent]`
    public static let artifactContent = "artifactContent"
    
    /// Empty state shown when no artifacts exist.
    /// **XCUITest**: `app.staticTexts[artifactEmptyState]`
    public static let artifactEmptyState = "artifactEmptyState"
    
    // ========================================================================
    // MARK: - Settings Window
    // ========================================================================
    //
    // **Technical**: Elements in the settings/preferences window.
    // Opened via Cmd+, or menu bar.
    // ========================================================================
    
    /// The settings window.
    /// **XCUITest**: `app.windows[settingsWindow]`
    public static let settingsWindow = "settingsWindow"
    
    /// Settings navigation sidebar.
    /// **XCUITest**: `app.outlines[settingsSidebar]`
    public static let settingsSidebar = "settingsSidebar"
    
    // --- LLM Settings ---
    
    /// LLM provider picker (OpenAI, Anthropic, Local).
    /// **XCUITest**: `app.popUpButtons[llmProviderPicker]`
    public static let llmProviderPicker = "llmProviderPicker"
    
    /// Model selection picker within provider.
    /// **XCUITest**: `app.popUpButtons[llmModelPicker]`
    public static let llmModelPicker = "llmModelPicker"
    
    /// Temperature slider for LLM.
    /// **XCUITest**: `app.sliders[temperatureSlider]`
    public static let temperatureSlider = "temperatureSlider"
    
    // --- Voice Settings ---
    
    /// TTS voice selection picker.
    /// **XCUITest**: `app.popUpButtons[voicePicker]`
    public static let voicePicker = "voicePicker"
    
    /// Speaking rate slider.
    /// **XCUITest**: `app.sliders[speakingRateSlider]`
    public static let speakingRateSlider = "speakingRateSlider"
    
    /// Test voice button.
    /// **XCUITest**: `app.buttons[testVoiceButton]`
    public static let testVoiceButton = "testVoiceButton"
    
    // --- API Key Settings ---
    
    /// OpenAI API key text field.
    /// **XCUITest**: `app.secureTextFields[openaiApiKeyField]`
    public static let openaiApiKeyField = "openaiApiKeyField"
    
    /// Anthropic API key text field.
    /// **XCUITest**: `app.secureTextFields[anthropicApiKeyField]`
    public static let anthropicApiKeyField = "anthropicApiKeyField"
    
    /// Save API keys button.
    /// **XCUITest**: `app.buttons[saveApiKeysButton]`
    public static let saveApiKeysButton = "saveApiKeysButton"
    
    /// API key validation status indicator.
    /// **XCUITest**: `app.images[apiKeyStatusIndicator]`
    public static let apiKeyStatusIndicator = "apiKeyStatusIndicator"
    
    // --- Timer Settings (for testing/debugging) ---
    
    /// LLM timer delay slider.
    /// **XCUITest**: `app.sliders[llmTimerSlider]`
    public static let llmTimerSlider = "llmTimerSlider"
    
    /// TTS timer delay slider.
    /// **XCUITest**: `app.sliders[ttsTimerSlider]`
    public static let ttsTimerSlider = "ttsTimerSlider"
    
    /// Play timer delay slider.
    /// **XCUITest**: `app.sliders[playTimerSlider]`
    public static let playTimerSlider = "playTimerSlider"
    
    /// Reset timers to defaults button.
    /// **XCUITest**: `app.buttons[resetTimersButton]`
    public static let resetTimersButton = "resetTimersButton"
    
    // ========================================================================
    // MARK: - First Run / Onboarding
    // ========================================================================
    //
    // **Technical**: Elements shown during first-time setup.
    // ========================================================================
    
    /// Welcome screen container.
    /// **XCUITest**: `app.groups[welcomeScreen]`
    public static let welcomeScreen = "welcomeScreen"
    
    /// Continue/Next button in onboarding.
    /// **XCUITest**: `app.buttons[onboardingContinueButton]`
    public static let onboardingContinueButton = "onboardingContinueButton"
    
    /// Skip onboarding button.
    /// **XCUITest**: `app.buttons[skipOnboardingButton]`
    public static let skipOnboardingButton = "skipOnboardingButton"
    
    /// Microphone permission request button.
    /// **XCUITest**: `app.buttons[requestMicPermissionButton]`
    public static let requestMicPermissionButton = "requestMicPermissionButton"
    
    // ========================================================================
    // MARK: - Error & Status States
    // ========================================================================
    //
    // **Technical**: Elements for error handling and status display.
    // ========================================================================
    
    /// Error message banner/alert.
    /// **XCUITest**: `app.groups[errorBanner]`
    public static let errorBanner = "errorBanner"
    
    /// Error dismiss button.
    /// **XCUITest**: `app.buttons[dismissErrorButton]`
    public static let dismissErrorButton = "dismissErrorButton"
    
    /// Retry button for failed operations.
    /// **XCUITest**: `app.buttons[retryButton]`
    public static let retryButton = "retryButton"
    
    /// Connection status indicator.
    /// **XCUITest**: `app.images[connectionStatusIndicator]`
    public static let connectionStatusIndicator = "connectionStatusIndicator"
    
    /// Loading overlay.
    /// **XCUITest**: `app.groups[loadingOverlay]`
    public static let loadingOverlay = "loadingOverlay"
}

// ============================================================================
// MARK: - SwiftUI View Extension for Easy Identifier Application
// ============================================================================
//
// **Technical**: Extension to make applying identifiers more ergonomic.
// This allows: `Button("Voice") { }.testID(.voiceActivationButton)`
// ============================================================================

import SwiftUI

extension View {
    /// Apply an accessibility identifier from the centralized constants.
    /// **Usage**: `.testID(.voiceActivationButton)`
    /// **Because**: Shorter than `.accessibilityIdentifier(AccessibilityIdentifiers.voiceActivationButton)`
    public func testID(_ identifier: String) -> some View {
        self.accessibilityIdentifier(identifier)
    }
}
