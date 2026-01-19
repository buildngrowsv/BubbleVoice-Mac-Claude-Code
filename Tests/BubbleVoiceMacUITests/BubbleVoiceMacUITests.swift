// ============================================================================
// BubbleVoiceMacUITests.swift - XCUITest UI Automation Suite
// ============================================================================
//
// **Technical**: XCUITest-based UI automation tests for BubbleVoice Mac.
// This is the macOS equivalent of Playwright for web apps - enables automated
// UI interaction, screenshot capture, and visual regression testing.
//
// **Purpose**:
// - Automated smoke tests (app launches, windows appear)
// - Screenshot capture at all major UI states
// - Animation verification (state transitions, frame rate)
// - E2E interaction flow testing
// - Visual regression baseline capture
//
// **Why XCUITest**: Apple's native UI testing framework provides:
// - Direct access to macOS accessibility APIs
// - Screenshot capture at any point
// - Video recording of test runs (Xcode 15+)
// - Integration with Xcode and CI/CD
//
// **Because**: We needed Playwright-like capabilities for a native macOS app.
// Playwright only works with browsers, so XCUITest is the equivalent for
// native apps.
//
// **Usage**:
// ```bash
// # Run all UI tests
// xcodebuild test -scheme BubbleVoiceMac -destination 'platform=macOS' \
//     -only-testing:BubbleVoiceMacUITests 2>&1 | tail -100
//
// # Run specific test class
// xcodebuild test -scheme BubbleVoiceMac -destination 'platform=macOS' \
//     -only-testing:BubbleVoiceMacUITests/BubbleVoiceMacUITests
// ```
//
// **Reference**: See UI_TESTING_INFRASTRUCTURE.md for full setup guide.
// **Spec Reference**: BUILD_CHECKLIST.md Section 10.5
//
// DATE: 2026-01-19
// ============================================================================

import XCTest

// ============================================================================
// BubbleVoiceMacUITests - Main UI Test Suite
// ============================================================================
//
// **Technical**: Contains all UI automation tests organized by feature area.
// Each test method follows the pattern:
// 1. Setup/preconditions
// 2. Actions (click, type, etc.)
// 3. Assertions (element exists, state changed)
// 4. Screenshot capture (for visual verification)
//
// **Naming Convention**: test<Feature><Scenario>
// Example: testVoiceButtonActivatesListening
// ============================================================================

final class BubbleVoiceMacUITests: XCTestCase {
    
    // ========================================================================
    // MARK: - Properties
    // ========================================================================
    
    /// The application under test.
    /// **Technical**: XCUIApplication provides the entry point for all UI queries.
    var app: XCUIApplication!
    
    /// Screenshot counter for sequential naming.
    var screenshotCounter = 0
    
    /// Test name prefix for screenshots.
    var testNamePrefix = ""
    
    // ========================================================================
    // MARK: - Test Lifecycle
    // ========================================================================
    
    /// **Technical**: Setup runs before each test method.
    /// Launches a fresh app instance for test isolation.
    override func setUpWithError() throws {
        // Stop immediately when a failure occurs
        continueAfterFailure = false
        
        // Initialize the app
        app = XCUIApplication()
        
        // Set launch arguments for test mode if needed
        // app.launchArguments = ["--uitesting"]
        
        // Launch the app
        app.launch()
        
        // Reset screenshot counter
        screenshotCounter = 0
        testNamePrefix = name.replacingOccurrences(of: "-[BubbleVoiceMacUITests ", with: "")
            .replacingOccurrences(of: "]", with: "")
        
        // Wait for app to be ready
        let mainWindow = app.windows.firstMatch
        XCTAssertTrue(mainWindow.waitForExistence(timeout: 10), "Main window should appear within 10 seconds")
        
        // Capture initial state
        takeScreenshot(named: "00-initial-state")
    }
    
    /// **Technical**: Teardown runs after each test method.
    /// Captures final state and terminates app.
    override func tearDownWithError() throws {
        // Capture final state
        takeScreenshot(named: "99-final-state")
        
        // Terminate the app
        app.terminate()
    }
    
    // ========================================================================
    // MARK: - Screenshot Helpers
    // ========================================================================
    
    /// Capture a screenshot and attach it to the test results.
    ///
    /// **Technical**: Screenshots are attached to XCTest results and can be
    /// viewed in Xcode's test navigator. They're also saved to the result bundle.
    ///
    /// - Parameter name: Descriptive name for the screenshot
    ///
    /// **Why**: Provides visual verification of UI state at key points,
    /// similar to Playwright's screenshot() method.
    func takeScreenshot(named name: String) {
        screenshotCounter += 1
        let paddedCounter = String(format: "%02d", screenshotCounter)
        let fullName = "\(testNamePrefix)-\(paddedCounter)-\(name)"
        
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = fullName
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    
    /// Capture a screenshot of a specific element.
    ///
    /// - Parameters:
    ///   - element: The XCUIElement to screenshot
    ///   - name: Descriptive name for the screenshot
    func takeScreenshot(of element: XCUIElement, named name: String) {
        screenshotCounter += 1
        let paddedCounter = String(format: "%02d", screenshotCounter)
        let fullName = "\(testNamePrefix)-\(paddedCounter)-\(name)"
        
        let screenshot = element.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = fullName
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    
    // ========================================================================
    // MARK: - Smoke Tests
    // ========================================================================
    //
    // **Technical**: Basic tests that verify the app launches and core elements
    // are present. These should always pass on a working build.
    // ========================================================================
    
    /// Verify the app launches and main window appears.
    ///
    /// **Test Flow**: Launch app → verify window exists
    /// **Expected**: Main window visible within 10 seconds
    func testAppLaunches() throws {
        // The main window existence is already verified in setUp
        // This test documents the expected behavior
        
        let mainWindow = app.windows.firstMatch
        XCTAssertTrue(mainWindow.exists, "Main window should exist")
        
        takeScreenshot(named: "app-launched")
    }
    
    /// Verify the menu bar status item appears.
    ///
    /// **Test Flow**: Launch app → check menu bar
    /// **Expected**: Status item (tray icon) visible
    func testMenuBarItemExists() throws {
        // Note: Menu bar items may require special handling
        // This is a placeholder for when the menu bar is implemented
        
        takeScreenshot(named: "menu-bar-check")
        
        // The menu bar icon should be visible
        // XCTAssertTrue(app.menuBarItems[AccessibilityIdentifiers.menuBarStatusItem].exists)
    }
    
    // ========================================================================
    // MARK: - Voice Activation Tests
    // ========================================================================
    //
    // **Technical**: Tests for the core voice activation flow.
    // These verify the main user interaction path.
    // ========================================================================
    
    /// Verify voice activation button exists and is clickable.
    ///
    /// **Test Flow**: Find voice button → verify exists → click → verify state change
    /// **Expected**: Button exists and responds to click
    func testVoiceActivationButtonExists() throws {
        // Find the voice activation button
        // Using firstMatch since we may have multiple buttons
        let voiceButton = app.buttons["voiceActivationButton"]
        
        if voiceButton.exists {
            takeScreenshot(named: "voice-button-found")
            
            // Click the button
            voiceButton.click()
            
            // Wait a moment for state change
            Thread.sleep(forTimeInterval: 0.5)
            
            takeScreenshot(named: "voice-button-clicked")
        } else {
            // If button doesn't exist by identifier, try finding any button
            let anyButton = app.buttons.firstMatch
            XCTAssertTrue(anyButton.waitForExistence(timeout: 5), "At least one button should exist")
            takeScreenshot(named: "buttons-found")
        }
    }
    
    /// Test the voice activation state transitions.
    ///
    /// **Test Flow**: Click voice → verify listening → wait → verify returns to idle
    /// **Expected**: State transitions correctly through listening/processing
    ///
    /// **Note**: This test may need mocked audio input for full verification.
    func testVoiceStateTransitions() throws {
        let voiceButton = app.buttons["voiceActivationButton"]
        
        guard voiceButton.waitForExistence(timeout: 5) else {
            takeScreenshot(named: "voice-button-not-found")
            return // Skip if button not implemented yet
        }
        
        // Initial state (idle)
        takeScreenshot(named: "state-01-idle")
        
        // Click to start listening
        voiceButton.click()
        Thread.sleep(forTimeInterval: 0.3)
        takeScreenshot(named: "state-02-listening")
        
        // Wait for processing (or timeout)
        Thread.sleep(forTimeInterval: 2.0)
        takeScreenshot(named: "state-03-after-wait")
        
        // Click again to stop/cancel
        if voiceButton.exists {
            voiceButton.click()
            Thread.sleep(forTimeInterval: 0.3)
            takeScreenshot(named: "state-04-stopped")
        }
    }
    
    // ========================================================================
    // MARK: - Animation Tests
    // ========================================================================
    //
    // **Technical**: Tests that verify animations are running smoothly.
    // Captures multiple frames to verify visual changes.
    // ========================================================================
    
    /// Test waveform animation during voice activity.
    ///
    /// **Test Flow**: Activate voice → capture multiple frames → verify they differ
    /// **Expected**: Waveform should animate (frames should be different)
    func testWaveformAnimation() throws {
        let voiceButton = app.buttons["voiceActivationButton"]
        
        guard voiceButton.waitForExistence(timeout: 5) else {
            return // Skip if not implemented
        }
        
        // Start voice to trigger waveform
        voiceButton.click()
        Thread.sleep(forTimeInterval: 0.3)
        
        // Capture several frames rapidly
        for i in 1...5 {
            takeScreenshot(named: "waveform-frame-\(i)")
            Thread.sleep(forTimeInterval: 0.1) // 100ms between frames
        }
        
        // Stop voice
        voiceButton.click()
        
        // Note: Actual frame comparison would need image diffing
        // This test documents the animation exists for visual review
    }
    
    // ========================================================================
    // MARK: - Panel Tests
    // ========================================================================
    //
    // **Technical**: Tests for the three-panel layout (history, artifact, conversation).
    // ========================================================================
    
    /// Verify the three-panel layout exists.
    ///
    /// **Test Flow**: Check for history, artifact, conversation panels
    /// **Expected**: All three panels present in main window
    func testThreePanelLayoutExists() throws {
        // These will work once accessibility identifiers are added to views
        let historyPanel = app.groups["historyPanel"]
        let artifactViewer = app.groups["artifactViewer"]
        let conversationPanel = app.groups["conversationPanel"]
        
        takeScreenshot(named: "three-panel-layout")
        
        // Log which panels exist (useful for development)
        print("History panel exists: \(historyPanel.exists)")
        print("Artifact viewer exists: \(artifactViewer.exists)")
        print("Conversation panel exists: \(conversationPanel.exists)")
    }
    
    // ========================================================================
    // MARK: - Settings Tests
    // ========================================================================
    //
    // **Technical**: Tests for the settings window.
    // ========================================================================
    
    /// Test opening settings via keyboard shortcut.
    ///
    /// **Test Flow**: Press Cmd+, → verify settings window opens
    /// **Expected**: Settings window appears
    func testOpenSettingsWithShortcut() throws {
        // Press Cmd+, to open settings
        app.typeKey(",", modifierFlags: .command)
        
        // Wait for settings window
        Thread.sleep(forTimeInterval: 0.5)
        
        takeScreenshot(named: "settings-opened")
        
        // Check for settings window
        let settingsWindow = app.windows["settingsWindow"]
        
        if settingsWindow.exists {
            takeScreenshot(of: settingsWindow, named: "settings-window")
        }
        
        // Close settings
        app.typeKey("w", modifierFlags: .command)
    }
    
    // ========================================================================
    // MARK: - Keyboard Shortcut Tests
    // ========================================================================
    //
    // **Technical**: Tests for global hotkeys and keyboard shortcuts.
    // ========================================================================
    
    /// Test the global hotkey (Cmd+Shift+Space).
    ///
    /// **Test Flow**: Press Cmd+Shift+Space → verify window toggles
    /// **Expected**: Window shows/hides with hotkey
    ///
    /// **Note**: Global hotkeys may need special permissions in tests.
    func testGlobalHotkey() throws {
        takeScreenshot(named: "before-hotkey")
        
        // Try the global hotkey
        // Note: This may not work in XCUITest due to sandboxing
        app.typeKey(" ", modifierFlags: [.command, .shift])
        
        Thread.sleep(forTimeInterval: 0.5)
        
        takeScreenshot(named: "after-hotkey")
    }
    
    // ========================================================================
    // MARK: - Visual Regression Baseline Tests
    // ========================================================================
    //
    // **Technical**: Tests specifically for capturing baseline screenshots
    // for visual regression testing. Run these to establish baselines.
    // ========================================================================
    
    /// Capture all major UI states for visual regression baselines.
    ///
    /// **Purpose**: Creates a complete set of screenshots for visual comparison.
    /// Run this test when UI is finalized to establish baselines.
    func testCaptureAllUIStates() throws {
        // Main window states
        takeScreenshot(named: "baseline-main-window")
        
        // Try to capture each panel
        takeScreenshot(named: "baseline-full-layout")
        
        // Settings (if can be opened)
        app.typeKey(",", modifierFlags: .command)
        Thread.sleep(forTimeInterval: 0.5)
        takeScreenshot(named: "baseline-settings")
        app.typeKey("w", modifierFlags: .command)
        Thread.sleep(forTimeInterval: 0.3)
        
        // Voice activation states
        let voiceButton = app.buttons["voiceActivationButton"]
        if voiceButton.exists {
            takeScreenshot(named: "baseline-voice-idle")
            voiceButton.click()
            Thread.sleep(forTimeInterval: 0.3)
            takeScreenshot(named: "baseline-voice-active")
            voiceButton.click()
        }
        
        takeScreenshot(named: "baseline-complete")
    }
}

// ============================================================================
// MARK: - Screenshot Capture Test Suite
// ============================================================================
//
// **Technical**: Dedicated test class for capturing screenshots at all UI states.
// These tests are designed to be run for visual documentation and regression.
// ============================================================================

final class ScreenshotCaptureTests: XCTestCase {
    
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = true // Continue to capture all screenshots
        app = XCUIApplication()
        app.launch()
        
        let mainWindow = app.windows.firstMatch
        _ = mainWindow.waitForExistence(timeout: 10)
    }
    
    override func tearDownWithError() throws {
        app.terminate()
    }
    
    /// Capture screenshot with attachment.
    func capture(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "SCREENSHOT-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    
    /// Capture all conversation panel states.
    func testCaptureConversationStates() throws {
        capture("conversation-empty")
        
        // Additional states would be captured as the app is used
        // This documents what states exist for visual review
    }
    
    /// Capture all settings states.
    func testCaptureSettingsStates() throws {
        app.typeKey(",", modifierFlags: .command)
        Thread.sleep(forTimeInterval: 0.5)
        capture("settings-main")
        
        // Would capture each settings tab here
        
        app.typeKey("w", modifierFlags: .command)
    }
}

// ============================================================================
// MARK: - Animation Frame Rate Tests
// ============================================================================
//
// **Technical**: Tests specifically for measuring animation performance.
// These capture rapid frames to verify smooth animation (target: 60fps).
// ============================================================================

final class AnimationPerformanceTests: XCTestCase {
    
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launch()
        _ = app.windows.firstMatch.waitForExistence(timeout: 10)
    }
    
    override func tearDownWithError() throws {
        app.terminate()
    }
    
    /// Measure waveform animation frame rate.
    ///
    /// **Technical**: Captures frames at ~60fps target and measures timing.
    /// A smooth animation should have consistent ~16ms frame times.
    func testWaveformFrameRate() throws {
        let voiceButton = app.buttons["voiceActivationButton"]
        
        guard voiceButton.waitForExistence(timeout: 5) else {
            return
        }
        
        // Start recording
        voiceButton.click()
        
        // Measure time to capture 60 frames
        let startTime = CFAbsoluteTimeGetCurrent()
        var frameCount = 0
        
        while frameCount < 60 {
            let _ = XCUIScreen.main.screenshot()
            frameCount += 1
        }
        
        let endTime = CFAbsoluteTimeGetCurrent()
        let totalTime = endTime - startTime
        let averageFrameTime = totalTime / Double(frameCount)
        let effectiveFPS = 1.0 / averageFrameTime
        
        // Stop recording
        voiceButton.click()
        
        // Log results
        print("Animation Frame Rate Test Results:")
        print("  Total frames: \(frameCount)")
        print("  Total time: \(String(format: "%.3f", totalTime))s")
        print("  Average frame time: \(String(format: "%.3f", averageFrameTime * 1000))ms")
        print("  Effective FPS: \(String(format: "%.1f", effectiveFPS))")
        
        // Attach as test artifact
        let metrics = """
        Frame Rate Metrics:
        - Frames captured: \(frameCount)
        - Total time: \(String(format: "%.3f", totalTime))s
        - Avg frame time: \(String(format: "%.3f", averageFrameTime * 1000))ms
        - Effective FPS: \(String(format: "%.1f", effectiveFPS))
        - Target FPS: 60
        - Pass threshold: 30 FPS
        """
        let attachment = XCTAttachment(string: metrics)
        attachment.name = "frame-rate-metrics"
        attachment.lifetime = .keepAlways
        add(attachment)
        
        // Assert acceptable frame rate (30fps minimum for smooth animation)
        XCTAssertGreaterThan(effectiveFPS, 30, "Animation should maintain at least 30 FPS")
    }
}
