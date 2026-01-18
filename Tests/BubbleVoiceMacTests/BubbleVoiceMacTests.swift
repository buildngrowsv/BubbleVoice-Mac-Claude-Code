// ============================================================================
// BubbleVoiceMacTests.swift - Test Entry Point
// ============================================================================
//
// **Technical**: Main test file for BubbleVoice Mac unit tests.
// Contains placeholder tests that verify basic setup.
//
// **Purpose**: Ensure test target compiles and runs during Phase 0.
// Actual tests will be added in Phase 11.
//
// **History**:
// - 2026-01-18: Initial creation for Phase 0 project setup
// ============================================================================

import XCTest
@testable import BubbleVoiceMac

final class BubbleVoiceMacTests: XCTestCase {

    /// **Technical**: Verify test target is properly configured.
    /// This test should always pass.
    func testTargetConfigured() {
        XCTAssertTrue(true, "Test target is properly configured")
    }

    /// **Technical**: Verify AppState can be instantiated.
    /// Basic smoke test for the global state object.
    @MainActor
    func testAppStateInitialization() async {
        let appState = AppState()

        // Wait a moment for async initialization
        try? await Task.sleep(for: .milliseconds(100))

        XCTAssertTrue(appState.isReady, "AppState should initialize to ready state")
        XCTAssertNil(appState.currentError, "AppState should have no initial error")
    }

    /// **Technical**: Verify LLMProviderType enum values.
    func testLLMProviderTypes() {
        XCTAssertEqual(LLMProviderType.allCases.count, 3, "Should have 3 LLM provider types")
        XCTAssertEqual(LLMProviderType.local.displayName, "Local (MLX)")
        XCTAssertEqual(LLMProviderType.openai.displayName, "OpenAI")
        XCTAssertEqual(LLMProviderType.anthropic.displayName, "Anthropic (Claude)")
    }

    /// **Technical**: Verify timer default values match specification.
    /// These values are critical for turn detection (see HC-2A).
    @MainActor
    func testTimerDefaults() {
        let appState = AppState()

        XCTAssertEqual(appState.llmTimerDelay, 0.5, "LLM timer default should be 0.5s")
        XCTAssertEqual(appState.ttsTimerDelay, 1.5, "TTS timer default should be 1.5s")
        XCTAssertEqual(appState.playTimerDelay, 2.0, "Play timer default should be 2.0s")
    }

    /// **Technical**: Verify timer reset functionality.
    @MainActor
    func testTimerReset() {
        let appState = AppState()

        // Modify timers
        appState.llmTimerDelay = 1.0
        appState.ttsTimerDelay = 2.5
        appState.playTimerDelay = 3.0

        // Reset
        appState.resetTimersToDefaults()

        // Verify defaults restored
        XCTAssertEqual(appState.llmTimerDelay, 0.5)
        XCTAssertEqual(appState.ttsTimerDelay, 1.5)
        XCTAssertEqual(appState.playTimerDelay, 2.0)
    }
}
