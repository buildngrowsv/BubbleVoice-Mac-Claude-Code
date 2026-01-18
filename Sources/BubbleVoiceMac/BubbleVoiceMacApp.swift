// ============================================================================
// BubbleVoiceMacApp.swift - Application Entry Point
// ============================================================================
//
// **Technical**: This is the @main entry point for the BubbleVoice Mac
// application. It sets up the SwiftUI App lifecycle, configures the AppDelegate
// for menu bar integration, and initializes the global application state.
//
// **Dependencies**:
// - SwiftUI: For declarative UI and App lifecycle
// - AppKit: For NSApplicationDelegate integration (menu bar, dock hiding)
// - AppDelegate: Our custom delegate handling menu bar and global hotkey
// - AppState: Global observable state shared across all views
//
// **Why SwiftUI App lifecycle**: Using the modern SwiftUI App protocol provides
// automatic state management, scene lifecycle, and seamless integration with
// macOS features. We use @NSApplicationDelegateAdaptor to bridge to AppKit
// for features not yet available in pure SwiftUI (menu bar status items).
//
// **Product Context**: BubbleVoice Mac is a voice-first AI assistant that lives
// in the menu bar and can be activated globally via Cmd+Shift+Space. The main
// window shows conversation history, artifacts, and the voice interface.
//
// **History**:
// - 2026-01-18: Initial creation for Phase 0 project setup
//
// **Spec Reference**: TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 3.1
// ============================================================================

import SwiftUI
import AppKit

// ============================================================================
// MARK: - Main Application Entry Point
// ============================================================================

/// **Technical**: The main application struct using SwiftUI App lifecycle.
/// Uses @main attribute to designate this as the app entry point.
///
/// **Why @main on struct**: Swift 5.3+ allows @main on types conforming to
/// App protocol. This replaces the traditional main.swift with AppDelegate
/// pattern while still supporting AppDelegate via adaptor.
///
/// **Dependencies**:
/// - Creates and owns AppState (global state)
/// - Bridges to AppDelegate for menu bar integration
///
/// **Thread Safety**: SwiftUI handles main thread scheduling automatically.
/// AppState is @MainActor to ensure UI-safe state updates.
@main
struct BubbleVoiceMacApp: App {

    // ------------------------------------------------------------------------
    // MARK: - Properties
    // ------------------------------------------------------------------------

    /// **Technical**: Bridge to NSApplicationDelegate for menu bar integration.
    /// The @NSApplicationDelegateAdaptor property wrapper creates the delegate
    /// instance and connects it to NSApplication automatically.
    ///
    /// **Why adaptor pattern**: Pure SwiftUI cannot create menu bar status items
    /// or register global hotkeys. AppDelegate provides AppKit bridge for these
    /// features while keeping main app structure in SwiftUI.
    ///
    /// **Product Context**: Menu bar icon is primary entry point for users who
    /// don't use the Cmd+Shift+Space hotkey.
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// **Technical**: Global application state shared across all views.
    /// @StateObject ensures single instance persists for app lifetime.
    ///
    /// **Why @StateObject here**: Creating AppState at the App level ensures
    /// it's created once and persists for the entire app lifecycle. Child views
    /// access it via @EnvironmentObject.
    ///
    /// **Thread Safety**: AppState is @MainActor, all UI updates happen on main.
    @StateObject private var appState = AppState()

    // ------------------------------------------------------------------------
    // MARK: - Body
    // ------------------------------------------------------------------------

    /// **Technical**: Defines the app's scene structure. Currently uses a
    /// single WindowGroup for the main conversation window.
    ///
    /// **Why WindowGroup**: WindowGroup is the standard macOS window container
    /// that supports multiple windows, state restoration, and proper window
    /// management. We configure it with custom styling.
    ///
    /// **Future Enhancement**: May add additional scenes for:
    /// - Settings window (using Settings scene)
    /// - Quick capture floating window (using Window scene)
    var body: some Scene {

        // --------------------------------------------------------------------
        // Main Application Window
        // --------------------------------------------------------------------
        // **Technical**: The primary window showing conversation interface.
        // Window group allows multiple windows if needed in future.
        //
        // **Product Context**: This is where users see their conversation
        // history, the current voice interaction, AI responses, bubbles,
        // and generated artifacts.
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                // **Why frame constraint**: Ensures reasonable minimum size
                // for the three-panel layout (history, artifacts, conversation)
                .frame(minWidth: 900, minHeight: 600)
        }
        // **Technical**: Window customization using Scene modifiers
        .windowStyle(.automatic)
        // **Why defaultSize**: Sets reasonable initial size on first launch
        // User can resize, and macOS remembers the size for subsequent launches
        .defaultSize(width: 1200, height: 800)
        // **Commands**: Add custom menu bar commands
        .commands {
            // Remove "New Window" since we want single-window app
            CommandGroup(replacing: .newItem) {}
        }

        // --------------------------------------------------------------------
        // Settings Scene (macOS 13+)
        // --------------------------------------------------------------------
        // **Technical**: Native macOS settings window accessed via app menu
        // or Cmd+, keyboard shortcut.
        //
        // **Product Context**: Users configure API keys, voice preferences,
        // LLM provider selection, and memory settings here.
        //
        // **Note**: SettingsView will be implemented in Phase 8
        Settings {
            SettingsPlaceholderView()
                .environmentObject(appState)
        }
    }
}

// ============================================================================
// MARK: - Placeholder Views
// ============================================================================
// **Technical**: Minimal placeholder views for initial build verification.
// These will be replaced with full implementations in later phases.
//
// **Why placeholders**: Swift Package requires valid Swift code in the
// executable target. These minimal views allow the app to build and run
// during Phase 0 setup.

/// **Technical**: Main content view placeholder for the application.
/// Will be replaced with the full three-panel layout in Phase 8.
///
/// **Product Context**: This is where the main conversation UI, history
/// panel, and artifact viewer will live.
struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 20) {
            // Header with app title
            Text("BubbleVoice Mac")
                .font(.largeTitle)
                .fontWeight(.bold)

            // Status indicator
            Text("Status: \(appState.isReady ? "Ready" : "Initializing...")")
                .foregroundStyle(.secondary)

            // Placeholder message
            Text("Voice interface coming in Phase 1")
                .font(.caption)
                .foregroundStyle(.tertiary)

            Spacer()
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // **Why background material**: Preview of Liquid Glass aesthetic
        // Uses translucent material that adapts to light/dark mode
        .background(.ultraThinMaterial)
    }
}

/// **Technical**: Placeholder for settings window.
/// Will be replaced with full settings UI in Phase 8.
///
/// **Product Context**: Users will configure LLM providers, API keys,
/// voice settings, and memory preferences here.
struct SettingsPlaceholderView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 16) {
            Text("Settings")
                .font(.title)

            Text("Settings will be implemented in Phase 8")
                .foregroundStyle(.secondary)

            // Version info
            Text("Version 0.1.0 (Phase 0)")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(40)
        .frame(width: 400, height: 300)
    }
}

// ============================================================================
// MARK: - Preview Provider
// ============================================================================

#Preview("Main Window") {
    ContentView()
        .environmentObject(AppState())
        .frame(width: 1200, height: 800)
}

#Preview("Settings") {
    SettingsPlaceholderView()
        .environmentObject(AppState())
}
