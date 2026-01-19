# UI Testing Infrastructure for BubbleVoice Mac

> **Created:** January 18, 2026  
> **Purpose:** Playwright-like UI testing, screenshots, and automation for native macOS app  
> **Status:** Planning Document

---

## Executive Summary

For a **native macOS Swift app** like BubbleVoice Mac, Playwright itself won't work (it's browser-only). However, there are several excellent alternatives that provide similar capabilities:

| Approach | Best For | Screenshots | UI Interaction | Headless |
|----------|----------|-------------|----------------|----------|
| **XCUITest** | Native Swift testing | ✅ | ✅ | ✅ |
| **macOS-UI-Automation-MCP** | Claude Code integration | ✅ | ✅ | ❌ |
| **Accessibility API (AXUIElement)** | Custom automation | ✅ | ✅ | ✅ |
| **screencapture + AppleScript** | Simple screenshots | ✅ | Limited | ✅ |

**Recommended Approach:** Hybrid using XCUITest for CI/automated testing + macOS-UI-Automation-MCP for Claude Code interactive testing.

---

## Option 1: XCUITest (Apple's Native Solution)

### What It Is
XCUITest is Apple's official UI testing framework, built into Xcode. It's essentially "Playwright for macOS/iOS apps."

### Capabilities
- **Screenshots:** `XCUIScreen.main.screenshot()`
- **Element Interaction:** Click, type, swipe, drag
- **Accessibility-based:** Uses accessibility identifiers to find elements
- **Video Recording:** Built-in with Xcode 15+
- **Headless:** Can run via `xcodebuild test` without GUI

### Implementation for BubbleVoice Mac

```swift
// Tests/BubbleVoiceMacUITests/BubbleVoiceMacUITests.swift

import XCTest

// ============================================================================
// BubbleVoiceMacUITests - End-to-End UI Testing
// ============================================================================
//
// **Technical**: XCUITest-based UI tests that automate the BubbleVoice Mac
// application, similar to how Playwright automates web apps.
//
// **Why XCUITest**: Apple's native UI testing framework provides:
// - Direct access to macOS accessibility APIs
// - Screenshot capture at any point
// - Video recording of test runs
// - Integration with Xcode and CI/CD
//
// **Because**: We needed Playwright-like capabilities for a native macOS app.
// Playwright only works with browsers, so XCUITest is the equivalent for
// native apps.
// ============================================================================

final class BubbleVoiceMacUITests: XCTestCase {
    
    var app: XCUIApplication!
    
    // ------------------------------------------------------------------------
    // Setup - Launch app before each test
    // ------------------------------------------------------------------------
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
        
        // Take screenshot of initial state
        takeScreenshot(named: "01-app-launched")
    }
    
    // ------------------------------------------------------------------------
    // Teardown - Capture final state
    // ------------------------------------------------------------------------
    override func tearDownWithError() throws {
        takeScreenshot(named: "99-test-complete")
        app.terminate()
    }
    
    // ------------------------------------------------------------------------
    // Helper: Take Screenshot with Timestamp
    // ------------------------------------------------------------------------
    // **Technical**: Captures screenshot and attaches to test results.
    // Screenshots are saved to the test results bundle and can be viewed
    // in Xcode's test navigator.
    //
    // **Why**: Provides visual verification of UI state at key points,
    // similar to Playwright's screenshot() method.
    // ------------------------------------------------------------------------
    func takeScreenshot(named name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    
    // ------------------------------------------------------------------------
    // Test: Main Window Appears
    // ------------------------------------------------------------------------
    func testMainWindowAppears() throws {
        // Wait for main window to appear
        let mainWindow = app.windows.firstMatch
        XCTAssertTrue(mainWindow.waitForExistence(timeout: 5))
        
        takeScreenshot(named: "02-main-window-visible")
    }
    
    // ------------------------------------------------------------------------
    // Test: Voice Button Interaction
    // ------------------------------------------------------------------------
    func testVoiceButtonInteraction() throws {
        // Find the voice activation button by accessibility identifier
        let voiceButton = app.buttons["voiceActivationButton"]
        XCTAssertTrue(voiceButton.waitForExistence(timeout: 5))
        
        takeScreenshot(named: "03-before-voice-button-click")
        
        // Click the button
        voiceButton.click()
        
        // Wait for state change
        sleep(1)
        
        takeScreenshot(named: "04-after-voice-button-click")
    }
    
    // ------------------------------------------------------------------------
    // Test: Settings Panel Opens
    // ------------------------------------------------------------------------
    func testSettingsPanelOpens() throws {
        // Open settings via menu or keyboard shortcut
        app.typeKey(",", modifierFlags: .command)
        
        // Wait for settings window
        let settingsWindow = app.windows["Settings"]
        XCTAssertTrue(settingsWindow.waitForExistence(timeout: 5))
        
        takeScreenshot(named: "05-settings-panel-open")
    }
    
    // ------------------------------------------------------------------------
    // Test: Full Conversation Flow
    // ------------------------------------------------------------------------
    // **Technical**: End-to-end test of the voice conversation flow.
    // This is the equivalent of a Playwright E2E test.
    //
    // **Note**: This test requires microphone access and may need to be
    // run with special permissions or mocked audio input.
    // ------------------------------------------------------------------------
    func testConversationFlow() throws {
        // 1. Activate voice input
        let voiceButton = app.buttons["voiceActivationButton"]
        voiceButton.click()
        takeScreenshot(named: "flow-01-voice-activated")
        
        // 2. Wait for listening state
        let listeningIndicator = app.staticTexts["Listening..."]
        XCTAssertTrue(listeningIndicator.waitForExistence(timeout: 3))
        takeScreenshot(named: "flow-02-listening")
        
        // 3. Simulate speech (would need audio injection or mock)
        // For now, just verify the UI state
        
        // 4. Check for response area
        let responseArea = app.textViews["responseTextView"]
        XCTAssertTrue(responseArea.exists)
        takeScreenshot(named: "flow-03-response-area")
    }
}
```

### Running XCUITests

```bash
# Run all UI tests with screenshots
xcodebuild test \
    -scheme BubbleVoiceMac \
    -destination 'platform=macOS' \
    -resultBundlePath ./test-results \
    2>&1 | tail -100

# Extract screenshots from results
xcrun xcresulttool get --path ./test-results --format json

# Run specific test
xcodebuild test \
    -scheme BubbleVoiceMac \
    -destination 'platform=macOS' \
    -only-testing:BubbleVoiceMacUITests/testMainWindowAppears
```

---

## Option 2: macOS-UI-Automation-MCP (Claude Code Integration)

### What It Is
An MCP server that lets Claude Code interact with native macOS apps via Accessibility APIs. This is the closest thing to "Playwright for macOS" that works with Claude.

### Installation

```bash
# Clone the MCP server
git clone https://github.com/mb-dev/macos-ui-automation-mcp.git

# Install dependencies
cd macos-ui-automation-mcp
pip install -r requirements.txt

# Or install via pip if available
pip install macos-ui-automation-mcp
```

### Claude Code Configuration

Add to your Claude Code MCP settings (typically in `~/.claude.json` or project-level):

```json
{
  "mcpServers": {
    "macos-ui": {
      "command": "python",
      "args": ["-m", "macos_ui_automation_mcp"],
      "env": {}
    }
  }
}
```

### Capabilities

| Feature | Description |
|---------|-------------|
| `find_element` | Find UI elements by role, label, or identifier |
| `click_element` | Click buttons, checkboxes, etc. |
| `type_text` | Enter text into text fields |
| `get_screenshot` | Capture screenshot of window or screen |
| `list_windows` | List all open windows |
| `get_accessibility_tree` | Inspect UI hierarchy |

### Usage in Claude Code

Once configured, you can ask Claude Code to:

> "Use the macOS UI automation MCP to:
> 1. Launch BubbleVoiceMac
> 2. Take a screenshot of the main window
> 3. Click the voice activation button
> 4. Wait 2 seconds and take another screenshot
> 5. Save screenshots to ./test-screenshots/"

### Permissions Required

1. **System Preferences → Privacy & Security → Accessibility**
   - Add Terminal (or your IDE) to allowed apps
   
2. **System Preferences → Privacy & Security → Screen Recording**
   - Add Terminal (or your IDE) for screenshots

---

## Option 3: Custom Accessibility API Automation

### What It Is
Direct use of macOS Accessibility APIs (AXUIElement) for programmatic UI control. This is what XCUITest and macOS-UI-Automation-MCP use under the hood.

### Swift Implementation

```swift
// Sources/BubbleVoiceMac/Testing/AccessibilityAutomation.swift

import ApplicationServices
import AppKit

// ============================================================================
// AccessibilityAutomation - Direct macOS Accessibility API Access
// ============================================================================
//
// **Technical**: Provides programmatic access to UI elements via macOS
// Accessibility APIs. This is the foundation that XCUITest builds on.
//
// **Why Direct API**: Sometimes you need more control than XCUITest provides,
// or you want to automate from outside the Xcode test runner.
//
// **Because**: We wanted flexibility to run UI automation from scripts,
// Claude Code, or custom test harnesses without requiring Xcode.
// ============================================================================

@MainActor
class AccessibilityAutomation {
    
    // ------------------------------------------------------------------------
    // Get Running Application by Name
    // ------------------------------------------------------------------------
    static func getApplication(named name: String) -> AXUIElement? {
        let apps = NSWorkspace.shared.runningApplications
        guard let app = apps.first(where: { $0.localizedName == name }),
              let pid = app.processIdentifier as pid_t? else {
            return nil
        }
        return AXUIElementCreateApplication(pid)
    }
    
    // ------------------------------------------------------------------------
    // Find Element by Accessibility Identifier
    // ------------------------------------------------------------------------
    static func findElement(
        in element: AXUIElement,
        identifier: String
    ) -> AXUIElement? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXIdentifierAttribute as CFString, &value)
        
        if let id = value as? String, id == identifier {
            return element
        }
        
        // Search children
        var children: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children)
        
        if let childArray = children as? [AXUIElement] {
            for child in childArray {
                if let found = findElement(in: child, identifier: identifier) {
                    return found
                }
            }
        }
        
        return nil
    }
    
    // ------------------------------------------------------------------------
    // Click Element
    // ------------------------------------------------------------------------
    static func clickElement(_ element: AXUIElement) {
        AXUIElementPerformAction(element, kAXPressAction as CFString)
    }
    
    // ------------------------------------------------------------------------
    // Take Screenshot of Window
    // ------------------------------------------------------------------------
    static func takeScreenshot(
        windowID: CGWindowID,
        saveTo path: String
    ) -> Bool {
        guard let image = CGWindowListCreateImage(
            .null,
            .optionIncludingWindow,
            windowID,
            [.boundsIgnoreFraming]
        ) else {
            return false
        }
        
        let url = URL(fileURLWithPath: path)
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            return false
        }
        
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination)
    }
}
```

---

## Option 4: Shell-Based Screenshot Automation

### Simple Screenshot Script

```bash
#!/bin/bash
# test-screenshots.sh
# Simple screenshot automation for BubbleVoice Mac

SCREENSHOT_DIR="./test-screenshots"
mkdir -p "$SCREENSHOT_DIR"

# Take full screen screenshot
screencapture -x "$SCREENSHOT_DIR/fullscreen-$(date +%Y%m%d-%H%M%S).png"

# Take screenshot of specific window by name
# First, get window ID
WINDOW_ID=$(osascript -e 'tell application "System Events" to get id of first window of process "BubbleVoiceMac"')

# Capture that window
screencapture -l "$WINDOW_ID" "$SCREENSHOT_DIR/bubblevoice-window-$(date +%Y%m%d-%H%M%S).png"

# Interactive region capture (for manual testing)
# screencapture -i "$SCREENSHOT_DIR/selected-region.png"

echo "Screenshots saved to $SCREENSHOT_DIR"
```

### AppleScript UI Automation

```applescript
-- test-ui-flow.applescript
-- Automate BubbleVoice Mac UI interactions

tell application "BubbleVoiceMac"
    activate
end tell

delay 1

tell application "System Events"
    tell process "BubbleVoiceMac"
        -- Click voice button
        click button "Voice" of window 1
        
        delay 2
        
        -- Take screenshot via shell
        do shell script "screencapture -x ~/Desktop/bubblevoice-test.png"
        
        -- Type in a text field
        set value of text field 1 of window 1 to "Test input"
        
        delay 1
        
        -- Press Enter
        keystroke return
    end tell
end tell
```

---

## Recommended Implementation Plan

### Phase 1: Basic XCUITest Setup (Week 1)

1. Create UI test target in Package.swift or Xcode project
2. Add accessibility identifiers to all interactive elements
3. Write basic smoke tests (app launches, main window appears)
4. Set up screenshot capture in tests

### Phase 2: E2E Test Suite (Week 2-3)

1. Write tests for all major user flows
2. Add screenshot comparison (visual regression)
3. Set up CI integration with `xcodebuild test`
4. Create test result reporting

### Phase 3: Claude Code Integration (Week 3-4)

1. Install and configure macOS-UI-Automation-MCP
2. Create test prompts for Claude Code
3. Set up screenshot storage and comparison
4. Document usage patterns

### Phase 4: Advanced Automation (Week 4+)

1. Video recording of test runs
2. Performance profiling during tests
3. Accessibility auditing
4. Integration with existing Ralph Wiggum loop

---

## File Structure

```
BubbleVoice-Mac-Claude-Code/
├── Tests/
│   ├── BubbleVoiceMacTests/           # Unit tests (existing)
│   │   └── BubbleVoiceMacTests.swift
│   └── BubbleVoiceMacUITests/         # NEW: UI tests
│       ├── BubbleVoiceMacUITests.swift
│       ├── ScreenshotTests.swift
│       ├── ConversationFlowTests.swift
│       └── SettingsTests.swift
├── test-screenshots/                   # Screenshot output directory
├── test-scripts/                       # Shell automation scripts
│   ├── run-ui-tests.sh
│   ├── capture-screenshots.sh
│   └── compare-screenshots.sh
└── UI_TESTING_INFRASTRUCTURE.md        # This document
```

---

## Quick Start Commands

```bash
# Run all UI tests
xcodebuild test -scheme BubbleVoiceMac -destination 'platform=macOS' \
    -only-testing:BubbleVoiceMacUITests 2>&1 | tail -50

# Take quick screenshot of running app
screencapture -l $(osascript -e 'tell app "System Events" to get id of window 1 of process "BubbleVoiceMac"') screenshot.png

# Run with video recording (Xcode 15+)
xcodebuild test -scheme BubbleVoiceMac -destination 'platform=macOS' \
    -enableCodeCoverage YES \
    -resultBundlePath ./test-results

# View test results
open ./test-results
```

---

## Comparison: Playwright vs Our Options

| Feature | Playwright (Web) | XCUITest (macOS) | macOS-UI-MCP |
|---------|------------------|------------------|--------------|
| Element Selection | CSS/XPath | Accessibility ID | Accessibility |
| Screenshots | ✅ Built-in | ✅ Built-in | ✅ Via API |
| Video Recording | ✅ Built-in | ✅ Xcode 15+ | ❌ Manual |
| Headless Mode | ✅ | ✅ (xcodebuild) | ❌ |
| Claude Integration | ✅ MCP | ❌ Direct | ✅ MCP |
| CI/CD Ready | ✅ | ✅ | ⚠️ Needs work |
| Visual Regression | ✅ | ⚠️ Manual | ⚠️ Manual |

---

## Resources

- [XCUITest Documentation](https://developer.apple.com/documentation/xctest/user_interface_tests)
- [macOS Accessibility Programming Guide](https://developer.apple.com/library/archive/documentation/Accessibility/Conceptual/AccessibilityMacOSX/)
- [macOS-UI-Automation-MCP GitHub](https://github.com/mb-dev/macos-ui-automation-mcp)
- [screencapture man page](https://ss64.com/osx/screencapture.html)

---

## Next Steps

1. **Immediate**: Add accessibility identifiers to all BubbleVoice UI elements
2. **This Week**: Create basic XCUITest target and smoke tests
3. **Next Week**: Integrate macOS-UI-Automation-MCP for Claude Code testing
4. **Ongoing**: Build out comprehensive E2E test suite

