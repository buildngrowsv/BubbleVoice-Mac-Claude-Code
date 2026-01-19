// ============================================================================
// UITestHelpers.swift - XCUITest Utility Functions
// ============================================================================
//
// **Technical**: Common helper functions for UI tests. Provides reusable
// utilities for waiting, tapping, typing, and screenshot capture.
//
// **Purpose**: Reduces boilerplate in test methods and provides consistent
// behavior across all UI tests.
//
// **Because**: XCUITest requires verbose code for common operations. These
// helpers make tests more readable and maintainable.
//
// DATE: 2026-01-19
// ============================================================================

import XCTest

// ============================================================================
// MARK: - XCUIElement Extensions
// ============================================================================

extension XCUIElement {
    
    // ========================================================================
    // Wait Helpers
    // ========================================================================
    
    /// Wait for the element to exist with a default timeout.
    ///
    /// - Parameter timeout: Maximum time to wait (default: 5 seconds)
    /// - Returns: True if element exists within timeout
    ///
    /// **Usage**: `button.waitToExist()`
    @discardableResult
    func waitToExist(timeout: TimeInterval = 5) -> Bool {
        return waitForExistence(timeout: timeout)
    }
    
    /// Wait for the element to become hittable (visible and enabled).
    ///
    /// - Parameter timeout: Maximum time to wait
    /// - Returns: True if element becomes hittable
    ///
    /// **Technical**: Some elements exist but aren't clickable (e.g., behind overlays).
    /// This waits for both existence and hittability.
    @discardableResult
    func waitToBeHittable(timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "isHittable == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        return result == .completed
    }
    
    /// Wait for the element to disappear.
    ///
    /// - Parameter timeout: Maximum time to wait
    /// - Returns: True if element disappears within timeout
    ///
    /// **Usage**: `loadingIndicator.waitToDisappear()`
    @discardableResult
    func waitToDisappear(timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        return result == .completed
    }
    
    // ========================================================================
    // Safe Interaction Helpers
    // ========================================================================
    
    /// Tap the element if it exists and is hittable.
    ///
    /// - Returns: True if tap was performed
    ///
    /// **Why**: Prevents test failures from tapping non-existent elements.
    @discardableResult
    func tapIfExists(timeout: TimeInterval = 3) -> Bool {
        guard waitToExist(timeout: timeout), isHittable else {
            return false
        }
        tap()
        return true
    }
    
    /// Click the element if it exists and is hittable (macOS).
    ///
    /// - Returns: True if click was performed
    @discardableResult
    func clickIfExists(timeout: TimeInterval = 3) -> Bool {
        guard waitToExist(timeout: timeout), isHittable else {
            return false
        }
        click()
        return true
    }
    
    /// Type text into the element if it exists.
    ///
    /// - Parameter text: Text to type
    /// - Returns: True if typing was performed
    @discardableResult
    func typeIfExists(_ text: String, timeout: TimeInterval = 3) -> Bool {
        guard waitToExist(timeout: timeout), isHittable else {
            return false
        }
        click()
        typeText(text)
        return true
    }
    
    /// Clear existing text and type new text.
    ///
    /// - Parameter text: Text to type after clearing
    ///
    /// **Technical**: Selects all existing text with Cmd+A, then types new text.
    func clearAndType(_ text: String) {
        click()
        // Select all and delete
        typeKey("a", modifierFlags: .command)
        typeKey(.delete, modifierFlags: [])
        // Type new text
        typeText(text)
    }
}

// ============================================================================
// MARK: - XCUIApplication Extensions
// ============================================================================

extension XCUIApplication {
    
    /// Find an element by its accessibility identifier across common element types.
    ///
    /// - Parameter identifier: The accessibility identifier to search for
    /// - Returns: The first matching element, or nil
    ///
    /// **Technical**: Searches buttons, textFields, textViews, groups, etc.
    /// Useful when you're not sure what element type something is.
    func findElement(withIdentifier identifier: String) -> XCUIElement? {
        // Check common element types
        let button = buttons[identifier]
        if button.exists { return button }
        
        let textField = textFields[identifier]
        if textField.exists { return textField }
        
        let secureTextField = secureTextFields[identifier]
        if secureTextField.exists { return secureTextField }
        
        let textView = textViews[identifier]
        if textView.exists { return textView }
        
        let group = groups[identifier]
        if group.exists { return group }
        
        let staticText = staticTexts[identifier]
        if staticText.exists { return staticText }
        
        let image = images[identifier]
        if image.exists { return image }
        
        let slider = sliders[identifier]
        if slider.exists { return slider }
        
        let toggle = switches[identifier]
        if toggle.exists { return toggle }
        
        let picker = popUpButtons[identifier]
        if picker.exists { return picker }
        
        let scrollView = scrollViews[identifier]
        if scrollView.exists { return scrollView }
        
        let table = tables[identifier]
        if table.exists { return table }
        
        // Not found
        return nil
    }
    
    /// Check if any element with the given identifier exists.
    ///
    /// - Parameter identifier: The accessibility identifier to check
    /// - Returns: True if any element with this identifier exists
    func elementExists(withIdentifier identifier: String) -> Bool {
        return findElement(withIdentifier: identifier) != nil
    }
}

// ============================================================================
// MARK: - XCTestCase Extensions
// ============================================================================

extension XCTestCase {
    
    /// Wait for a specified duration (use sparingly).
    ///
    /// - Parameter seconds: Duration to wait
    ///
    /// **Why**: Sometimes you need to wait for animations or async operations.
    /// Prefer waiting for specific conditions when possible.
    func wait(seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }
    
    /// Create a screenshot attachment with metadata.
    ///
    /// - Parameters:
    ///   - screenshot: The screenshot to attach
    ///   - name: Name for the attachment
    ///   - metadata: Optional metadata dictionary
    func attachScreenshot(_ screenshot: XCUIScreenshot, named name: String, metadata: [String: String]? = nil) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        
        if let metadata = metadata {
            // Attach metadata as separate text attachment
            let metadataString = metadata.map { "\($0.key): \($0.value)" }.joined(separator: "\n")
            let metadataAttachment = XCTAttachment(string: metadataString)
            metadataAttachment.name = "\(name)-metadata"
            metadataAttachment.lifetime = .keepAlways
            add(metadataAttachment)
        }
        
        add(attachment)
    }
    
    /// Measure time to perform an action.
    ///
    /// - Parameter action: Closure containing the action to measure
    /// - Returns: Time taken in seconds
    ///
    /// **Usage**:
    /// ```swift
    /// let time = measureTime {
    ///     button.click()
    ///     responseView.waitToExist()
    /// }
    /// print("Response appeared in \(time) seconds")
    /// ```
    func measureTime(_ action: () -> Void) -> TimeInterval {
        let start = CFAbsoluteTimeGetCurrent()
        action()
        return CFAbsoluteTimeGetCurrent() - start
    }
}

// ============================================================================
// MARK: - Test Assertion Helpers
// ============================================================================

/// Custom assertion that captures a screenshot on failure.
///
/// - Parameters:
///   - condition: Condition to test
///   - message: Failure message
///   - app: The application (for screenshot capture)
///   - file: Source file (auto-filled)
///   - line: Source line (auto-filled)
func XCTAssertWithScreenshot(
    _ condition: @autoclosure () -> Bool,
    _ message: String,
    app: XCUIApplication,
    file: StaticString = #file,
    line: UInt = #line
) {
    let result = condition()
    if !result {
        // Capture screenshot for debugging
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "failure-screenshot-\(Date().timeIntervalSince1970)"
        attachment.lifetime = .keepAlways
        XCTContext.runActivity(named: "Failure Screenshot") { activity in
            activity.add(attachment)
        }
    }
    XCTAssert(result, message, file: file, line: line)
}

// ============================================================================
// MARK: - Screenshot Comparison Helpers
// ============================================================================

/// Utility for comparing screenshots (basic implementation).
///
/// **Technical**: Full visual regression testing would use libraries like
/// swift-snapshot-testing or custom image comparison. This provides a
/// basic framework for screenshot capture and naming.
enum ScreenshotComparison {
    
    /// Generate a baseline screenshot filename.
    ///
    /// - Parameters:
    ///   - testName: Name of the test
    ///   - state: UI state being captured
    /// - Returns: Formatted filename
    static func baselineFilename(testName: String, state: String) -> String {
        let sanitizedTest = testName.replacingOccurrences(of: " ", with: "-")
        let sanitizedState = state.replacingOccurrences(of: " ", with: "-")
        return "baseline-\(sanitizedTest)-\(sanitizedState)"
    }
    
    /// Generate a test screenshot filename.
    static func testFilename(testName: String, state: String) -> String {
        let timestamp = Int(Date().timeIntervalSince1970)
        let sanitizedTest = testName.replacingOccurrences(of: " ", with: "-")
        let sanitizedState = state.replacingOccurrences(of: " ", with: "-")
        return "test-\(timestamp)-\(sanitizedTest)-\(sanitizedState)"
    }
}
