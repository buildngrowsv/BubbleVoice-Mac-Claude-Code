// ============================================================================
// AppDelegate.swift - AppKit Bridge for Menu Bar & Global Hotkey
// ============================================================================
//
// **Technical**: NSApplicationDelegate implementation providing AppKit features
// not available in pure SwiftUI: menu bar status item, global hotkey registration,
// and dock icon management.
//
// **Dependencies**:
// - AppKit: For NSApplication delegate, NSStatusBar, NSMenu
// - HotKey: For global keyboard shortcut (Cmd+Shift+Space) registration
// - SwiftUI: For hosting SwiftUI views in NSPopover if needed
//
// **Why separate AppDelegate**: SwiftUI's App protocol cannot directly:
// 1. Create NSStatusItem (menu bar icon)
// 2. Register global hotkeys that work when app is in background
// 3. Hide/show dock icon dynamically
//
// The @NSApplicationDelegateAdaptor bridges SwiftUI to this AppKit delegate.
//
// **Product Context**: BubbleVoice Mac lives in the menu bar as a persistent
// assistant. Users activate it via:
// 1. Cmd+Shift+Space (global hotkey) - works from any app
// 2. Clicking the menu bar icon
// 3. Clicking the dock icon (when visible)
//
// **Thread Safety**: All AppDelegate methods run on main thread as required
// by AppKit. The @MainActor attribute enforces this.
//
// **History**:
// - 2026-01-18: Initial creation for Phase 0 project setup
//
// **Spec Reference**: TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 3.2
// ============================================================================

import AppKit
import SwiftUI
import HotKey

// ============================================================================
// MARK: - AppDelegate
// ============================================================================

/// **Technical**: Main application delegate handling menu bar integration and
/// global hotkey registration. Uses @MainActor for thread safety.
///
/// **Why class (not struct)**: NSApplicationDelegate protocol requires reference
/// semantics for AppKit callbacks and notification observers.
///
/// **Why @MainActor**: All AppKit UI operations must happen on main thread.
/// @MainActor enforces this at compile time, preventing accidental background
/// thread UI access.
///
/// **Dependencies**:
/// - Called by NSApplication via delegate adaptor from BubbleVoiceMacApp
/// - Uses HotKey library for global keyboard shortcut
/// - Will interact with AppState for window visibility control
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    // ------------------------------------------------------------------------
    // MARK: - Properties
    // ------------------------------------------------------------------------

    /// **Technical**: The menu bar status item that shows our app icon.
    /// Optional because it's created in applicationDidFinishLaunching.
    ///
    /// **Why StatusBar vs Dock**: Menu bar apps feel more like utilities/assistants
    /// rather than full applications. This matches user mental model of an "always
    /// available" AI assistant.
    ///
    /// **Product Context**: The menu bar icon is always visible when app is running,
    /// providing quick access without needing to Cmd+Tab to the app.
    private var statusItem: NSStatusItem?

    /// **Technical**: Global hotkey registration using HotKey library.
    /// Cmd+Shift+Space triggers app activation from anywhere.
    ///
    /// **Why this key combo**:
    /// - Cmd+Space is taken by Spotlight
    /// - Cmd+Shift+Space is familiar (similar to Spotlight) but not commonly used
    /// - Three-key combo prevents accidental triggers
    ///
    /// **Because**: We tested several combos and Cmd+Shift+Space had best balance
    /// of discoverability (feels natural) and low conflict with existing shortcuts.
    private var hotKey: HotKey?

    /// **Technical**: Reference to the app's main window for show/hide toggling.
    /// Populated after first window creation.
    private weak var mainWindow: NSWindow?

    // ------------------------------------------------------------------------
    // MARK: - Application Lifecycle
    // ------------------------------------------------------------------------

    /// **Technical**: Called when application finishes launching.
    /// Sets up menu bar status item and registers global hotkey.
    ///
    /// **Why here (not init)**: Some AppKit setup requires the app to be fully
    /// initialized. applicationDidFinishLaunching is the safe point where
    /// NSApplication is ready.
    ///
    /// **Dependencies**: Called by NSApplication after app launch completes.
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Log startup for debugging
        print("[AppDelegate] Application did finish launching")

        // Set up menu bar status item
        setupStatusItem()

        // Register global hotkey (Cmd+Shift+Space)
        setupGlobalHotkey()

        // Configure activation policy
        // **Why regular**: Start as regular app (dock icon visible)
        // Users can configure to accessory-only (no dock icon) in settings
        NSApp.setActivationPolicy(.regular)

        print("[AppDelegate] Setup complete")
    }

    /// **Technical**: Called when application is about to terminate.
    /// Cleanup any resources that need explicit teardown.
    ///
    /// **Why cleanup here**: HotKey library recommends explicit cleanup
    /// to unregister Carbon event handlers properly.
    func applicationWillTerminate(_ notification: Notification) {
        print("[AppDelegate] Application will terminate")

        // Unregister hotkey
        hotKey = nil

        // Remove status item
        if let statusItem = statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }
    }

    /// **Technical**: Called when user clicks dock icon while app is running.
    /// Returns whether app should reopen windows.
    ///
    /// **Why true**: Clicking dock icon should show main window even if it's hidden.
    /// This provides an alternative activation method to the hotkey.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Show main window if no windows visible
        if !flag {
            showMainWindow()
        }
        return true
    }

    // ------------------------------------------------------------------------
    // MARK: - Status Item Setup
    // ------------------------------------------------------------------------

    /// **Technical**: Creates and configures the menu bar status item.
    /// The status item shows an icon and has a dropdown menu.
    ///
    /// **Why NSStatusItem**: This is the standard macOS API for menu bar apps.
    /// It provides the icon in the menu bar and optional popover/menu.
    ///
    /// **Product Context**: Menu bar icon gives users visual confirmation the
    /// app is running and provides quick access to common actions.
    private func setupStatusItem() {
        // Create status item with variable length (icon auto-sizes)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        // Configure the button (what users see and click)
        if let button = statusItem?.button {
            // **Why SF Symbol**: System symbols scale properly on all displays
            // and adapt to light/dark mode automatically.
            // "bubble.left.and.bubble.right" represents conversation/voice
            button.image = NSImage(systemSymbolName: "bubble.left.and.bubble.right", accessibilityDescription: "BubbleVoice")

            // Tooltip for accessibility and discoverability
            button.toolTip = "BubbleVoice - Click or press Cmd+Shift+Space"

            // Button action shows the main window
            button.action = #selector(statusItemClicked)
            button.target = self
        }

        // Create dropdown menu for status item
        let menu = createStatusMenu()
        statusItem?.menu = menu
    }

    /// **Technical**: Creates the dropdown menu for the status item.
    ///
    /// **Why menu vs popover**: Menu is simpler and more consistent with
    /// macOS conventions. Popover would be used if we wanted a mini-interface.
    ///
    /// **Product Context**: Menu provides quick actions without opening full window.
    private func createStatusMenu() -> NSMenu {
        let menu = NSMenu()

        // Show/Hide main window
        let showItem = NSMenuItem(title: "Show BubbleVoice", action: #selector(showMainWindow), keyEquivalent: "")
        showItem.target = self
        menu.addItem(showItem)

        menu.addItem(NSMenuItem.separator())

        // Quick new conversation
        let newConvoItem = NSMenuItem(title: "New Conversation", action: #selector(newConversation), keyEquivalent: "n")
        newConvoItem.keyEquivalentModifierMask = [.command, .shift]
        newConvoItem.target = self
        menu.addItem(newConvoItem)

        menu.addItem(NSMenuItem.separator())

        // Settings
        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        // Quit
        let quitItem = NSMenuItem(title: "Quit BubbleVoice", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        return menu
    }

    // ------------------------------------------------------------------------
    // MARK: - Global Hotkey Setup
    // ------------------------------------------------------------------------

    /// **Technical**: Registers Cmd+Shift+Space as global hotkey using HotKey library.
    /// This hotkey works even when the app is in the background.
    ///
    /// **Why HotKey library**: macOS global hotkeys require Carbon Event Manager,
    /// which is complex legacy API. HotKey provides a clean Swift wrapper.
    ///
    /// **Technical detail**: Carbon events are the only way to capture keystrokes
    /// when app is not frontmost. This is a deliberate macOS security design.
    ///
    /// **Product Context**: Cmd+Shift+Space is the PRIMARY way users activate
    /// BubbleVoice. They can be in any app, press the combo, and BubbleVoice
    /// appears ready for voice input.
    private func setupGlobalHotkey() {
        // **Why .space with .command + .shift**:
        // - Familiar gesture (similar to Spotlight's Cmd+Space)
        // - Not commonly used by other apps
        // - Easy to press with one hand
        hotKey = HotKey(key: .space, modifiers: [.command, .shift])

        hotKey?.keyDownHandler = { [weak self] in
            print("[AppDelegate] Global hotkey triggered (Cmd+Shift+Space)")
            Task { @MainActor in
                self?.toggleMainWindow()
            }
        }

        print("[AppDelegate] Global hotkey registered: Cmd+Shift+Space")
    }

    // ------------------------------------------------------------------------
    // MARK: - Window Management
    // ------------------------------------------------------------------------

    /// **Technical**: Toggles main window visibility - shows if hidden, hides if visible.
    ///
    /// **Why toggle**: Single hotkey to both show and hide is more intuitive
    /// than separate show/hide commands. User builds muscle memory.
    ///
    /// **Product Context**: Quick dismiss is important - user invokes BubbleVoice,
    /// asks a question, gets answer, presses hotkey again to dismiss and continue work.
    private func toggleMainWindow() {
        if let window = NSApp.windows.first(where: { $0.title.contains("BubbleVoice") || !$0.title.isEmpty }) {
            mainWindow = window
            if window.isVisible && window.isKeyWindow {
                // Window is visible and focused - hide it
                window.orderOut(nil)
                print("[AppDelegate] Main window hidden")
            } else {
                // Window is hidden or not focused - show and focus it
                showMainWindow()
            }
        } else {
            // No window found - this shouldn't happen with WindowGroup
            print("[AppDelegate] Warning: No main window found")
        }
    }

    /// **Technical**: Shows and activates the main application window.
    ///
    /// **Why activate + makeKeyAndOrderFront**:
    /// - activate() brings app to foreground
    /// - makeKeyAndOrderFront() focuses the specific window
    /// Both are needed to ensure user can immediately interact.
    @objc private func showMainWindow() {
        NSApp.activate(ignoringOtherApps: true)

        if let window = NSApp.windows.first(where: { !$0.title.isEmpty || $0.contentView != nil }) {
            mainWindow = window
            window.makeKeyAndOrderFront(nil)
            print("[AppDelegate] Main window shown")
        }
    }

    /// **Technical**: Handler for status item button click.
    /// Shows the main window when user clicks menu bar icon.
    @objc private func statusItemClicked() {
        showMainWindow()
    }

    /// **Technical**: Creates a new conversation and shows window.
    /// Will reset conversation state when ConversationOrchestrator is implemented.
    @objc private func newConversation() {
        print("[AppDelegate] New conversation requested")
        showMainWindow()
        // TODO: Reset conversation state via AppState when implemented
    }

    /// **Technical**: Opens the Settings window using SwiftUI Settings scene.
    ///
    /// **Why NSApp.sendAction**: This triggers the SwiftUI Settings scene
    /// through the responder chain, which is the cleanest way to open settings
    /// from AppKit code.
    @objc private func openSettings() {
        print("[AppDelegate] Opening settings")
        // This triggers the SwiftUI Settings scene
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }
}

// ============================================================================
// MARK: - Preview / Testing Support
// ============================================================================

#if DEBUG
extension AppDelegate {
    /// **Technical**: Test helper to simulate hotkey press.
    /// Useful for UI testing without actually triggering Carbon events.
    func simulateHotkeyPress() {
        toggleMainWindow()
    }
}
#endif
