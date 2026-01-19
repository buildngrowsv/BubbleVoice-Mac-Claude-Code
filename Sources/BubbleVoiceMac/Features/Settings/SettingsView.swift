// ============================================================================
// SettingsView.swift - Main Settings Window
// ============================================================================
//
// TECHNICAL: SwiftUI settings view with tabs for different configuration areas.
// Uses native macOS settings window integration via Settings scene.
//
// PRODUCT CONTEXT: Users need to configure:
// - API keys for LLM providers
// - Voice preferences (TTS voice, speed)
// - Model selection and parameters
// - Memory/RAG settings
// - App behavior (hotkey, startup)
//
// WHY TABBED: Different settings categories are logically separate.
// Tabs provide familiar macOS settings UX (like System Preferences).
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 5.1.4, BUILD_CHECKLIST Phase 8.3
//
// HISTORY:
// - 2026-01-18: Initial implementation with API keys and voice tabs
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - SettingsView
// ============================================================================

/// Main settings view with tabbed interface.
///
/// TECHNICAL: Uses TabView with .automatic style for native macOS appearance.
/// Each tab contains a specialized settings view.
///
/// PRODUCT: Central location for all user configuration. Accessible via
/// Cmd+, or from the app menu.
struct SettingsView: View {
    
    // -------------------------------------------------------------------------
    // MARK: - Environment
    // -------------------------------------------------------------------------
    
    @EnvironmentObject var appState: AppState
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    var body: some View {
        TabView {
            // -----------------------------------------------------------------
            // API Keys Tab
            // -----------------------------------------------------------------
            APIKeySettingsView()
                .tabItem {
                    Label("API Keys", systemImage: "key.fill")
                }
                .tag(SettingsTab.apiKeys)
            
            // -----------------------------------------------------------------
            // Voice Tab
            // -----------------------------------------------------------------
            VoiceSettingsView()
                .tabItem {
                    Label("Voice", systemImage: "waveform")
                }
                .tag(SettingsTab.voice)
            
            // -----------------------------------------------------------------
            // Model Tab
            // -----------------------------------------------------------------
            ModelSettingsView()
                .tabItem {
                    Label("Model", systemImage: "cpu")
                }
                .tag(SettingsTab.model)
            
            // -----------------------------------------------------------------
            // General Tab
            // -----------------------------------------------------------------
            GeneralSettingsView()
                .tabItem {
                    Label("General", systemImage: "gear")
                }
                .tag(SettingsTab.general)
        }
        .frame(width: 550, height: 450)
        // ACCESSIBILITY: settingsWindow identifier for UI automation testing
        // Used to verify settings window opens via Cmd+, or menu
        .accessibilityIdentifier(AccessibilityIdentifiers.settingsWindow)
    }
}

// ============================================================================
// MARK: - Settings Tab Enum
// ============================================================================

/// Tab identifiers for settings view.
enum SettingsTab: Hashable {
    case apiKeys
    case voice
    case model
    case general
}

// ============================================================================
// MARK: - Voice Settings View
// ============================================================================

/// Voice and TTS settings.
///
/// TECHNICAL: Configures TTS voice selection, speed, and audio preferences.
///
/// PRODUCT: Users can choose their preferred AI voice and adjust speed
/// to match their listening preference.
struct VoiceSettingsView: View {
    
    @State private var selectedVoice: String = "Samantha"
    @State private var speechRate: Double = 1.0
    @State private var volume: Double = 0.8
    @State private var availableVoices: [String] = []
    
    var body: some View {
        Form {
            Section {
                // ACCESSIBILITY: voicePicker for voice selection testing
                Picker("Voice", selection: $selectedVoice) {
                    ForEach(availableVoices, id: \.self) { voice in
                        Text(voice).tag(voice)
                    }
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.voicePicker)
                
                HStack {
                    Text("Speed")
                    // ACCESSIBILITY: speakingRateSlider for speed adjustment testing
                    Slider(value: $speechRate, in: 0.5...2.0, step: 0.1)
                        .accessibilityIdentifier(AccessibilityIdentifiers.speakingRateSlider)
                    Text(String(format: "%.1fx", speechRate))
                        .frame(width: 40)
                }
                
                HStack {
                    Text("Volume")
                    Slider(value: $volume, in: 0...1, step: 0.1)
                    Text("\(Int(volume * 100))%")
                        .frame(width: 40)
                }
                
                // ACCESSIBILITY: testVoiceButton for voice preview testing
                Button("Test Voice") {
                    testVoice()
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.testVoiceButton)
            } header: {
                Text("Text-to-Speech")
            } footer: {
                Text("Uses macOS built-in voices. More voices available in System Settings → Accessibility → Spoken Content")
            }
            
            Section {
                Toggle("Enable Voice Activity Detection", isOn: .constant(true))
                Toggle("Auto-start listening on launch", isOn: .constant(false))
            } header: {
                Text("Voice Input")
            }
        }
        .formStyle(.grouped)
        .task {
            loadVoices()
        }
    }
    
    private func loadVoices() {
        // Get available macOS voices
        let voices = NSSpeechSynthesizer.availableVoices
        availableVoices = voices.compactMap { voice in
            // Extract voice name from identifier
            let components = voice.rawValue.split(separator: ".")
            return components.last.map(String.init)
        }.sorted()
        
        // Default to Samantha if available
        if !availableVoices.contains(selectedVoice) {
            selectedVoice = availableVoices.first ?? "Samantha"
        }
    }
    
    private func testVoice() {
        Task {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/say")
            process.arguments = ["-v", selectedVoice, "-r", String(Int(speechRate * 180)), "Hello! I'm your BubbleVoice assistant."]
            try? process.run()
        }
    }
}

// ============================================================================
// MARK: - Model Settings View
// ============================================================================

/// LLM model selection and parameters.
///
/// TECHNICAL: Configures which model to use, temperature, max tokens, etc.
///
/// PRODUCT: Advanced users can fine-tune AI behavior. Defaults are
/// carefully chosen for voice conversation.
struct ModelSettingsView: View {
    
    @State private var selectedProvider: LLMProviderType = .gemini
    @State private var temperature: Double = 0.7
    @State private var maxTokens: Int = 500
    @State private var useStreaming: Bool = true
    
    var body: some View {
        Form {
            Section {
                // ACCESSIBILITY: llmProviderPicker for provider selection testing
                Picker("Provider", selection: $selectedProvider) {
                    Text("OpenAI (GPT-5.2)").tag(LLMProviderType.openai)
                    Text("Anthropic (Claude 3 Haiku)").tag(LLMProviderType.anthropic)
                    Text("Google (Gemini 2.5 Flash-Lite)").tag(LLMProviderType.gemini)
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.llmProviderPicker)
                
                Text(modelDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("LLM Provider")
            }
            
            Section {
                HStack {
                    Text("Temperature")
                    // ACCESSIBILITY: temperatureSlider for temperature adjustment testing
                    Slider(value: $temperature, in: 0...1, step: 0.1)
                        .accessibilityIdentifier(AccessibilityIdentifiers.temperatureSlider)
                    Text(String(format: "%.1f", temperature))
                        .frame(width: 30)
                }
                
                Stepper("Max Tokens: \(maxTokens)", value: $maxTokens, in: 100...2000, step: 100)
                
                Toggle("Stream Responses", isOn: $useStreaming)
            } header: {
                Text("Generation Parameters")
            } footer: {
                Text("Lower temperature = more focused. Higher = more creative. Streaming enables real-time TTS.")
            }
        }
        .formStyle(.grouped)
    }
    
    private var modelDescription: String {
        switch selectedProvider {
        case .openai:
            return "GPT-5.2: Latest flagship model. High quality, fast responses."
        case .anthropic:
            return "Claude 3 Haiku: Fast and efficient. Good for quick conversations."
        case .gemini:
            return "Gemini 2.5 Flash-Lite: Fastest (887 tok/s), cheapest ($0.10/1M tokens), 1M context window. RECOMMENDED."
        case .local:
            return "Local model using MLX. Private, offline, no API costs."
        }
    }
}

// ============================================================================
// MARK: - General Settings View
// ============================================================================

/// General app settings.
///
/// TECHNICAL: Configures app behavior, hotkeys, startup preferences.
///
/// PRODUCT: Controls how BubbleVoice integrates with the user's workflow.
struct GeneralSettingsView: View {
    
    @State private var launchAtLogin: Bool = false
    @State private var showInDock: Bool = false
    @State private var globalHotkey: String = "⌘⇧Space"
    @State private var enableSoundEffects: Bool = true
    
    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                Toggle("Show in Dock", isOn: $showInDock)
            } header: {
                Text("Startup")
            } footer: {
                Text("BubbleVoice lives in your menu bar. Enable Dock icon if you prefer.")
            }
            
            Section {
                HStack {
                    Text("Activate BubbleVoice")
                    Spacer()
                    Text(globalHotkey)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.2))
                        .cornerRadius(6)
                }
                
                Text("Press the hotkey anywhere to start talking")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Global Hotkey")
            }
            
            Section {
                Toggle("Sound Effects", isOn: $enableSoundEffects)
            } header: {
                Text("Audio")
            } footer: {
                Text("Play sounds when starting/stopping listening")
            }
            
            Section {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("0.1.0 (Phase 8)")
                        .foregroundStyle(.secondary)
                }
                
                Link("View on GitHub", destination: URL(string: "https://github.com/bubblevoice/mac")!)
            } header: {
                Text("About")
            }
        }
        .formStyle(.grouped)
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================

#Preview("Settings") {
    SettingsView()
        .environmentObject(AppState())
}

#Preview("Voice Settings") {
    VoiceSettingsView()
}

#Preview("Model Settings") {
    ModelSettingsView()
}

#Preview("General Settings") {
    GeneralSettingsView()
}
