// ============================================================================
// APIKeyManager.swift - Secure API Key Storage and Management
// ============================================================================
//
// TECHNICAL: Manages secure storage and retrieval of API keys for LLM providers
// using macOS Keychain. Provides validation and user-facing configuration.
//
// PRODUCT CONTEXT: Users need to provide their own API keys for:
// - OpenAI (GPT models)
// - Anthropic (Claude models)
// - Google (Gemini models)
//
// This allows users to:
// - Use their own billing/quotas
// - Keep control of their API usage
// - Switch between providers easily
//
// WHY KEYCHAIN: macOS Keychain provides:
// - Encrypted storage (AES-256)
// - OS-level security
// - Automatic backup/sync (if iCloud Keychain enabled)
// - No need to implement our own encryption
//
// BECAUSE: Storing API keys in UserDefaults or files is insecure.
// Keys could be extracted from app bundle or backups.
//
// SECURITY BEST PRACTICES:
// - Keys never logged
// - Keys never sent to our servers
// - Keys only used for direct API calls to providers
// - Keys can be deleted by user at any time
//
// SPEC REFERENCE: TECHNICAL_SPEC Section 4.3, BUILD_CHECKLIST Phase 3.2
//
// HISTORY:
// - 2026-01-18: Initial implementation
// - Keychain-based secure storage
// - Validation and testing
//
// ============================================================================

import Foundation
import Security

// ============================================================================
// MARK: - API Provider Type Extension
// ============================================================================
/// Extension to LLMProviderType for API key management.
extension LLMProviderType {
    
    /// Keychain service identifier.
    ///
    /// TECHNICAL: Must match the service names used when saving keys.
    /// Format: com.bubblevoice.<provider>
    var keychainService: String {
        return "com.bubblevoice.\(rawValue)"
    }
    
    /// Latest recommended model for this provider.
    ///
    /// TECHNICAL: Based on Jan 2026 API research.
    /// Updated to latest available models.
    public var latestModel: String {
        switch self {
        case .local:
            // Local MLX models
            return "mlx-community/Llama-3.2-3B-Instruct-4bit"
        case .openai:
            // GPT-5.2 is latest flagship (Dec 2025)
            // GPT-4o being deprecated Feb 16, 2026
            return "gpt-5.2"
        case .anthropic:
            // Claude 3.5 Sonnet latest (Oct 2024 snapshot)
            return "claude-3-5-sonnet-20241022"
        case .gemini:
            // Gemini 2.5 Flash-Lite (Jan 2026)
            // Fastest, most cost-effective: $0.10/1M input, $0.40/1M output
            // 887 tokens/sec, 1M context window
            return "gemini-2.5-flash-lite"
        }
    }
    
    /// Supports structured output.
    ///
    /// TECHNICAL: Based on latest API capabilities.
    public var supportsStructuredOutput: Bool {
        switch self {
        case .local:
            // MLX models support JSON mode
            return true
        case .openai:
            // GPT-5.x supports response_format with json_schema
            return true
        case .anthropic:
            // Claude supports tool_use for structured output
            return true
        case .gemini:
            // Gemini supports responseSchema in generationConfig
            return true
        }
    }
}

// ============================================================================
// MARK: - APIKeyManager
// ============================================================================
/// Manages secure storage of API keys using macOS Keychain.
///
/// TECHNICAL: Uses Security framework for Keychain access.
/// Thread-safe actor implementation.
///
/// PRODUCT: Central hub for API key management.
///
/// DATE: 2026-01-18
public actor APIKeyManager {
    
    // ========================================================================
    // MARK: - Singleton
    // ========================================================================
    
    /// Shared instance.
    public static let shared = APIKeyManager()
    
    private init() {
        Log.app("[APIKeyManager] Initialized")
    }
    
    // ========================================================================
    // MARK: - Keychain Operations
    // ========================================================================
    
    /// Save API key to Keychain.
    ///
    /// TECHNICAL: Uses SecItemAdd or SecItemUpdate for storage.
    /// Keys are encrypted by macOS automatically.
    ///
    /// PRODUCT: Called when user enters/updates their API key.
    ///
    /// - Parameters:
    ///   - key: API key to store
    ///   - provider: Provider type
    /// - Throws: KeychainError if save fails
    public func saveAPIKey(_ key: String, for provider: LLMProviderType) throws {
        guard !key.isEmpty else {
            throw KeychainError.emptyKey
        }
        
        let account = provider.rawValue
        let service = provider.keychainService
        
        // Convert key to Data
        guard let keyData = key.data(using: .utf8) else {
            throw KeychainError.invalidData
        }
        
        // Check if key already exists
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        
        if status == errSecSuccess {
            // Key exists, update it
            let attributes: [String: Any] = [
                kSecValueData as String: keyData
            ]
            
            let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
            
            guard updateStatus == errSecSuccess else {
                throw KeychainError.updateFailed(updateStatus)
            }
            
            Log.app("[APIKeyManager] Updated API key for \(provider.displayName)")
            
        } else {
            // Key doesn't exist, add it
            var addQuery = query
            addQuery[kSecValueData as String] = keyData
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
            
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            
            guard addStatus == errSecSuccess else {
                throw KeychainError.saveFailed(addStatus)
            }
            
            Log.app("[APIKeyManager] Saved API key for \(provider.displayName)")
        }
    }
    
    /// Retrieve API key from Keychain.
    ///
    /// TECHNICAL: Uses SecItemCopyMatching to retrieve encrypted data.
    ///
    /// - Parameter provider: Provider type
    /// - Returns: API key, or nil if not found
    /// - Throws: KeychainError if retrieval fails
    public func getAPIKey(for provider: LLMProviderType) throws -> String? {
        let account = provider.rawValue
        let service = provider.keychainService
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess else {
            if status == errSecItemNotFound {
                return nil
            }
            throw KeychainError.retrievalFailed(status)
        }
        
        guard let keyData = result as? Data,
              let key = String(data: keyData, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        
        return key
    }
    
    /// Delete API key from Keychain.
    ///
    /// TECHNICAL: Uses SecItemDelete to remove key.
    ///
    /// PRODUCT: Called when user wants to remove their key.
    ///
    /// - Parameter provider: Provider type
    /// - Throws: KeychainError if deletion fails
    public func deleteAPIKey(for provider: LLMProviderType) throws {
        let account = provider.rawValue
        let service = provider.keychainService
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deletionFailed(status)
        }
        
        Log.app("[APIKeyManager] Deleted API key for \(provider.displayName)")
    }
    
    /// Check if API key exists for provider.
    ///
    /// - Parameter provider: Provider type
    /// - Returns: True if key exists
    public func hasAPIKey(for provider: LLMProviderType) -> Bool {
        return (try? getAPIKey(for: provider)) != nil
    }
    
    // ========================================================================
    // MARK: - Validation
    // ========================================================================
    
    /// Validate API key by making a test request.
    ///
    /// TECHNICAL: Makes a minimal API call to verify key works.
    /// For OpenAI: GET /models
    /// For Anthropic: POST /messages with minimal input
    /// For Gemini: GET /models
    ///
    /// PRODUCT: Called when user enters a key to verify it works.
    ///
    /// - Parameters:
    ///   - key: API key to validate
    ///   - provider: Provider type
    /// - Returns: True if key is valid
    public func validateAPIKey(_ key: String, for provider: LLMProviderType) async -> Bool {
        guard !key.isEmpty else { return false }
        
        Log.app("[APIKeyManager] Validating API key for \(provider.displayName)")
        
        switch provider {
        case .local:
            // Local models don't need API key validation
            return true
        case .openai:
            return await validateOpenAIKey(key)
        case .anthropic:
            return await validateAnthropicKey(key)
        case .gemini:
            return await validateGeminiKey(key)
        }
    }
    
    /// Validate OpenAI API key.
    private func validateOpenAIKey(_ key: String) async -> Bool {
        // Test with /models endpoint
        guard let url = URL(string: "https://api.openai.com/v1/models") else {
            return false
        }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 10
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                return httpResponse.statusCode == 200
            }
            return false
        } catch {
            Log.app("[APIKeyManager] OpenAI validation failed: \(error)", level: .error)
            return false
        }
    }
    
    /// Validate Anthropic API key.
    private func validateAnthropicKey(_ key: String) async -> Bool {
        // Test with minimal message request
        guard let url = URL(string: "https://api.anthropic.com/v1/messages") else {
            return false
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10
        
        let body: [String: Any] = [
            "model": "claude-3-5-sonnet-20241022",
            "max_tokens": 10,
            "messages": [
                ["role": "user", "content": "Hi"]
            ]
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                return httpResponse.statusCode == 200
            }
            return false
        } catch {
            Log.app("[APIKeyManager] Anthropic validation failed: \(error)", level: .error)
            return false
        }
    }
    
    /// Validate Gemini API key.
    private func validateGeminiKey(_ key: String) async -> Bool {
        // Test with /models endpoint
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1/models?key=\(key)") else {
            return false
        }
        
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                return httpResponse.statusCode == 200
            }
            return false
        } catch {
            Log.app("[APIKeyManager] Gemini validation failed: \(error)", level: .error)
            return false
        }
    }
}

// ============================================================================
// MARK: - KeychainError
// ============================================================================
/// Errors that can occur during Keychain operations.
public enum KeychainError: Error, LocalizedError {
    case emptyKey
    case invalidData
    case saveFailed(OSStatus)
    case updateFailed(OSStatus)
    case retrievalFailed(OSStatus)
    case deletionFailed(OSStatus)
    
    public var errorDescription: String? {
        switch self {
        case .emptyKey:
            return "API key cannot be empty"
        case .invalidData:
            return "Invalid key data"
        case .saveFailed(let status):
            return "Failed to save key to Keychain (status: \(status))"
        case .updateFailed(let status):
            return "Failed to update key in Keychain (status: \(status))"
        case .retrievalFailed(let status):
            return "Failed to retrieve key from Keychain (status: \(status))"
        case .deletionFailed(let status):
            return "Failed to delete key from Keychain (status: \(status))"
        }
    }
}
