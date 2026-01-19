// ============================================================================
// APIKeySettingsView.swift - Settings UI for API Key Management
// ============================================================================
//
// TECHNICAL: SwiftUI view for managing LLM provider API keys.
// Uses APIKeyManager for secure Keychain storage.
//
// PRODUCT CONTEXT: Users need to configure their own API keys before
// using BubbleVoice. This view provides:
// - Text fields for entering keys (secure entry)
// - Validation with visual feedback
// - Save/delete functionality
// - Status indicators for each provider
//
// WHY SEPARATE VIEW: Settings can be complex. Keeping API key management
// in its own view makes the code easier to maintain and test.
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 5.1.4, BUILD_CHECKLIST Phase 8.3
//
// HISTORY:
// - 2026-01-18: Initial implementation
//
// ============================================================================

import SwiftUI

// ============================================================================
// MARK: - APIKeySettingsView
// ============================================================================

/// Settings view for managing LLM provider API keys.
///
/// TECHNICAL: Provides secure input fields for each provider's API key,
/// with validation and Keychain storage via APIKeyManager.
///
/// PRODUCT: Users must enter their own API keys to use cloud LLM providers.
/// The view shows which providers are configured and allows easy management.
struct APIKeySettingsView: View {
    
    // -------------------------------------------------------------------------
    // MARK: - State
    // -------------------------------------------------------------------------
    
    /// API Key Manager for Keychain operations.
    private let keyManager = APIKeyManager.shared
    
    /// Current text in OpenAI key field.
    @State private var openAIKey: String = ""
    
    /// Current text in Anthropic key field.
    @State private var anthropicKey: String = ""
    
    /// Current text in Gemini key field.
    @State private var geminiKey: String = ""
    
    /// Whether OpenAI key is valid.
    @State private var openAIValid: Bool? = nil
    
    /// Whether Anthropic key is valid.
    @State private var anthropicValid: Bool? = nil
    
    /// Whether Gemini key is valid.
    @State private var geminiValid: Bool? = nil
    
    /// Currently validating provider (for loading indicator).
    @State private var validatingProvider: LLMProviderType? = nil
    
    /// Error message to display.
    @State private var errorMessage: String? = nil
    
    /// Success message to display.
    @State private var successMessage: String? = nil
    
    /// Selected default provider.
    @State private var selectedProvider: LLMProviderType = .gemini
    
    // -------------------------------------------------------------------------
    // MARK: - Body
    // -------------------------------------------------------------------------
    
    var body: some View {
        Form {
            // -----------------------------------------------------------------
            // Provider Selection
            // -----------------------------------------------------------------
            Section {
                Picker("Default Provider", selection: $selectedProvider) {
                    ForEach([LLMProviderType.openai, .anthropic, .gemini], id: \.self) { provider in
                        HStack {
                            Text(provider.displayName)
                            if hasKey(for: provider) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            }
                        }
                        .tag(provider)
                    }
                }
                .pickerStyle(.segmented)
                
                Text(selectedProvider.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("LLM Provider")
            } footer: {
                Text("Gemini 2.5 Flash-Lite recommended: fastest (887 tok/s), cheapest ($0.10/1M tokens)")
            }
            
            // -----------------------------------------------------------------
            // OpenAI Section
            // -----------------------------------------------------------------
            Section {
                HStack {
                    SecureField("sk-proj-...", text: $openAIKey)
                        .textFieldStyle(.roundedBorder)
                        .disabled(validatingProvider != nil)
                    
                    statusIcon(for: .openai, valid: openAIValid)
                }
                
                HStack {
                    Button("Validate") {
                        Task { await validateKey(.openai) }
                    }
                    .disabled(openAIKey.isEmpty || validatingProvider != nil)
                    
                    Button("Save") {
                        Task { await saveKey(.openai) }
                    }
                    .disabled(openAIKey.isEmpty || validatingProvider != nil)
                    
                    Button("Delete", role: .destructive) {
                        Task { await deleteKey(.openai) }
                    }
                    .disabled(validatingProvider != nil)
                    
                    if validatingProvider == .openai {
                        ProgressView()
                            .scaleEffect(0.7)
                    }
                }
            } header: {
                HStack {
                    Text("OpenAI")
                    if hasKey(for: .openai) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                    }
                }
            } footer: {
                Text("Model: GPT-5.2 (latest flagship). Get key at platform.openai.com")
            }
            
            // -----------------------------------------------------------------
            // Anthropic Section
            // -----------------------------------------------------------------
            Section {
                HStack {
                    SecureField("sk-ant-...", text: $anthropicKey)
                        .textFieldStyle(.roundedBorder)
                        .disabled(validatingProvider != nil)
                    
                    statusIcon(for: .anthropic, valid: anthropicValid)
                }
                
                HStack {
                    Button("Validate") {
                        Task { await validateKey(.anthropic) }
                    }
                    .disabled(anthropicKey.isEmpty || validatingProvider != nil)
                    
                    Button("Save") {
                        Task { await saveKey(.anthropic) }
                    }
                    .disabled(anthropicKey.isEmpty || validatingProvider != nil)
                    
                    Button("Delete", role: .destructive) {
                        Task { await deleteKey(.anthropic) }
                    }
                    .disabled(validatingProvider != nil)
                    
                    if validatingProvider == .anthropic {
                        ProgressView()
                            .scaleEffect(0.7)
                    }
                }
            } header: {
                HStack {
                    Text("Anthropic (Claude)")
                    if hasKey(for: .anthropic) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                    }
                }
            } footer: {
                Text("Model: Claude 3 Haiku. Get key at console.anthropic.com")
            }
            
            // -----------------------------------------------------------------
            // Gemini Section
            // -----------------------------------------------------------------
            Section {
                HStack {
                    SecureField("AIza...", text: $geminiKey)
                        .textFieldStyle(.roundedBorder)
                        .disabled(validatingProvider != nil)
                    
                    statusIcon(for: .gemini, valid: geminiValid)
                }
                
                HStack {
                    Button("Validate") {
                        Task { await validateKey(.gemini) }
                    }
                    .disabled(geminiKey.isEmpty || validatingProvider != nil)
                    
                    Button("Save") {
                        Task { await saveKey(.gemini) }
                    }
                    .disabled(geminiKey.isEmpty || validatingProvider != nil)
                    
                    Button("Delete", role: .destructive) {
                        Task { await deleteKey(.gemini) }
                    }
                    .disabled(validatingProvider != nil)
                    
                    if validatingProvider == .gemini {
                        ProgressView()
                            .scaleEffect(0.7)
                    }
                }
            } header: {
                HStack {
                    Text("Google Gemini")
                    if hasKey(for: .gemini) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                    }
                    Text("RECOMMENDED")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.green.opacity(0.2))
                        .foregroundColor(.green)
                        .cornerRadius(4)
                }
            } footer: {
                Text("Model: Gemini 2.5 Flash-Lite. Get key at aistudio.google.com")
            }
            
            // -----------------------------------------------------------------
            // Status Messages
            // -----------------------------------------------------------------
            if let error = errorMessage {
                Section {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(error)
                            .foregroundColor(.red)
                    }
                }
            }
            
            if let success = successMessage {
                Section {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text(success)
                            .foregroundColor(.green)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 500, minHeight: 400)
        .task {
            await loadExistingKeys()
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Helper Views
    // -------------------------------------------------------------------------
    
    /// Status icon for a provider.
    @ViewBuilder
    private func statusIcon(for provider: LLMProviderType, valid: Bool?) -> some View {
        if let isValid = valid {
            if isValid {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            } else {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red)
            }
        } else {
            Image(systemName: "questionmark.circle")
                .foregroundColor(.secondary)
        }
    }
    
    /// Check if we have a key for a provider.
    private func hasKey(for provider: LLMProviderType) -> Bool {
        switch provider {
        case .openai: return openAIValid == true
        case .anthropic: return anthropicValid == true
        case .gemini: return geminiValid == true
        case .local: return true
        }
    }
    
    // -------------------------------------------------------------------------
    // MARK: - Actions
    // -------------------------------------------------------------------------
    
    /// Load existing keys from Keychain on view appear.
    private func loadExistingKeys() async {
        // Check which keys exist
        let hasOpenAI = await keyManager.hasAPIKey(for: .openai)
        let hasAnthropic = await keyManager.hasAPIKey(for: .anthropic)
        let hasGemini = await keyManager.hasAPIKey(for: .gemini)
        
        await MainActor.run {
            openAIValid = hasOpenAI ? true : nil
            anthropicValid = hasAnthropic ? true : nil
            geminiValid = hasGemini ? true : nil
            
            // Set masked placeholder if key exists
            if hasOpenAI { openAIKey = "••••••••••••••••••••" }
            if hasAnthropic { anthropicKey = "••••••••••••••••••••" }
            if hasGemini { geminiKey = "••••••••••••••••••••" }
        }
    }
    
    /// Validate a key for a provider.
    private func validateKey(_ provider: LLMProviderType) async {
        await MainActor.run {
            validatingProvider = provider
            errorMessage = nil
            successMessage = nil
        }
        
        let key: String
        switch provider {
        case .openai: key = openAIKey
        case .anthropic: key = anthropicKey
        case .gemini: key = geminiKey
        case .local: return
        }
        
        // Skip if masked
        guard !key.hasPrefix("••") else {
            await MainActor.run {
                validatingProvider = nil
                successMessage = "\(provider.displayName) key already saved and valid"
            }
            return
        }
        
        let isValid = await keyManager.validateAPIKey(key, for: provider)
        
        await MainActor.run {
            switch provider {
            case .openai: openAIValid = isValid
            case .anthropic: anthropicValid = isValid
            case .gemini: geminiValid = isValid
            case .local: break
            }
            
            validatingProvider = nil
            
            if isValid {
                successMessage = "\(provider.displayName) key is valid!"
            } else {
                errorMessage = "\(provider.displayName) key is invalid. Check the key and try again."
            }
        }
    }
    
    /// Save a key for a provider.
    private func saveKey(_ provider: LLMProviderType) async {
        await MainActor.run {
            validatingProvider = provider
            errorMessage = nil
            successMessage = nil
        }
        
        let key: String
        switch provider {
        case .openai: key = openAIKey
        case .anthropic: key = anthropicKey
        case .gemini: key = geminiKey
        case .local: return
        }
        
        // Skip if masked (already saved)
        guard !key.hasPrefix("••") else {
            await MainActor.run {
                validatingProvider = nil
                successMessage = "\(provider.displayName) key already saved"
            }
            return
        }
        
        // First validate
        let isValid = await keyManager.validateAPIKey(key, for: provider)
        
        guard isValid else {
            await MainActor.run {
                validatingProvider = nil
                errorMessage = "\(provider.displayName) key is invalid. Cannot save."
                switch provider {
                case .openai: openAIValid = false
                case .anthropic: anthropicValid = false
                case .gemini: geminiValid = false
                case .local: break
                }
            }
            return
        }
        
        // Save to Keychain
        do {
            try await keyManager.saveAPIKey(key, for: provider)
            
            await MainActor.run {
                switch provider {
                case .openai:
                    openAIValid = true
                    openAIKey = "••••••••••••••••••••"
                case .anthropic:
                    anthropicValid = true
                    anthropicKey = "••••••••••••••••••••"
                case .gemini:
                    geminiValid = true
                    geminiKey = "••••••••••••••••••••"
                case .local: break
                }
                validatingProvider = nil
                successMessage = "\(provider.displayName) key saved securely to Keychain"
            }
        } catch {
            await MainActor.run {
                validatingProvider = nil
                errorMessage = "Failed to save: \(error.localizedDescription)"
            }
        }
    }
    
    /// Delete a key for a provider.
    private func deleteKey(_ provider: LLMProviderType) async {
        await MainActor.run {
            validatingProvider = provider
            errorMessage = nil
            successMessage = nil
        }
        
        do {
            try await keyManager.deleteAPIKey(for: provider)
            
            await MainActor.run {
                switch provider {
                case .openai:
                    openAIKey = ""
                    openAIValid = nil
                case .anthropic:
                    anthropicKey = ""
                    anthropicValid = nil
                case .gemini:
                    geminiKey = ""
                    geminiValid = nil
                case .local: break
                }
                validatingProvider = nil
                successMessage = "\(provider.displayName) key deleted"
            }
        } catch {
            await MainActor.run {
                validatingProvider = nil
                errorMessage = "Failed to delete: \(error.localizedDescription)"
            }
        }
    }
}

// ============================================================================
// MARK: - Preview
// ============================================================================

#Preview("API Key Settings") {
    APIKeySettingsView()
}
