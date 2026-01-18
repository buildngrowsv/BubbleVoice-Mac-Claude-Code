# BubbleVoice Mac - Decisions Log

> **Purpose:** Track architectural and design decisions with rationale  
> **Format:** Context → Options → Decision → Rationale → Implications

---

## 2026-01-18 - Use Claude Code Instead of Cursor for This Project

**Context:** 
Need to choose development environment for BubbleVoice Mac. Could use Cursor (current) or Claude Code (CLI-based).

**Options Considered:**
1. **Cursor IDE** - GUI-based, familiar, good for visual feedback
2. **Claude Code CLI** - Terminal-based, supports parallel instances, Ralph Wiggum loops

**Decision:** Use Claude Code for implementation

**Rationale:**
- Can run multiple parallel instances for different tasks
- Ralph Wiggum verification loops for quality
- Better for automated/batch operations
- Human-in-the-loop checkpoints easier to manage
- Cursor can still be used for viewing/manual editing

**Implications:**
- Need .claude folder with proper configuration
- Need logging infrastructure (logs/)
- Need HTML prototyping workflow for UI
- Human checkpoints require explicit stopping

---

## 2026-01-18 - Three-Timer Values (0.5s/1.5s/2.0s)

**Context:**
Need to set initial values for the turn detection timer system.

**Options Considered:**
1. **Conservative** - 0.7s/2.0s/2.5s (more pause tolerance)
2. **Aggressive** - 0.3s/1.0s/1.5s (faster response)
3. **Balanced (from Accountability)** - 0.5s/1.5s/2.0s (battle-tested)

**Decision:** Start with 0.5s/1.5s/2.0s from Accountability app

**Rationale:**
- These values were tuned through iteration in the reference app
- Provides a known-good starting point
- Will still need human testing and potential adjustment
- Better to start with proven values than guess

**Implications:**
- Timer values should be CONFIGURABLE (not hardcoded)
- Human Checkpoint HC-2A will validate/adjust these
- Document final values after human testing

---

## 2026-01-18 - HTML Prototyping Before SwiftUI

**Context:**
Need to iterate on UI designs quickly before implementing in SwiftUI.

**Options Considered:**
1. **Direct SwiftUI** - Build directly, iterate in code
2. **Figma → SwiftUI** - Design first, then implement
3. **HTML Prototypes → SwiftUI** - Quick HTML iteration, then implement

**Decision:** HTML Prototyping first

**Rationale:**
- HTML is faster to iterate than SwiftUI
- Can open in browser and screenshot for human review
- Changes take seconds, not compile cycles
- Human can review in browser before any Swift code written
- Reduces wasted SwiftUI iteration time

**Implications:**
- Create prototypes/ folder for HTML mockups
- Human checkpoints review HTML first
- Only implement SwiftUI after HTML approved
- May need CSS to approximate Liquid Glass aesthetic

---

## 2026-01-18 - Defer MLX and ObjectBox Dependencies to Later Phases

**Context:**
During Phase 0 setup, discovered that mlx-swift-examples no longer exposes MLXLLM and MLXEmbedders as library products. Need to decide how to proceed with dependencies.

**Options Considered:**
1. **Copy source files** - Copy LLM inference code directly into project
2. **Use swift-transformers directly** - Use HuggingFace's package
3. **Defer to Phase 3** - Only add ML dependencies when implementing local inference
4. **Find alternative package** - Search for different MLX wrapper

**Decision:** Defer MLX and ObjectBox dependencies to Phases 3 and 5 respectively

**Rationale:**
- Phase 0 goal is app shell that builds - ML inference not needed yet
- mlx-swift-examples is an apps/tools repo, not a library repo
- Can research proper MLX integration approach before Phase 3
- ObjectBox requires code generation setup better done in RAG phase
- Keeps Phase 0 focused and reduces complexity
- OpenAI cloud fallback works for early development/testing

**Implications:**
- Package.swift has minimal dependencies (HotKey, OpenAI only)
- Phase 3 will need research on MLX integration options
- May need to copy/adapt code from mlx-swift-examples Applications/
- Consider swift-transformers as alternative for tokenization
- Document this in BUILD_CHECKLIST when updating

---

### Decision: Added Phase 10.5 - Sweet Spot Identification
**Date:** 2026-01-18 13:54  
**Decided By:** User feedback  
**Context:** Need systematic experiments to identify optimal parameters

**The Decision:**
Added new Phase 10.5 with 10 experiment categories:
1. Timer duration optimization
2. RAG retrieval count
3. Context window utilization
4. LLM temperature/sampling
5. TTS voice selection
6. Audio buffer size
7. Bubble frequency
8. Embedding model selection
9. LLM model selection
10. Conversation chunk size

**Rationale:**
- Sweet spot experiments are DIFFERENT from human checkpoints
- Human checkpoints = subjective feel/aesthetic judgment
- Sweet spot experiments = objective metrics-driven optimization
- AI can run experiments and collect data
- Humans still approve final settings based on feel
- Overlapping decisions need both: experiments find candidates, humans pick winner

**Updated Documents:**
- BUILD_CHECKLIST.md: Added Phase 10.5 with detailed experiments
- HUMAN_IN_THE_LOOP.md: Added distinction between checkpoints vs. experiments

**Impact:**
- More rigorous optimization process
- Better documentation of why we chose specific parameters
- Reproducible experiments for future tuning

---

### Decision: AudioPlaybackService - Keep Integrated in AudioEngineManager
**Date:** 2026-01-18 16:20  
**Decided By:** Architecture analysis  
**Context:** Phase 1.4 required decision on whether to create separate AudioPlaybackService or keep playback methods in AudioEngineManager

**The Decision:**
Keep audio playback functionality integrated within AudioEngineManager rather than creating a separate AudioPlaybackService.

**Options Considered:**
1. **Separate AudioPlaybackService** - New service wrapping AudioEngineManager's playerNode
2. **Integrated in AudioEngineManager** - Keep play() and stopPlayback() methods where they are

**Rationale:**
- AudioEngineManager already has complete playback implementation:
  - `play(data:format:completion:)` method
  - `stopPlayback()` method for interruption (<100ms)
  - Player node management and state tracking
- Creating separate service would be a thin wrapper anti-pattern
- Single Responsibility Principle: AudioEngineManager manages the entire audio graph (input + output)
- No additional abstraction needed - playback is inherently part of audio engine management
- Simpler architecture: one less service to coordinate
- Better performance: no extra layer of indirection

**Implications:**
- Phase 1.4 marked complete without new file creation
- AudioEngineManager remains the single source of truth for audio operations
- Future TTS providers will integrate through AudioEngineManager.play()
- Interruption handling stays in AudioEngineManager (simpler state management)

**Spec Reference:** TECHNICAL_SPEC Section 4.1.1 - AudioEngineManager already includes playback methods

---

*Add new decisions above this line*
