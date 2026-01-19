# BubbleVoice Mac - Build Checklist

> **Generated:** January 18, 2026  
> **Source:** PRD_BUBBLEVOICE_MAC.md & TECHNICAL_SPEC_BUBBLEVOICE_MAC.md  
> **Purpose:** Step-by-step implementation guide for Claude Code agents
> **Companion:** HUMAN_IN_THE_LOOP.md (required reading)

---

## Overview

This checklist breaks down the BubbleVoice Mac build into phases, with each phase containing discrete, testable tasks. Each task is designed to be completable by a single Claude Code session.

**Timeline Target:** 12 weeks to v1.0 beta

### 🔴 Critical: Human-in-the-Loop Requirements

This project contains **novel UX patterns** that CANNOT be validated by AI alone. See `HUMAN_IN_THE_LOOP.md` for full details.

**Phases blocked until human approval:**
- Phase 2: Turn Detection & Interruption (~4 hours human testing)
- Phase 5: Memory/RAG Experience (~3 hours human testing)
- Phase 6: Bubble System Content (~4 hours human testing)
- Phase 8: UI/Visual Design (~5 hours human testing)

**Estimated Human Time: ~26 hours across 12 weeks**

---

## Phase 0: Project Setup (Week 0-1)

### 0.1 Project Initialization
- [ ] Create new Swift Package project named `BubbleVoiceMac`
- [ ] Configure `Package.swift` with platform requirement `.macOS(.v15)`
- [ ] Set up folder structure per TECHNICAL_SPEC (Sources/, Tests/, Resources/, Documentation/)
- [ ] Add `.gitignore` for macOS/Swift projects
- [ ] Create initial `README.md` with project overview
- [ ] Initialize git repository

### 0.2 Dependencies Setup
- [ ] Add MLX Swift dependency (`ml-explore/mlx-swift`, from: "0.20.0")
- [ ] Add MLX Swift Examples (`ml-explore/mlx-swift-examples`, branch: "main")
- [ ] Add ObjectBox Swift (`objectbox/objectbox-swift`, from: "4.0.0")
- [ ] Add HotKey (`soffes/HotKey`, from: "0.2.0")
- [ ] Add OpenAI Swift (`MacPaw/OpenAI`, from: "0.3.0")
- [ ] Verify all dependencies resolve with `swift package resolve`
- [ ] Run initial build to confirm setup

### 0.3 App Shell Creation
- [ ] Create `BubbleVoiceMacApp.swift` with @main entry point
- [ ] Create `AppDelegate.swift` for menu bar integration
- [ ] Create `AppState.swift` as ObservableObject for global state
- [ ] Add basic menu bar status item
- [ ] Implement global hotkey (Cmd+Shift+Space) skeleton
- [ ] Create empty main window that appears on hotkey

### 0.4 Entitlements & Permissions
- [ ] Create `BubbleVoiceMac.entitlements` file
- [ ] Add microphone permission (`com.apple.security.device.audio-input`)
- [ ] Add speech recognition permission (`com.apple.security.personal-information.speech-recognition`)
- [ ] Add network permission (`com.apple.security.network.client`)
- [ ] Add Metal permission (`com.apple.security.device.metal`)
- [ ] Create `Info.plist` with usage descriptions

### 0.5 Basic Logging Setup
- [ ] Create `LoggingService.swift` using OSLog
- [ ] Define log categories: audio, speech, llm, rag, agent, artifact
- [ ] Add convenience logging methods
- [ ] Test logging appears in Console.app

**Phase 0 Verification:**
- [ ] `swift build` succeeds
- [ ] App launches from Xcode/terminal
- [ ] Menu bar icon appears
- [ ] Global hotkey triggers window
- [ ] Logs appear in Console

### 0.6 First Run Experience Concept (NEW - Human Checkpoint)
- [ ] Create HTML mockup of first run flow
- [ ] Design welcome screen explaining voice-first concept
- [ ] Design permission request screens (mic, speech)
- [ ] Design API key entry flow
- [ ] Create brief tutorial concept
- [ ] **🔴 HUMAN REVIEW: First run mockups (30 min)**
- [ ] Iterate on mockups based on feedback
- [ ] Document approved flow

---

## Phase 1: Voice Pipeline Foundation (Week 1-2)

### 1.1 Audio Engine Manager
- [ ] Create `Core/Audio/AudioEngineManager.swift`
- [ ] Implement AVAudioEngine setup for macOS
- [ ] Configure input node for microphone capture (16kHz mono)
- [ ] Configure output node and player node for TTS playback
- [ ] Implement `start()` and `stop()` methods
- [ ] Add tap on inputNode for continuous capture
- [ ] Calculate and publish audioLevel (RMS) for visualization
- [ ] Add error handling with auto-restart on failure
- [ ] Test: Record 5 seconds, confirm buffer count

### 1.2 Speech Recognition Service
- [ ] Create `Core/Speech/SpeechRecognitionService.swift`
- [ ] Implement SFSpeechRecognizer wrapper
- [ ] Add authorization request flow
- [ ] Enable on-device recognition mode
- [ ] Implement buffer appending from AudioEngineManager
- [ ] Publish partialTranscript (real-time updates)
- [ ] Publish finalTranscript (committed segments)
- [ ] Handle 60-second timeout with auto-restart
- [ ] Test: Speak → see text appear <100ms

### 1.3 Editable Speech Input View
- [ ] Create `Features/Conversation/EditableSpeechInput.swift`
- [ ] Design SwiftUI TextField that shows speech in real-time
- [ ] Allow user to edit/correct before sending
- [ ] Add "Send" button and Enter key binding
- [ ] Show partial vs final text differently (styling)
- [ ] Test: Speak, edit, send → confirm edited text is what's sent

### 1.4 Audio Playback Service
- [ ] Create `Core/Audio/AudioPlaybackService.swift`
- [ ] Accept audio Data and AVAudioFormat
- [ ] Schedule playback through AudioEngineManager's playerNode
- [ ] Implement `play(data:format:completion:)` method
- [ ] Implement `stopPlayback()` for interruption (<100ms)
- [ ] Add playback state tracking (isPlaying)
- [ ] Test: Play sample audio, interrupt mid-playback

### 1.5 Basic Waveform Visualization
- [ ] Create `Features/Conversation/WaveformView.swift`
- [ ] Subscribe to AudioEngineManager.audioLevel
- [ ] Render animated bars or sine wave based on level
- [ ] Use SwiftUI Canvas for performant drawing
- [ ] Test: Visual moves when speaking

**Phase 1 Verification:**
- [ ] Speak → see transcription immediately
- [ ] Can edit transcription before sending
- [ ] Audio playback works
- [ ] Interruption stops playback instantly
- [ ] Waveform responds to voice

---

## Phase 2: Conversation Engine (Week 2-3)

### 2.1 Timer Manager - Core Implementation
- [ ] Create `Core/Conversation/TimerManager.swift`
- [ ] Implement three-timer system (0.5s/1.5s/2.0s)
- [ ] Add `startTimers()`, `resetTimers()`, `invalidateAndClearAll()`
- [ ] Publish llmResult, ttsResult caches
- [ ] Publish isLLMTimerFinished, isTTSTimerFinished, isPlayTimerFinished
- [ ] Add callbacks: onLLMTimerFired, onTTSTimerFired, onPlayTimerFired
- [ ] Test: Silence triggers timers in sequence

### 2.2 Turn Detector
- [ ] Create `Core/Conversation/TurnDetector.swift`
- [ ] Detect silence from speech recognition (no new segments)
- [ ] Detect speech resumption (new segments appear)
- [ ] Integrate with TimerManager (reset on speech, start on silence)
- [ ] Add configurable thresholds
- [ ] Test: Speak-pause-speak → timers reset properly

### 2.3 Interruption Handler
- [ ] Create `Core/Conversation/InterruptionHandler.swift`
- [ ] Detect user speech while AI is speaking
- [ ] Stop audio playback immediately (<100ms)
- [ ] Call TimerManager.invalidateAndClearAll()
- [ ] Clear any pending LLM/TTS responses
- [ ] Update state machine to ready-for-input
- [ ] Test: AI speaking → user speaks → AI stops instantly

### 2.4 Conversation State Machine
- [ ] Create `Core/Conversation/ConversationState.swift`
- [ ] Define states: idle, listening, processing, speaking, interrupted
- [ ] Define valid transitions between states
- [ ] Add validation to prevent invalid transitions
- [ ] Publish currentState for UI binding
- [ ] Test: State transitions are valid throughout conversation

### 2.5 Conversation Orchestrator
- [ ] Create `Core/Conversation/ConversationOrchestrator.swift`
- [ ] Wire together: AudioEngine, SpeechRecognition, TimerManager, InterruptionHandler
- [ ] Implement main conversation loop
- [ ] Handle state transitions
- [ ] Coordinate between components
- [ ] Add comprehensive logging
- [ ] Test: Complete conversation flow works end-to-end

**Phase 2 Verification:**
- [ ] Timer sequence fires correctly (0.5s/1.5s/2.0s)
- [ ] Speaking resets timers
- [ ] Interruption stops AI and clears caches
- [ ] State machine never reaches invalid state
- [ ] Full conversation loop: speak → process → respond → listen

### 🔴 HUMAN CHECKPOINT: Turn Detection & Interruption (BLOCKING)

**This is the most critical human checkpoint. Do not proceed to Phase 3 until approved.**

#### HC-2A: Turn Detection Tuning
- [ ] Build test harness with CONFIGURABLE timers
- [ ] Add sliders: LLM delay (0.3-1.0s), TTS delay (1.0-2.5s), Play delay (1.5-3.0s)
- [ ] **🔴 HUMAN TEST SESSION 1 (1 hour minimum)**
  - Natural conversation scenarios
  - Quick Q&A scenarios
  - Rambling/thinking out loud
  - Document "cut off" and "awkward pause" moments
- [ ] Adjust timer values based on feedback
- [ ] **🔴 HUMAN TEST SESSION 2 (30 min)**
  - Verify improvements
  - Fine-tune values
- [ ] **🔴 HUMAN TEST SESSION 3 if needed**
- [ ] Document final timer values with WHY

**Human must answer YES to all:**
- [ ] "I never feel cut off when pausing to think"
- [ ] "I never feel like I'm waiting awkwardly"
- [ ] "The conversation flows like talking to a thoughtful person"

#### HC-2B: Interruption Experience Polish
- [ ] **🔴 HUMAN TEST: Interrupt at various points**
  - First 2 words of AI response
  - Mid-sentence
  - Near end of response
- [ ] Rate each interruption: Satisfying vs Jarring
- [ ] Tune audio fade-out duration
- [ ] Add visual feedback when interrupted
- [ ] **🔴 HUMAN RETEST after changes**

**Human must answer YES to all:**
- [ ] "Interrupting feels as natural as interrupting a human"
- [ ] "I'm confident the AI heard me immediately"
- [ ] "No stale content ever plays after I interrupt"

**Estimated Human Time: 3-4 hours across 2-3 sessions**

---

## Phase 3: LLM Integration (Week 3-4)

### 3.1 LLM Provider Protocol
- [ ] Create `Core/LLM/LLMProviderProtocol.swift`
- [ ] Define `generate()`, `generateStream()`, `generateStructured()` methods
- [ ] Define `JSONSchema` struct for structured output
- [ ] Add provider metadata (id, name, isAvailable)
- [ ] Test: Protocol compiles, can be implemented

### 3.2 OpenAI Provider (Cloud Fallback - Priority)
- [ ] Create `Core/LLM/OpenAIProvider.swift`
- [ ] Implement LLMProvider protocol
- [ ] Add API key storage using Keychain
- [ ] Implement streaming completion
- [ ] Implement structured JSON output
- [ ] Add error handling (rate limits, timeouts)
- [ ] Add retry logic with exponential backoff
- [ ] Test: Generate response, verify streaming works

### 3.3 Anthropic Provider (Cloud Fallback)
- [ ] Create `Core/LLM/AnthropicProvider.swift`
- [ ] Implement LLMProvider protocol
- [ ] Add API key storage using Keychain
- [ ] Implement streaming completion
- [ ] Implement structured JSON output (using tool_use)
- [ ] Add error handling
- [ ] Test: Generate response from Claude

### 3.4 Local MLX Provider (Future Priority)
- [ ] Create `Core/LLM/LocalMLXProvider.swift`
- [ ] Implement LLMProvider protocol using MLXLLM
- [ ] Add model loading (lazy, on first use)
- [ ] Support 7B and 3B models
- [ ] Implement streaming token generation
- [ ] Handle memory constraints gracefully
- [ ] Test: Local inference produces reasonable output

### 3.5 LLM Router
- [ ] Create `Core/LLM/LLMRouter.swift`
- [ ] Implement provider selection logic
- [ ] Add fallback chain (local → cloud1 → cloud2)
- [ ] Make provider selectable in settings
- [ ] Handle provider unavailability gracefully
- [ ] Test: Automatically falls back when primary fails

### 3.6 Timer-LLM Integration
- [ ] Wire TimerManager.onLLMTimerFired to LLM generation
- [ ] Cache LLM result in TimerManager.llmResult
- [ ] Handle generation cancellation on interruption
- [ ] Test: 0.5s silence → LLM starts → result cached

**Phase 3 Verification:**
- [ ] Cloud LLM generates responses
- [ ] Streaming tokens appear incrementally
- [ ] Structured JSON output is valid
- [ ] Router selects and falls back correctly
- [ ] Timer integration works (LLM starts at 0.5s)

---

## Phase 4: TTS Integration (Week 4-5)

### 4.1 TTS Provider Protocol
- [ ] Create `Core/TTS/TTSProviderProtocol.swift`
- [ ] Define `synthesize()` and `synthesizeStream()` methods
- [ ] Define `TTSVoice` and `TTSResult` structs
- [ ] Add provider metadata
- [ ] Test: Protocol compiles

### 4.2 macOS TTS Provider
- [ ] Create `Core/TTS/MacOSTTSProvider.swift`
- [ ] Implement using NSSpeechSynthesizer
- [ ] List available system voices
- [ ] Generate audio data from text
- [ ] Support voice selection
- [ ] Test: Text → audio plays correctly

### 4.3 Cloud TTS Provider (ElevenLabs/PlayHT)
- [ ] Create `Core/TTS/CloudTTSProvider.swift`
- [ ] Implement API integration
- [ ] Add API key storage
- [ ] Support streaming audio
- [ ] Add voice selection
- [ ] Handle rate limits
- [ ] Test: Higher quality TTS works

### 4.4 TTS Cache Manager
- [ ] Create `Core/TTS/TTSCacheManager.swift`
- [ ] Cache recent TTS outputs
- [ ] Use LRU eviction strategy
- [ ] Store in temp directory
- [ ] Clear on app termination
- [ ] Test: Same text doesn't re-synthesize

### 4.5 Timer-TTS Integration
- [ ] Wire TimerManager.onTTSTimerFired to TTS generation
- [ ] Use cached LLM result as input
- [ ] Cache TTS result in TimerManager.ttsResult
- [ ] Handle generation cancellation on interruption
- [ ] Test: 1.5s silence → TTS starts → audio cached

### 4.6 Timer-Playback Integration
- [ ] Wire TimerManager.onPlayTimerFired to audio playback
- [ ] Use cached TTS result
- [ ] Coordinate with InterruptionHandler
- [ ] Update ConversationState to "speaking"
- [ ] Test: 2.0s silence → audio plays

**Phase 4 Verification:**
- [ ] TTS generates audio from text
- [ ] Multiple TTS providers work
- [ ] Caching prevents redundant synthesis
- [ ] Timer sequence complete: LLM(0.5s) → TTS(1.5s) → Play(2.0s)
- [ ] Full voice loop works: speak → AI responds with voice

---

## Phase 5: RAG & Memory (Week 5-6)

### 5.1 Embedding Service
- [ ] Create `Core/RAG/EmbeddingService.swift`
- [ ] Implement using MLXEmbedders
- [ ] Load embedding model (e.g., nomic-embed-text)
- [ ] Add batch embedding support
- [ ] Target <15ms per embedding
- [ ] Test: Text → 768D vector

### 5.2 Vector Store Service
- [ ] Create `Core/RAG/VectorStoreService.swift`
- [ ] Implement using ObjectBox HNSW
- [ ] Configure HNSW parameters (M=24, ef=150)
- [ ] Add index/search/delete operations
- [ ] Support 100k+ vectors
- [ ] Target <15ms query latency
- [ ] Test: Insert 1000 vectors, search, verify results

### 5.3 Chunking Service
- [ ] Create `Core/RAG/ChunkingService.swift`
- [ ] Implement paragraph-based chunking
- [ ] Add overlap between chunks
- [ ] Handle conversation boundaries
- [ ] Store metadata (timestamp, conversation_id)
- [ ] Test: Long text → proper chunks with overlap

### 5.4 RAG Retrieval Service
- [ ] Create `Core/RAG/RAGRetrievalService.swift`
- [ ] Implement `autoRetrieve()` (3-5 chunks)
- [ ] Implement `expandedRetrieve()` (10-20 chunks)
- [ ] Add hybrid search (vector + keyword)
- [ ] Implement Reciprocal Rank Fusion for merging
- [ ] Target <30ms total latency
- [ ] Test: Query → relevant chunks returned

### 5.5 Context Builder
- [ ] Create `Core/RAG/ContextBuilder.swift`
- [ ] Format RAG chunks for LLM prompt
- [ ] Add conversation history
- [ ] Manage token budget
- [ ] Add system prompt
- [ ] Test: Build prompt with context, fits token limit

### 5.6 Conversation Indexing
- [ ] Implement automatic indexing of new messages
- [ ] Index on conversation end or periodic flush
- [ ] Update index on conversation edit
- [ ] Delete index on conversation delete
- [ ] Test: New conversation → searchable in RAG

**Phase 5 Verification:**
- [ ] Embeddings generate correctly
- [ ] Vector search returns relevant results
- [ ] RAG latency <30ms
- [ ] "What did we discuss about X" returns relevant chunks
- [ ] Context builder produces valid prompts

### 🔴 HUMAN CHECKPOINT: Memory/RAG Experience (BLOCKING)

**Memory can feel magical, creepy, or confusing. Human must validate.**

#### HC-5: Memory Experience Testing
- [ ] **🔴 HUMAN PREREQUISITE: Use app for 5+ conversations over 3+ days**
  - Let RAG accumulate real context
  - Discuss varied topics

- [ ] **🔴 HUMAN TEST: Memory Recall Scenarios**
  - Explicit: "What did we discuss about X?"
  - Implicit: AI naturally references past conversation
  - Rate each memory reference:
    - Accuracy (1-5): Correct recall?
    - Relevance (1-5): Right thing to remember?
    - Comfort (1-5): Helpful or invasive?

- [ ] Identify patterns: When magical vs creepy?
- [ ] Tune AI phrasing for memory references
- [ ] Add transparency: Show/delete what AI remembers
- [ ] **🔴 HUMAN RETEST after tuning**

**Human must answer YES to all:**
- [ ] "Memory recall feels helpful, not surveillance-like"
- [ ] "AI references past conversations naturally"
- [ ] "I trust this with my conversations"
- [ ] "I can easily see/delete what it remembers"

**Estimated Human Time: 3 hours + 3 days of usage**

---

## Phase 6: Agent System (Week 6-7)

### 6.1 Intent Classifier
- [ ] Create `Agents/IntentClassifier.swift`
- [ ] Classify: conversation, artifact_request, memory_query, command
- [ ] Use lightweight LLM call or rule-based
- [ ] Return confidence scores
- [ ] Test: Different intents classified correctly

### 6.2 Conversation Agent
- [ ] Create `Agents/ConversationAgent.swift`
- [ ] Handle main response generation
- [ ] Integrate RAG context automatically
- [ ] Support conversation continuity
- [ ] Handle edge cases (empty input, etc.)
- [ ] Test: Natural conversation flow

### 6.3 Bubble Agent
- [ ] Create `Agents/BubbleAgent.swift`
- [ ] Generate 3-5 afterthought bubbles
- [ ] Enforce ≤7 words per bubble
- [ ] Make contextually relevant
- [ ] Run in parallel with ConversationAgent
- [ ] Test: Bubbles generated alongside response

### 6.4 Artifact Agent
- [ ] Create `Agents/ArtifactAgent.swift`
- [ ] Detect artifact generation requests
- [ ] Generate valid JSON for artifact types
- [ ] Support: progressChart, dataTable, comparisonCard, checklist, timeline
- [ ] Validate output against schemas
- [ ] Test: "Create a pros cons list" → valid JSON

### 6.5 Agent Coordinator
- [ ] Create `Agents/AgentCoordinator.swift`
- [ ] Orchestrate all agents
- [ ] Run bubble agent in parallel
- [ ] Route to artifact agent when appropriate
- [ ] Combine outputs into AgentResponse
- [ ] Test: Full coordinated response works

**Phase 6 Verification:**
- [ ] Intents classified correctly
- [ ] Conversation agent produces good responses
- [ ] Bubbles appear with responses
- [ ] Artifact requests generate valid JSON
- [ ] All agents coordinate smoothly

### 🔴 HUMAN CHECKPOINT: Bubble Content Quality (BLOCKING)

**Bubbles are the MOST experimental feature. They could be brilliant, meh, or annoying.**

#### HC-6: Bubble Content Iteration (High Iteration Count Expected)

- [ ] Configure bubble agent with tuneable parameters:
  - Number of bubbles (1-7)
  - Types enabled (question/probe/memory/suggestion/action)
  - Relevance threshold
  
- [ ] **🔴 HUMAN TEST CORPUS: Real Conversations (NOT demos)**
  - 10 conversations about work projects
  - 10 conversations about personal decisions
  - 10 conversations about creative brainstorming
  
- [ ] **🔴 HUMAN RATES EACH BUBBLE:**
  - Relevance (1-5): Does this relate to what I said?
  - Usefulness (1-5): Would I want to explore this?
  - Timing (1-5): Right moment?
  - Tone (1-5): Helpful vs nosy?

- [ ] Analyze: Which types score highest? When intrusive?
- [ ] Tune bubble agent prompts
- [ ] **🔴 ITERATION 2: Retest with new parameters**
- [ ] **🔴 ITERATION 3-5: Continue until scores average >4.0**
- [ ] **🔴 ITERATION 6-10 if needed for edge cases**

**Human must answer YES:**
- [ ] "These bubbles actually help me think"
- [ ] "Bubbles feel like helpful suggestions, not spam"
- [ ] "I've clicked bubbles that led somewhere useful"
- [ ] "Memory-based bubbles feel insightful, not creepy"

**Estimated Human Time: 4+ hours across many sessions**
**Estimated Iterations: 5-10 cycles (most iteration here)**

---

## Phase 7: Artifact System (Week 7-8)

### 7.1 Artifact Type Definitions
- [ ] Create `Artifacts/ArtifactTypes/Artifact.swift` (base enum)
- [ ] Create `ProgressChartArtifact.swift`
- [ ] Create `DataTableArtifact.swift`
- [ ] Create `ComparisonCardArtifact.swift`
- [ ] Create `ChecklistArtifact.swift`
- [ ] Create `TimelineArtifact.swift`
- [ ] All types conform to ArtifactProtocol
- [ ] Test: All types encode/decode correctly

### 7.2 Artifact Validator
- [ ] Create `Artifacts/ArtifactValidator.swift`
- [ ] Validate JSON against artifact schemas
- [ ] Return specific validation errors
- [ ] Support partial validation
- [ ] Test: Invalid JSON caught with clear errors

### 7.3 Artifact Patcher
- [ ] Create `Artifacts/ArtifactPatcher.swift`
- [ ] Implement JSON Patch (RFC 6902)
- [ ] Support: add, remove, replace, move, copy, test
- [ ] Apply patches to artifacts
- [ ] Handle patch failures gracefully
- [ ] Test: Patch operations work correctly

### 7.4 Artifact Manager
- [ ] Create `Artifacts/ArtifactManager.swift`
- [ ] Implement CRUD operations
- [ ] Add version history (keep last 10)
- [ ] Implement revert functionality
- [ ] Persist to disk (JSON files)
- [ ] Load on app start
- [ ] Test: Create, update, revert, persist, load

### 7.5 Artifact Renderers - SwiftUI Views
- [ ] Create `Features/Artifacts/ArtifactRenderers/ProgressChartView.swift`
- [ ] Create `Features/Artifacts/ArtifactRenderers/DataTableView.swift`
- [ ] Create `Features/Artifacts/ArtifactRenderers/ComparisonCardView.swift`
- [ ] Create `Features/Artifacts/ArtifactRenderers/ChecklistView.swift`
- [ ] Create `Features/Artifacts/ArtifactRenderers/TimelineView.swift`
- [ ] Test: Each renderer displays artifact correctly

### 7.6 Artifact Viewer UI
- [ ] Create `Features/Artifacts/ArtifactViewerView.swift`
- [ ] Create `Features/Artifacts/ArtifactTabBar.swift`
- [ ] Display current conversation's artifacts
- [ ] Support tab switching between artifacts
- [ ] Handle empty state
- [ ] Test: Artifacts appear and switch correctly

**Phase 7 Verification:**
- [ ] All artifact types work
- [ ] Validation catches bad JSON
- [ ] Patching updates artifacts correctly
- [ ] Version history enables revert
- [ ] SwiftUI renders all artifact types beautifully
- [ ] Artifact viewer shows conversation artifacts

---

## Phase 8: User Interface (Week 8-9)

### 8.1 Three-Panel Main Layout
- [ ] Create main window with three resizable panels
- [ ] Left: History panel
- [ ] Center: Artifact viewer
- [ ] Right: Conversation/voice interface
- [ ] Support collapsing panels
- [ ] Add dividers with drag handles
- [ ] Test: Layout works, panels resize

### 8.2 History Panel
- [ ] Create `Features/History/HistoryListView.swift`
- [ ] Create `Features/History/HistoryItemView.swift`
- [ ] List conversations grouped by date
- [ ] Show title, preview, timestamp
- [ ] Support conversation selection
- [ ] Add delete swipe action
- [ ] Test: History displays and selects correctly

### 8.3 History Search
- [ ] Create `Features/History/HistorySearchView.swift`
- [ ] Add search field
- [ ] Search conversation titles and content
- [ ] Use RAG for semantic search
- [ ] Highlight matches
- [ ] Test: Search finds relevant conversations

### 8.4 Conversation Panel Refinement
- [ ] Create `Features/Conversation/ConversationView.swift` (main)
- [ ] Create `Features/Conversation/TranscriptView.swift` (message list)
- [ ] Display conversation messages
- [ ] Show user vs assistant styling
- [ ] Auto-scroll to latest
- [ ] Show thinking/processing states
- [ ] Test: Messages display correctly

### 8.5 Bubble Display
- [ ] Create `Features/Conversation/BubbleDisplayView.swift`
- [ ] Render bubbles as floating elements
- [ ] Add tap-to-save interaction
- [ ] Show 3-5 bubbles max
- [ ] Animate bubble appearance
- [ ] Test: Bubbles appear and are tappable

### 8.6 Settings Window
- [ ] Create `Features/Settings/SettingsView.swift`
- [ ] Create `Features/Settings/LLMSettingsView.swift`
- [ ] Create `Features/Settings/VoiceSettingsView.swift`
- [ ] Create `Features/Settings/MemorySettingsView.swift`
- [ ] Create `Features/Settings/APIKeySettingsView.swift`
- [ ] Add model selection, voice selection, memory settings
- [ ] Secure API key entry with Keychain storage
- [ ] Test: Settings save and apply

### 8.7 Floating Window Mode
- [ ] Implement floating/compact window mode
- [ ] Add always-on-top option
- [ ] Support Cmd+Shift+Space to toggle
- [ ] Minimize to voice-only mode
- [ ] Test: Floating mode works from any app

### 8.8 Design System
- [ ] Create `UI/Design/ColorTokens.swift`
- [ ] Create `UI/Design/Typography.swift`
- [ ] Create `UI/Design/Spacing.swift`
- [ ] Implement Liquid Glass aesthetic
- [ ] Add translucent materials
- [ ] Create `UI/Components/GlassButton.swift`
- [ ] Test: Consistent styling throughout

### 8.9 Accessibility Identifiers for UI Automation
> **Purpose:** Add accessibility identifiers to ALL interactive elements for XCUITest automation.
> This enables Playwright-like automated UI testing for native macOS apps.

- [ ] Add `.accessibilityIdentifier()` to ALL buttons in the app
- [ ] Add identifiers to voice activation button: `"voiceActivationButton"`
- [ ] Add identifiers to conversation panel: `"conversationPanel"`, `"transcriptView"`
- [ ] Add identifiers to history panel: `"historyPanel"`, `"historySearchField"`
- [ ] Add identifiers to artifact viewer: `"artifactViewer"`, `"artifactTabBar"`
- [ ] Add identifiers to settings: `"settingsWindow"`, `"llmProviderPicker"`
- [ ] Add identifiers to bubbles: `"bubbleContainer"`, `"bubble_0"`, `"bubble_1"`, etc.
- [ ] Add identifiers to waveform: `"waveformView"`, `"audioLevelIndicator"`
- [ ] Add identifiers to state indicators: `"listeningIndicator"`, `"processingIndicator"`
- [ ] Add identifiers to text fields: `"userInputField"`, `"responseTextView"`
- [ ] Create `UI/Design/AccessibilityIdentifiers.swift` with all identifier constants
- [ ] Document identifier naming convention in code comments

**Why Accessibility Identifiers:**
- Enables XCUITest to find and interact with UI elements (like Playwright selectors)
- Supports macOS-UI-Automation-MCP for Claude Code testing
- Also improves VoiceOver accessibility as a bonus
- Critical for automated screenshot capture and visual regression testing

**Phase 8 Verification:**
- [ ] Three-panel layout works
- [ ] History lists and selects conversations
- [ ] Search finds conversations
- [ ] Bubbles display and interact
- [ ] Settings save correctly
- [ ] Floating mode works
- [ ] Design looks polished (Liquid Glass)
- [ ] All interactive elements have accessibility identifiers
- [ ] AccessibilityIdentifiers.swift contains all constants

### 🔴 HUMAN CHECKPOINT: Visual Design & UI (BLOCKING)

**AI cannot judge "beautiful" or "premium feel" - human required.**

#### HC-8A: HTML Prototyping Phase (BEFORE SwiftUI)

- [ ] Create HTML prototypes folder: `prototypes/`
- [ ] **Create mockup: Main conversation view**
- [ ] **Create mockup: Artifact viewer**
- [ ] **Create mockup: History panel**
- [ ] **Create mockup: Settings**
- [ ] **Create mockup: First run experience**

- [ ] **🔴 HUMAN REVIEW SESSION 1 (1 hour)**
  - Open each HTML in browser
  - Rate: "Does this feel premium?" (1-5)
  - Rate: "Does this feel native to Mac?" (1-5)
  - Rate: "Would I show this to others?" (1-5)
  - Note: What feels cheap or generic?

- [ ] Iterate on HTML mockups (fast!)
  - Color palette adjustments
  - Typography refinements
  - Spacing and layout changes
  - Glass/translucency levels

- [ ] **🔴 HUMAN REVIEW SESSION 2 (30 min)**
- [ ] **🔴 HUMAN REVIEW SESSION 3-5 if needed**
- [ ] **Document approved designs with screenshots**

**Only proceed to SwiftUI after HTML mockups approved**

#### HC-8B: Bubble UI Design (Separate Track)

- [ ] Create HTML prototypes of bubble designs:
  - Floating pills near transcript
  - Side panel list
  - Subtle inline suggestions
  - Overlay cards
  - Minimalist dots that expand

- [ ] **🔴 HUMAN A/B COMPARISON:**
  - "Which feels more natural?"
  - "Which is less distracting?"
  - "Which would you actually click?"

- [ ] For chosen design, iterate on:
  - Animation style (fade, slide, pop)
  - Duration visible before fade
  - Position on screen
  - Dismiss behavior

- [ ] **🔴 HUMAN TEST with real conversations**
- [ ] **🔴 ITERATE until human loves bubble UX**

**Human must answer YES to all:**
- [ ] "The app looks and feels premium"
- [ ] "It fits naturally with macOS aesthetic"
- [ ] "Nothing looks cheap or AI-generated"
- [ ] "Animations feel smooth and intentional"
- [ ] "I'd show this app to friends"
- [ ] "I look forward to seeing bubbles appear"

**Estimated Human Time: 5 hours across multiple sessions**
**Estimated Iterations: 5-10 on mockups, 2-3 on SwiftUI**

---

## Phase 9: Data Persistence (Week 9-10)

### 9.1 Conversation Storage
- [ ] Set up ObjectBox database
- [ ] Create `Conversation` entity
- [ ] Create `Message` entity
- [ ] Implement save/load operations
- [ ] Handle migrations
- [ ] Test: Conversations persist across app restarts

### 9.2 Keychain Service
- [ ] Create `Services/KeychainService.swift`
- [ ] Store API keys securely
- [ ] Support read/write/delete
- [ ] Handle Keychain errors
- [ ] Test: Keys stored and retrieved correctly

### 9.3 User Preferences
- [ ] Create `Services/UserDefaultsService.swift`
- [ ] Store non-sensitive preferences
- [ ] Support observation for SwiftUI
- [ ] Define preference keys
- [ ] Test: Preferences persist

### 9.4 Model Download Management
- [ ] Implement MLX model downloading
- [ ] Show download progress
- [ ] Store models in appropriate location
- [ ] Handle download failures
- [ ] Test: Model downloads and loads

### 9.5 Data Export/Import
- [ ] Export conversations to JSON
- [ ] Import conversations from JSON
- [ ] Support selective export
- [ ] Test: Round-trip export/import works

**Phase 9 Verification:**
- [ ] All data persists correctly
- [ ] API keys secure in Keychain
- [ ] Preferences save
- [ ] Models download successfully
- [ ] Export/import works

---

## Phase 10: Polish & Optimization (Week 10-11)

### 10.1 Performance Optimization
- [ ] Profile LLM latency, optimize <500ms first token
- [ ] Profile RAG latency, optimize <30ms
- [ ] Profile memory usage, stay <8GB with local LLM
- [ ] Optimize UI rendering to 60fps
- [ ] Add lazy loading where appropriate
- [ ] Test: All latency targets met

### 10.2 Error Handling Polish
- [ ] Add user-friendly error messages
- [ ] Implement recovery flows
- [ ] Add retry UI for transient failures
- [ ] Log errors comprehensively
- [ ] Test: Errors handled gracefully

### 10.3 Accessibility
- [ ] Add VoiceOver labels
- [ ] Support keyboard navigation
- [ ] Ensure color contrast
- [ ] Test with accessibility features

### 10.4 Animation & Microinteractions
- [ ] Add smooth transitions between states
- [ ] Animate bubble appearance
- [ ] Animate waveform
- [ ] Add loading states
- [ ] Polish all interactions
- [ ] Test: Feels premium and responsive

### 10.5 UI Automation Testing Infrastructure (Playwright-like)
> **Purpose:** Create automated UI testing capability similar to Playwright for web apps.
> Enables screenshot capture, visual regression, and E2E interaction testing.
> **Reference:** See `UI_TESTING_INFRASTRUCTURE.md` for detailed implementation guide.

#### UI-A: XCUITest Target Setup
- [ ] Create `Tests/BubbleVoiceMacUITests/` directory
- [ ] Create `BubbleVoiceMacUITests.swift` main test file
- [ ] Configure XCUITest target in Package.swift or Xcode project
- [ ] Verify UI test target builds: `xcodebuild build-for-testing -scheme BubbleVoiceMac`
- [ ] Create test utilities: `UITestHelpers.swift` for common operations

#### UI-B: Screenshot Capture System
- [ ] Implement `takeScreenshot(named:)` helper function
- [ ] Create `test-screenshots/` directory for output
- [ ] Add screenshot capture at key UI states:
  - App launch / main window
  - Voice activation (listening state)
  - Processing state (thinking indicator)
  - Response display
  - Bubble appearance
  - Settings panel open
  - History panel expanded
  - Artifact viewer with content
- [ ] Configure screenshot attachment to test results
- [ ] Create shell script: `test-scripts/capture-screenshots.sh`

#### UI-C: Animation & Transition Tests
- [ ] Test: Voice button state transitions (idle → listening → processing → responding)
- [ ] Test: Waveform animation during speech (verify it animates, capture frames)
- [ ] Test: Bubble appearance animation (verify bubbles animate in)
- [ ] Test: Panel collapse/expand animations
- [ ] Test: Loading state transitions
- [ ] Test: Error state display and recovery
- [ ] Measure: Animation frame rate (target 60fps, flag if drops below 30fps)
- [ ] Capture: Video recording of key animation sequences (Xcode 15+)

#### UI-D: E2E Interaction Flow Tests
- [ ] Test: App launch → window appears → ready state
- [ ] Test: Click voice button → listening state activates
- [ ] Test: Cmd+Shift+Space → floating window appears
- [ ] Test: Settings menu → settings panel opens → changes save
- [ ] Test: History panel → select conversation → loads correctly
- [ ] Test: Artifact tab switching → correct artifact displays
- [ ] Test: Bubble tap → bubble action executes
- [ ] Test: Window resize → layout adapts correctly

#### UI-E: Visual Regression Baseline
- [ ] Capture baseline screenshots for all major UI states
- [ ] Store baselines in `test-screenshots/baselines/`
- [ ] Create comparison script: `test-scripts/compare-screenshots.sh`
- [ ] Document acceptable visual differences (e.g., timestamps, dynamic content)
- [ ] Set up diff image generation for failed comparisons

#### UI-F: Claude Code Integration (macOS-UI-Automation-MCP)
- [ ] Install macOS-UI-Automation-MCP: `pip install macos-ui-automation-mcp`
- [ ] Configure MCP in Claude Code settings (`.claude.json` or `~/.claude.json`)
- [ ] Grant Accessibility permissions to Terminal/IDE
- [ ] Grant Screen Recording permissions to Terminal/IDE
- [ ] Test: Claude can list BubbleVoice windows
- [ ] Test: Claude can click UI elements by accessibility identifier
- [ ] Test: Claude can take screenshots via MCP
- [ ] Create prompt templates for common UI test scenarios
- [ ] Document MCP usage in `UI_TESTING_INFRASTRUCTURE.md`

#### UI-G: CI/CD Integration
- [ ] Create GitHub Actions workflow: `.github/workflows/ui-tests.yml`
- [ ] Configure xcodebuild test command for CI
- [ ] Set up test result artifact upload (screenshots, videos)
- [ ] Configure failure notifications
- [ ] Add badge to README for UI test status

**Section 10.5 Verification:**
- [ ] XCUITest target builds and runs
- [ ] Screenshots captured at all key UI states
- [ ] Animation tests verify smooth transitions
- [ ] E2E tests cover main user flows
- [ ] Visual regression baselines established
- [ ] macOS-UI-Automation-MCP works with Claude Code
- [ ] CI pipeline runs UI tests automatically

**Test Commands Quick Reference:**
```bash
# Run all UI tests
xcodebuild test -scheme BubbleVoiceMac -destination 'platform=macOS' \
    -only-testing:BubbleVoiceMacUITests 2>&1 | tail -100

# Run specific test
xcodebuild test -scheme BubbleVoiceMac -destination 'platform=macOS' \
    -only-testing:BubbleVoiceMacUITests/testAnimationFrameRate

# Capture screenshots only (no assertions)
xcodebuild test -scheme BubbleVoiceMac -destination 'platform=macOS' \
    -only-testing:BubbleVoiceMacUITests/ScreenshotTests

# Quick window screenshot
screencapture -l $(osascript -e 'tell app "System Events" to get id of window 1 of process "BubbleVoiceMac"') screenshot.png
```

### 10.6 Code Review & Cleanup
- [ ] Remove dead code
- [ ] Ensure consistent code style
- [ ] Add missing comments
- [ ] Review all TODO comments
- [ ] Test: Code is clean and maintainable

**Phase 10 Verification:**
- [ ] Performance targets met
- [ ] Errors handled well
- [ ] Accessible to all users
- [ ] Animations feel polished
- [ ] Code is clean

---

## Phase 10.5: Sweet Spot Identification & Optimization (Week 10-11)

> **Purpose:** Run systematic experiments to identify optimal parameters and thresholds.
> These are AI-driven experiments that measure performance, not subjective UX decisions.

### 10.5.1 Timer Duration Sweet Spot
- [ ] Create test harness for timer variations
- [ ] Test timer combinations: (0.3s/1.0s/1.5s), (0.5s/1.5s/2.0s), (0.7s/2.0s/2.5s)
- [ ] Measure: false positive rate (premature triggers), false negative rate (missed turns)
- [ ] Test with varied speech patterns: fast talkers, slow talkers, pauses for thought
- [ ] Record 50+ test conversations with each timing configuration
- [ ] Analyze: which timing feels most natural? (quantify via user ratings 1-10)
- [ ] Document: optimal timer values with rationale

### 10.5.2 RAG Retrieval Count Optimization
- [ ] Create test corpus: 1000+ past conversations
- [ ] Test retrieval counts: 3, 5, 10, 15, 20, 30 results
- [ ] Measure: retrieval latency (target <20ms P95)
- [ ] Measure: relevance score of top results (precision@k)
- [ ] Measure: LLM response quality with different context amounts
- [ ] Test query: "What did I say about my vacation?"
- [ ] Analyze: diminishing returns point (where more results don't help)
- [ ] Document: optimal retrieval count with latency/quality tradeoff

### 10.5.3 Context Window Utilization
- [ ] Create test with varying conversation history lengths
- [ ] Test: 0 turns, 5 turns, 10 turns, 20 turns, 50 turns in context
- [ ] Measure: LLM response quality degradation
- [ ] Measure: first token latency increase
- [ ] Identify: at what point does context become "too much"?
- [ ] Test: with and without RAG summarization
- [ ] Document: optimal context window size (number of turns to keep)

### 10.5.4 LLM Temperature & Sampling Optimization
- [ ] Test temperatures: 0.3, 0.5, 0.7, 0.9, 1.1
- [ ] Test top_p: 0.7, 0.8, 0.9, 0.95, 1.0
- [ ] Measure: response creativity vs. coherence
- [ ] Test 100 prompts per configuration
- [ ] Have users rate naturalness (1-10 scale)
- [ ] Identify: sweet spot for conversational AI (not too robotic, not too random)
- [ ] Document: optimal temperature/top_p settings

### 10.5.5 TTS Voice Selection
- [ ] List all available macOS voices (184 available)
- [ ] Test top 20 most natural-sounding voices
- [ ] Measure: speaking rate (words per minute)
- [ ] Test: user preference across age groups
- [ ] Test: clarity for different accent backgrounds
- [ ] Identify: top 5 default voices with rationale
- [ ] Document: recommended voice by user persona

### 10.5.6 Audio Buffer Size Optimization
- [ ] Test buffer sizes: 512, 1024, 2048, 4096 samples
- [ ] Measure: end-to-end audio latency (mic to speaker)
- [ ] Measure: CPU usage per configuration
- [ ] Measure: speech recognition accuracy (smaller buffers = less context)
- [ ] Identify: optimal buffer size balancing latency vs. quality
- [ ] Document: buffer size with performance characteristics

### 10.5.7 Bubble Frequency & Timing
- [ ] Test bubble generation rates: every 10s, 30s, 60s, 120s
- [ ] Test bubble trigger: pure time-based vs. conversation lulls
- [ ] Measure: user annoyance vs. usefulness (survey)
- [ ] Test: bubble content relevance score
- [ ] Identify: sweet spot where bubbles are helpful not intrusive
- [ ] Document: optimal bubble frequency and trigger logic

### 10.5.8 Embedding Model Quality vs. Speed
- [ ] Test embedding models: nomic-embed-text-v1.5 (default), alternatives
- [ ] Measure: embedding generation time
- [ ] Measure: RAG retrieval precision@5
- [ ] Test: quantized vs. full precision
- [ ] Identify: fastest model meeting quality threshold
- [ ] Document: recommended embedding model with benchmarks

### 10.5.9 LLM Model Selection (Local vs. Cloud)
- [ ] Test local models: Llama 3.2 3B, Llama 3.2 1B, Qwen 2.5 3B
- [ ] Test cloud models: GPT-4o-mini, Claude Sonnet, Gemini Flash
- [ ] Measure: first token latency, total latency
- [ ] Measure: response quality (human ratings)
- [ ] Measure: RAM usage (local), API cost (cloud)
- [ ] Identify: best default model by hardware tier (8GB, 16GB, 32GB+ RAM)
- [ ] Document: model selection matrix

### 10.5.10 Memory/Conversation Chunk Size
- [ ] Test chunk sizes: 100, 250, 500, 1000 tokens
- [ ] Measure: retrieval precision (do we get the right context?)
- [ ] Measure: storage efficiency (how many chunks in DB?)
- [ ] Test: overlapping vs. non-overlapping chunks
- [ ] Identify: optimal chunk size for semantic search
- [ ] Document: chunking strategy with rationale

**Phase 10.5 Verification:**
- [ ] All experiments completed with documented results
- [ ] Optimal parameters identified for each system
- [ ] Sweet spot documentation added to TECHNICAL_SPEC.md
- [ ] Configuration defaults updated based on findings
- [ ] Performance baseline established for regression testing

**🔬 Experiment Methodology:**
- Use consistent test corpus across experiments
- Record all measurements in structured format (CSV/JSON)
- Use statistical significance testing (t-test, ANOVA)
- Document experiment setup for reproducibility
- Create automated scripts for each experiment

---

## Phase 11: Testing & QA (Week 11-12)

### 11.1 Unit Tests
- [ ] TimerManager tests (95% coverage target)
- [ ] InterruptionHandler tests (90% coverage)
- [ ] ArtifactPatcher tests (95% coverage)
- [ ] IntentClassifier tests (80% coverage)
- [ ] ChunkingService tests (85% coverage)
- [ ] All tests pass

### 11.2 Integration Tests
- [ ] Voice-to-response flow
- [ ] Interruption handling
- [ ] RAG retrieval pipeline
- [ ] Artifact generation
- [ ] Conversation persistence
- [ ] All integration tests pass

### 11.3 Performance Tests
- [ ] RAG query <20ms P95
- [ ] LLM first token <500ms
- [ ] Memory under 8GB
- [ ] Audio latency <100ms
- [ ] UI at 60fps
- [ ] All benchmarks pass

### 11.4 User Acceptance Testing
- [ ] Test natural conversation flow
- [ ] Test turn detection accuracy
- [ ] Test interruption responsiveness
- [ ] Test memory recall
- [ ] Test artifact usefulness
- [ ] UAT criteria met

### 11.5 Bug Fixing
- [ ] Fix all critical bugs
- [ ] Fix all high-priority bugs
- [ ] Document known issues
- [ ] Regression test fixes

**Phase 11 Verification:**
- [ ] All unit tests pass
- [ ] All integration tests pass
- [ ] Performance benchmarks met
- [ ] UAT criteria satisfied
- [ ] No critical/high bugs remain

---

## Phase 12: Release Preparation (Week 12)

### 12.1 Build & Signing
- [ ] Configure Release build
- [ ] Code sign with Developer ID
- [ ] Notarize with Apple
- [ ] Create DMG installer
- [ ] Test installation flow

### 12.2 Auto-Update Setup
- [ ] Integrate Sparkle framework
- [ ] Set up appcast server
- [ ] Configure update checking
- [ ] Test update flow

### 12.3 Documentation
- [ ] Write user guide
- [ ] Create FAQ
- [ ] Document keyboard shortcuts
- [ ] Create troubleshooting guide

### 12.4 Launch Preparation
- [ ] Final QA pass
- [ ] Prepare release notes
- [ ] Set up support channels
- [ ] Prepare marketing materials

### 12.5 Launch
- [ ] Upload to distribution server
- [ ] Announce release
- [ ] Monitor for issues
- [ ] Respond to feedback

**Phase 12 Verification:**
- [ ] App notarized and installable
- [ ] Auto-update works
- [ ] Documentation complete
- [ ] Ready for users!

---

## Success Criteria Summary

| Milestone | Criteria |
|-----------|----------|
| M1: Voice Works (Week 2) | Speak → see text → hear response |
| M2: Feels Natural (Week 4) | Turn detection + interruption smooth |
| M3: Remembers (Week 6) | RAG retrieves relevant past conversations |
| M4: Creates Value (Week 8) | Artifacts generated and useful |
| M5: Beta Ready (Week 10) | Feature complete, stable |
| M6: Launch (Week 12) | Public release |

---

## Notes for Claude Code Agents

1. **One task at a time** - Complete and verify each checkbox before moving on
2. **Run builds frequently** - `swift build` after each file change
3. **Write extensive comments** - Follow the commenting guidelines in CLAUDE.md
4. **Test as you go** - Don't wait until Phase 11 for testing
5. **Use Ralph Wiggum loops** - For complex tasks, iterate until verification passes
6. **🔴 STOP at Human Checkpoints** - Do not proceed past HC markers without human approval
7. **Create HTML prototypes for UI** - Iterate on HTML before SwiftUI (faster feedback loops)
8. **Document WHY after human decisions** - Capture reasoning, not just final values

---

## 🔴 Human Checkpoint Summary

| Checkpoint | Phase | Estimated Time | Blocking? |
|------------|-------|----------------|-----------|
| HC-0: First Run Concept | 0.6 | 30 min | Soft |
| HC-2A: Turn Detection | 2 | 2-3 hours | **YES** |
| HC-2B: Interruption | 2 | 1 hour | **YES** |
| HC-5: Memory Experience | 5 | 3 hours + usage | **YES** |
| HC-6: Bubble Content | 6 | 4+ hours | **YES** |
| HC-8A: Visual Design | 8 | 3 hours | **YES** |
| HC-8B: Bubble UI | 8 | 2 hours | **YES** |
| HC-11: First Run Final | 11 | 1 hour | Soft |
| **Total** | - | **~18-26 hours** | - |

### Human Checkpoint Rules

1. **Cannot skip** - Each HC must be completed before phase closes
2. **Document everything** - Why decisions were made, what didn't work
3. **Real usage required** - No contrived demos for testing
4. **Iterate until approved** - May take 3-10 cycles per checkpoint
5. **Human has veto** - If human says "not ready", keep iterating

### Prototype Workflow for UI Checkpoints

```bash
# Create prototype
mkdir -p prototypes
# Claude creates HTML file

# Open for human review
open -a "Google Chrome" prototypes/conversation-view-v1.html

# Human provides feedback via markdown or voice
# Claude iterates on HTML (fast!)

# ONLY after approval, implement in SwiftUI
```

---

## Human Acceptance Criteria Summary

**For release, human must confirm ALL:**

### Turn Detection & Flow
- [ ] "Conversation feels natural, not robotic"
- [ ] "Never cut off, never awkward pauses"
- [ ] "Interruption is satisfying"

### Memory & Intelligence  
- [ ] "Memory feels magical, not creepy"
- [ ] "Bubbles actually help me think"
- [ ] "Artifacts save me time"

### Visual & Polish
- [ ] "App looks premium and native"
- [ ] "I'd recommend this to friends"
- [ ] "First run was delightful"

---

**See `HUMAN_IN_THE_LOOP.md` for detailed checkpoint processes.**

---

**End of Build Checklist**
