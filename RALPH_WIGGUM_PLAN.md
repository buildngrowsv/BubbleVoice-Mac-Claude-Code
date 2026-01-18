# BubbleVoice Mac - Ralph Wiggum Instance Plan

> **Generated:** January 18, 2026  
> **Purpose:** Plan for parallel Claude Code instances with verification loops

---

## Overview

This document defines which Ralph Wiggum (persistent verification loop) Claude Code instances to run, their roles, and how to orchestrate them for efficient parallel development.

---

## Instance Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    CLAUDE CODE INSTANCE ORCHESTRATION                    │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│   ┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐  │
│   │  IMPLEMENTER    │     │   REVIEWER      │     │   TESTER        │  │
│   │  (Primary)      │     │   (Secondary)   │     │   (Secondary)   │  │
│   │                 │     │                 │     │                 │  │
│   │  - Write code   │────▶│  - Review code  │────▶│  - Run builds   │  │
│   │  - One task     │     │  - Check style  │     │  - Run tests    │  │
│   │  - Ralph loop   │     │  - Find bugs    │     │  - Report       │  │
│   └─────────────────┘     └─────────────────┘     └─────────────────┘  │
│           │                                                             │
│           ▼                                                             │
│   ┌─────────────────────────────────────────────────────────────────┐  │
│   │                        SHARED STATE                              │  │
│   │  logs/PROGRESS_LOG.md    - Current status                       │  │
│   │  logs/sessions/*.md      - Session details                      │  │
│   │  BUILD_CHECKLIST.md      - Task tracking                        │  │
│   └─────────────────────────────────────────────────────────────────┘  │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Phase-by-Phase Instance Plan

### Phase 0: Project Setup (Week 0-1)

**Instances Needed: 1 (IMPLEMENTER only)**

```bash
# Terminal 1: Implementer
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the IMPLEMENTER for BubbleVoice Mac.

FIRST: Read .claude/CLAUDE.md for all rules.
THEN: Read BUILD_CHECKLIST.md to find your current task.
THEN: Execute Phase 0 tasks sequentially.

Use Ralph Wiggum loop for each task:
- Make changes
- Run 'swift build' to verify
- If fails, analyze and retry (max 10 iterations)
- If succeeds, mark task complete and move to next

Log all progress to logs/PROGRESS_LOG.md
Log all decisions to logs/DECISIONS_LOG.md
"
```

**Why single instance:** Setup phase is sequential, dependencies matter, no parallel benefit.

---

### Phase 1: Voice Pipeline (Week 1-2)

**Instances Needed: 2 (IMPLEMENTER + TESTER)**

```bash
# Terminal 1: Implementer
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the IMPLEMENTER for Voice Pipeline (Phase 1).

Focus on:
- AudioEngineManager (1.1)
- SpeechRecognitionService (1.2)
- AudioPlaybackService (1.4)

Use Ralph Wiggum loop:
- Implement one file at a time
- Build after each file
- Iterate until build succeeds
- Update logs/PROGRESS_LOG.md after each task

Do NOT work on UI (1.3, 1.5) - that comes after core is stable.
"

# Terminal 2: Tester (start after AudioEngineManager exists)
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the TESTER for Voice Pipeline.

Your job:
1. Wait for Implementer to complete a component
2. Run builds: swift build
3. Run tests: swift test (when they exist)
4. Report any failures back

Do NOT write code. Only test and report.
Log test results to logs/sessions/[date]_tester.md
"
```

---

### Phase 2: Conversation Engine (Week 2-3)

**Instances Needed: 2 (IMPLEMENTER + REVIEWER)**

```bash
# Terminal 1: Implementer
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the IMPLEMENTER for Conversation Engine (Phase 2).

CRITICAL: This phase contains Human Checkpoint HC-2.

Focus on:
- TimerManager (2.1) - THE CRITICAL COMPONENT
- TurnDetector (2.2)
- InterruptionHandler (2.3)
- ConversationState (2.4)
- ConversationOrchestrator (2.5)

Ralph Wiggum loop for TimerManager:
- Timer values MUST be configurable
- Build must succeed
- Add test harness with slider controls
- Iterate until fully working

STOP at Human Checkpoint HC-2A/HC-2B.
Do not proceed to Phase 3 without human approval.
"

# Terminal 2: Reviewer
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the REVIEWER for Conversation Engine.

Review each file created by Implementer:
1. Check code follows CLAUDE.md rules
2. Check extensive comments present
3. Check timer values are configurable (not hardcoded)
4. Check error handling exists
5. Check thread safety

Report issues to Implementer via logs/sessions/[date]_review.md
Do NOT modify code yourself.
"
```

**🔴 HUMAN CHECKPOINT HC-2 occurs at end of Phase 2**

---

### Phase 3-4: LLM + TTS Integration (Week 3-5)

**Instances Needed: 2 (IMPLEMENTER + TESTER)**

```bash
# Terminal 1: Implementer
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the IMPLEMENTER for LLM + TTS (Phases 3-4).

Phase 3 Focus:
- LLMProviderProtocol (3.1)
- OpenAIProvider (3.2) - Priority, needs API key
- LLMRouter (3.5)
- Timer-LLM integration (3.6)

Phase 4 Focus:
- TTSProviderProtocol (4.1)
- MacOSTTSProvider (4.2)
- Timer-TTS-Play integration (4.5-4.6)

Ralph Wiggum loop:
- Each provider must work standalone
- Integration must connect to timer system
- Full voice loop must work by end of Phase 4

API keys go in Keychain, NEVER in code.
"

# Terminal 2: Tester
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the TESTER for LLM + TTS.

Test scenarios:
1. LLM generates response from prompt
2. TTS synthesizes response to audio
3. Full loop: speech → LLM → TTS → playback
4. Timer integration: 0.5s → LLM, 1.5s → TTS, 2.0s → play

Report latencies:
- LLM first token: target <500ms
- TTS first byte: target <300ms

Log results to logs/sessions/[date]_latency_tests.md
"
```

---

### Phase 5: RAG & Memory (Week 5-6)

**Instances Needed: 3 (IMPLEMENTER + INDEXER + TESTER)**

```bash
# Terminal 1: Implementer - Core RAG
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the IMPLEMENTER for RAG Core (Phase 5.1-5.4).

Focus on:
- EmbeddingService (5.1)
- VectorStoreService (5.2)
- ChunkingService (5.3)
- RAGRetrievalService (5.4)

Ralph Wiggum loop for VectorStore:
- Must support 100k+ vectors
- Query latency must be <30ms
- Iterate until performance targets met

Use ObjectBox for vector storage per tech spec.
"

# Terminal 2: Indexer Agent
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the INDEXER agent.

After Implementer creates RAG services:
1. Create test conversations (real content, not mock)
2. Index them using the RAG system
3. Query and verify retrieval works
4. Measure latency

Create test data in tests/fixtures/conversations/
"

# Terminal 3: Tester
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the TESTER for RAG.

Test scenarios:
1. Embed single text: <15ms
2. Index conversation: <100ms
3. Query retrieval: <30ms
4. Relevance: Top 5 results actually relevant

Log benchmark results to logs/sessions/[date]_rag_benchmarks.md
"
```

**🔴 HUMAN CHECKPOINT HC-5 occurs at end of Phase 5**

---

### Phase 6: Agent System (Week 6-7)

**Instances Needed: 2 (IMPLEMENTER + CONTENT_EVALUATOR)**

```bash
# Terminal 1: Implementer
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the IMPLEMENTER for Agent System (Phase 6).

Focus on:
- IntentClassifier (6.1)
- ConversationAgent (6.2)
- BubbleAgent (6.3) - EXPERIMENTAL, needs iteration
- ArtifactAgent (6.4)
- AgentCoordinator (6.5)

BubbleAgent Ralph Wiggum loop:
- Generate bubbles for test conversations
- Evaluate relevance (self-check)
- Tune prompts
- Iterate until bubbles seem relevant

STOP at Human Checkpoint HC-6 for bubble content evaluation.
"

# Terminal 2: Content Evaluator
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the CONTENT EVALUATOR for Bubbles.

After BubbleAgent creates bubbles:
1. Score each bubble on relevance (1-5)
2. Score on usefulness (1-5)
3. Score on tone (1-5)
4. Log scores to logs/sessions/[date]_bubble_eval.md

This is AI self-evaluation only.
Human Checkpoint HC-6 will do real evaluation.
"
```

**🔴 HUMAN CHECKPOINT HC-6 occurs at end of Phase 6**

---

### Phase 7: Artifact System (Week 7-8)

**Instances Needed: 2 (IMPLEMENTER + VALIDATOR)**

```bash
# Terminal 1: Implementer
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the IMPLEMENTER for Artifact System (Phase 7).

Focus on:
- Artifact type definitions (7.1)
- ArtifactValidator (7.2)
- ArtifactPatcher (7.3)
- ArtifactManager (7.4)
- SwiftUI renderers (7.5)

Ralph Wiggum loop for each artifact type:
- Define JSON schema
- Generate test artifact
- Validate against schema
- Render in SwiftUI
- Iterate until renders correctly
"

# Terminal 2: Validator
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the VALIDATOR for Artifacts.

For each artifact type:
1. Generate edge case JSON
2. Validate it catches errors correctly
3. Test patch operations
4. Verify versioning/revert works

Log validation results to logs/sessions/[date]_artifact_validation.md
"
```

---

### Phase 8: User Interface (Week 8-9)

**Instances Needed: 3 (PROTOTYPER + IMPLEMENTER + REVIEWER)**

```bash
# Terminal 1: Prototyper (HTML mockups FIRST)
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the UI PROTOTYPER.

Create HTML prototypes in prototypes/ folder:
1. prototypes/main-layout.html
2. prototypes/conversation-view.html
3. prototypes/bubble-designs.html (multiple options)
4. prototypes/artifact-viewer.html
5. prototypes/settings.html

Use CSS for Liquid Glass aesthetic.
Make them interactive where possible.

DO NOT write SwiftUI until human approves HTML mockups.
"

# Terminal 2: Implementer (AFTER HTML approved)
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the SwiftUI IMPLEMENTER.

PREREQUISITE: HTML prototypes must be human-approved first.
Check logs/HUMAN_FEEDBACK_LOG.md for approval.

Convert approved HTML designs to SwiftUI:
- Match colors, fonts, spacing exactly
- Implement animations per prototype
- Use proper SwiftUI patterns

Ralph Wiggum loop:
- Implement one view at a time
- Compare to approved HTML
- Iterate until matches
"

# Terminal 3: Reviewer
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
claude -p "
You are the UI REVIEWER.

Compare SwiftUI implementation to approved HTML:
1. Colors match?
2. Fonts match?
3. Spacing match?
4. Animations match?

Report discrepancies to logs/sessions/[date]_ui_review.md
"
```

**🔴 HUMAN CHECKPOINT HC-8A/HC-8B occurs during Phase 8**

---

## Instance Launch Commands Summary

### Quick Reference

```bash
# Navigate to project
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code

# Start Implementer (always needed)
claude -p "[IMPLEMENTER PROMPT]"

# Start Tester (for build/test verification)
claude -p "You are the TESTER. Run builds, run tests, report failures."

# Start Reviewer (for code quality)
claude -p "You are the REVIEWER. Check code quality, report issues."

# Start Prototyper (for UI phase)
claude -p "You are the PROTOTYPER. Create HTML mockups in prototypes/"
```

---

## Monitoring Claude Instances

### Check Active Instances

```bash
# See all claude processes
ps aux | grep claude

# Check log files for activity
ls -lt logs/sessions/

# View latest session log
cat logs/sessions/$(ls -t logs/sessions/ | head -1)
```

### Log File Convention

Each instance should log to:
```
logs/sessions/YYYY-MM-DD_role_sessionN.md

Examples:
logs/sessions/2026-01-18_implementer_session1.md
logs/sessions/2026-01-18_tester_session1.md
logs/sessions/2026-01-18_reviewer_session1.md
```

---

## Instance Coordination Rules

1. **One IMPLEMENTER per phase** - Avoid file conflicts
2. **TESTER waits for IMPLEMENTER** - Don't test nonexistent code
3. **REVIEWER reads, doesn't write** - No code modifications
4. **PROTOTYPER before SwiftUI** - HTML must be approved first
5. **All update logs** - Every instance logs to sessions/

---

## Human Checkpoint Integration

When instance reaches a human checkpoint:

```bash
# Instance announces checkpoint
timeout 30 bash -c '
say -o /tmp/soft_say.aiff "Human checkpoint reached. [Checkpoint ID]. Please review materials in [location]."
afplay -v 0.3 /tmp/soft_say.aiff
'

# Instance STOPS and waits
# Human performs review
# Human updates logs/HUMAN_FEEDBACK_LOG.md
# If approved, instance can continue
# If not approved, instance iterates
```

---

## Estimated Instance Hours

| Phase | Instances | Hours per Instance | Total Instance-Hours |
|-------|-----------|-------------------|---------------------|
| Phase 0 | 1 | 4 | 4 |
| Phase 1 | 2 | 6 | 12 |
| Phase 2 | 2 | 8 | 16 |
| Phase 3-4 | 2 | 10 | 20 |
| Phase 5 | 3 | 8 | 24 |
| Phase 6 | 2 | 8 | 16 |
| Phase 7 | 2 | 6 | 12 |
| Phase 8 | 3 | 10 | 30 |
| Phase 9-12 | 2 | 8 | 16 |
| **Total** | - | - | **~150 instance-hours** |

---

## Quick Start: First Instance

```bash
# Step 1: Navigate to project
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code

# Step 2: Read the rules
cat .claude/CLAUDE.md | head -100

# Step 3: Check current status
cat logs/PROGRESS_LOG.md

# Step 4: Start implementer
claude -p "
You are the IMPLEMENTER for BubbleVoice Mac Phase 0.

Read .claude/CLAUDE.md first.
Then read BUILD_CHECKLIST.md to find Phase 0 tasks.
Execute tasks sequentially using Ralph Wiggum loops.
Log progress to logs/PROGRESS_LOG.md.
Log session details to logs/sessions/$(date +%Y-%m-%d)_implementer_session1.md
"
```

---

**End of Ralph Wiggum Instance Plan**
