// swift-tools-version: 6.0
// ============================================================================
// Package.swift - BubbleVoice Mac Swift Package Definition
// ============================================================================
//
// **Technical**: Defines the Swift package structure, dependencies, targets,
// and build settings for BubbleVoice Mac application.
//
// **Platform**: macOS 15.0+ (Sequoia) - Required for Liquid Glass UI features
// and latest SwiftUI capabilities.
//
// **Dependencies**:
// - MLX Swift: Local on-device ML inference for LLM and embeddings
// - MLX Swift Examples: Contains MLXLLM and MLXEmbedders helpers
// - ObjectBox: Local vector database for RAG with HNSW support
// - HotKey: Global hotkey support for Cmd+Shift+Space activation
// - OpenAI: Cloud LLM fallback provider
//
// **Why Swift Package Manager**: SPM provides native Apple tooling integration,
// works seamlessly with Xcode and command-line builds, and handles dependency
// resolution. We chose SPM over CocoaPods/Carthage for simplicity and
// modern Swift ecosystem alignment.
//
// **Product Context**: This is the root configuration for the BubbleVoice Mac
// voice AI assistant application. The app provides voice-first interaction
// with AI using a novel "bubble" system for proactive suggestions.
//
// **Spec Reference**: TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 2.1
// ============================================================================

import PackageDescription

let package = Package(
    // --------------------------------------------------------------------
    // Package Identity
    // --------------------------------------------------------------------
    // **Why BubbleVoiceMac**: Single-word camelCase name follows Swift
    // package naming conventions. "Mac" suffix distinguishes from potential
    // iOS version in the future.
    name: "BubbleVoiceMac",

    // --------------------------------------------------------------------
    // Platform Requirements
    // --------------------------------------------------------------------
    // **Why macOS 15.0**: This is the minimum version supporting:
    // - Liquid Glass UI aesthetic (macOS 15 Sequoia feature)
    // - Latest SwiftUI improvements needed for our UI
    // - Metal 3 features for MLX inference performance
    // - Enhanced AVFoundation audio APIs
    //
    // **Because**: We prioritized cutting-edge UX over backwards compatibility.
    // Users running older macOS versions are typically not early adopters of
    // AI voice assistant apps anyway.
    platforms: [
        .macOS(.v15)
    ],

    // --------------------------------------------------------------------
    // Products
    // --------------------------------------------------------------------
    // **Technical**: We produce an executable app, not a library.
    // The executable is the main BubbleVoice Mac application.
    products: [
        .executable(
            name: "BubbleVoiceMac",
            targets: ["BubbleVoiceMac"]
        )
    ],

    // --------------------------------------------------------------------
    // Dependencies
    // --------------------------------------------------------------------
    // **Technical**: External packages required for the application.
    // Each dependency was chosen for specific capabilities and is documented
    // with why we chose it and any alternatives considered.
    //
    // **Phase 0 Note**: MLX Swift and related LLM packages will be added in
    // Phase 3 when we implement local inference. For now, we focus on core
    // app shell dependencies. The mlx-swift-examples package no longer
    // exposes MLXLLM/MLXEmbedders as library products - we'll need to
    // integrate the source directly or use swift-transformers.
    dependencies: [
        // ----------------------------------------------------------------
        // HotKey - Global Keyboard Shortcuts
        // ----------------------------------------------------------------
        // **Why HotKey**: Simple, well-maintained library for registering
        // global hotkeys that work even when app is in background.
        //
        // **Technical**: Uses Carbon Event Manager under the hood (the only
        // way to register global hotkeys on macOS).
        //
        // **Because**: Cmd+Shift+Space is our primary activation method.
        // Users need to invoke BubbleVoice from any app without switching.
        .package(
            url: "https://github.com/soffes/HotKey.git",
            from: "0.2.0"
        ),

        // ----------------------------------------------------------------
        // OpenAI Swift - Cloud LLM Provider
        // ----------------------------------------------------------------
        // **Why OpenAI Package**: Official-quality Swift client for OpenAI
        // API. Used as cloud fallback when local MLX inference isn't available
        // or user prefers cloud models.
        //
        // **Alternatives Considered**:
        // - Raw URLSession: More control but reinventing the wheel
        // - Other OpenAI packages: MacPaw's is well-maintained and popular
        //
        // **Because**: We need reliable cloud fallback for users without
        // sufficient RAM for local models or who want GPT-4 quality.
        .package(
            url: "https://github.com/MacPaw/OpenAI.git",
            from: "0.3.0"
        )

        // ----------------------------------------------------------------
        // DEFERRED TO PHASE 3: Local ML Dependencies
        // ----------------------------------------------------------------
        // The following will be added when implementing local LLM inference:
        // - MLX Swift (ml-explore/mlx-swift) - Core tensor operations
        // - Swift Transformers (huggingface/swift-transformers) - Model loading
        //
        // DEFERRED TO PHASE 5: Vector Database
        // - ObjectBox (objectbox/objectbox-swift) - HNSW vector search
        //   Note: ObjectBox requires additional setup (code generation)
        //   that is better done in the RAG implementation phase.
    ],

    // --------------------------------------------------------------------
    // Targets
    // --------------------------------------------------------------------
    // **Technical**: Targets define what gets built. We have the main
    // executable target and a test target.
    targets: [
        // ----------------------------------------------------------------
        // Main Application Target
        // ----------------------------------------------------------------
        // **Technical**: The executable target containing all application code.
        // Dependencies are linked from the packages defined above.
        //
        // **Path**: Sources/BubbleVoiceMac - follows Swift package conventions
        .executableTarget(
            name: "BubbleVoiceMac",
            dependencies: [
                // HotKey for global keyboard shortcut (Cmd+Shift+Space)
                // **Technical**: Enables activation from any app
                .product(name: "HotKey", package: "HotKey"),

                // OpenAI for cloud LLM fallback
                // **Technical**: Primary LLM provider until local inference added
                .product(name: "OpenAI", package: "OpenAI")

                // PHASE 3: Will add MLX, MLXNN, MLXRandom for local inference
                // PHASE 5: Will add ObjectBox for vector database/RAG
            ],
            path: "Sources/BubbleVoiceMac",
            // **Why Exclude**: Info.plist and entitlements are Xcode-specific
            // metadata files that SPM doesn't process. They're kept in Resources
            // for organization but excluded from the build. When building with
            // Xcode, these will be properly handled by the project settings.
            exclude: [
                "Resources/Info.plist",
                "Resources/BubbleVoiceMac.entitlements"
            ],
            // **Swift Settings**: Enable strict concurrency for Swift 6
            swiftSettings: [
                // Enable complete concurrency checking for Swift 6 readiness
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // ----------------------------------------------------------------
        // Test Target
        // ----------------------------------------------------------------
        // **Technical**: Unit and integration tests for the application.
        // Tests the main target's public interfaces.
        .testTarget(
            name: "BubbleVoiceMacTests",
            dependencies: ["BubbleVoiceMac"],
            path: "Tests/BubbleVoiceMacTests"
        )
    ],

    // --------------------------------------------------------------------
    // Swift Language Mode
    // --------------------------------------------------------------------
    // **Why Swift 6**: Latest language version provides best concurrency
    // support (actors, async/await, Sendable checking) which is critical
    // for our audio pipeline and real-time processing.
    //
    // **Technical**: Using swiftLanguageModes instead of deprecated
    // swiftLanguageVersions for Swift 6 compatibility.
    swiftLanguageModes: [.v6]
)
