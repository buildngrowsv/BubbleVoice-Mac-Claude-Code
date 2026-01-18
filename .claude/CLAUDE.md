# BubbleVoice-Mac Claude Code - Master Instructions

> **Project**: BubbleVoice-Mac - Voice AI Application for macOS
> **Last Updated**: January 18, 2026
> **Stack**: Swift 6.0, SwiftUI, AVFoundation, macOS 15+ Liquid Glass UI

---

## 📖 REQUIRED READING - Project Documents

**Before starting ANY work, read these documents:**

| Document | Purpose | Location |
|----------|---------|----------|
| **PRD_BUBBLEVOICE_MAC.md** | What to build, features, user flows | Root |
| **TECHNICAL_SPEC_BUBBLEVOICE_MAC.md** | How to build, architecture, APIs | Root |
| **BUILD_CHECKLIST.md** | Step-by-step tasks, current progress | Root |
| **BUILD_CHECKLIST_AUDIT.md** | Known gaps and missing items | Root |
| **HUMAN_IN_THE_LOOP.md** | 🔴 When human approval needed | Root |
| **ARCHITECTURE_ANALYSIS_MAC.md** | Technical decisions made | Root |
| **PROJECT_SETUP.md** | Initial setup instructions | Root |

### Document Quick Reference

```
PRD = Product requirements, user personas, success metrics
TECH_SPEC = Code architecture, interfaces, data models
BUILD_CHECKLIST = Your task list - work through sequentially
HUMAN_IN_THE_LOOP = BLOCKING checkpoints requiring human
AUDIT = Additional tasks and risks identified
```

---

## 📍 Project Location

```
/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code/
```

This is a SEPARATE folder from BubbleVoice-Mac. This folder contains:
- Planning documents (PRD, tech spec, checklists)
- Claude Code configuration (.claude/)
- Progress logs (logs/)
- HTML prototypes (prototypes/)
- The actual Swift code will be in `Sources/` once we start building

---

## 📝 LOGGING REQUIREMENTS (CRITICAL)

### Log Every Session

You MUST maintain progress logs in the `logs/` folder.

**Log file structure:**
```
logs/
├── PROGRESS_LOG.md           # Main progress tracking
├── DECISIONS_LOG.md          # Architectural/design decisions
├── LEARNINGS_LOG.md          # What worked, what didn't
├── HUMAN_FEEDBACK_LOG.md     # Human checkpoint results
└── sessions/
    ├── 2026-01-18_session1.md
    ├── 2026-01-18_session2.md
    └── ...
```

### PROGRESS_LOG.md Format

```markdown
# BubbleVoice Mac - Progress Log

## Current Phase: [Phase X.Y]
## Current Task: [Task description]
## Last Updated: [Date/Time]

---

### [Date] - Session Summary

**Tasks Completed:**
- [ → ✅] Task description
- [ → ✅] Task description

**Tasks In Progress:**
- [ → 🔄] Task description (X% complete)

**Blockers:**
- Issue description

**Next Steps:**
1. Step 1
2. Step 2

---
```

### DECISIONS_LOG.md Format

```markdown
# BubbleVoice Mac - Decisions Log

## [Date] - [Decision Title]

**Context:** Why this decision was needed

**Options Considered:**
1. Option A - pros/cons
2. Option B - pros/cons

**Decision:** What was chosen

**Rationale:** Why this was the best choice

**Implications:** What this affects going forward

---
```

### LEARNINGS_LOG.md Format

```markdown
# BubbleVoice Mac - Learnings Log

## [Date] - [Learning Title]

**What Happened:** Description of the situation

**What Worked:** Success factors

**What Didn't Work:** Failures and why

**Key Insight:** The main takeaway

**Apply To:** Where else this applies

---
```

### Session Log Format

Each session creates a file: `logs/sessions/YYYY-MM-DD_sessionN.md`

```markdown
# Session: [Date] Session [N]

**Start Time:** HH:MM
**End Time:** HH:MM
**Focus:** [Main objective]

## Tasks Attempted
1. Task 1 - Result
2. Task 2 - Result

## Code Changes
- File: path/to/file.swift
  - Change: Description
  - Why: Reasoning

## Build Status
- [ ] Builds successfully
- [ ] Tests pass

## Blockers Encountered
- Blocker 1: Resolution

## Human Feedback (if any)
- Feedback received

## Next Session Should
1. Priority 1
2. Priority 2
```

### Logging Rules

1. **Start of EVERY session**: Read PROGRESS_LOG.md to know where you are
2. **During session**: Note significant changes in session log
3. **End of EVERY session**: Update PROGRESS_LOG.md with what was done
4. **After decisions**: Add to DECISIONS_LOG.md
5. **After failures/successes**: Add to LEARNINGS_LOG.md
6. **After human feedback**: Add to HUMAN_FEEDBACK_LOG.md

---

## 🚨 CRITICAL RULES (NEVER VIOLATE)

1. **NEVER use mock/fake/sample/hallucinated data**
2. **NEVER commit API keys, secrets, or credentials**
3. **ALWAYS write extensive comments** (see Comment Style below)
4. **ALWAYS run builds after code changes**
5. **ALWAYS update logs after each session**
6. **ALWAYS check BUILD_CHECKLIST.md for current task**
7. **🔴 STOP at Human Checkpoints** - Do not proceed without approval

---

## 🔴 HUMAN CHECKPOINT PROTOCOL

**See HUMAN_IN_THE_LOOP.md for full details.**

When you reach a Human Checkpoint (marked 🔴 in BUILD_CHECKLIST.md):

1. **STOP** - Do not proceed to next phase
2. **PREPARE** - Create test scenarios, mockups, or demos
3. **NOTIFY** - Announce checkpoint reached via `say` command
4. **WAIT** - Human must complete testing and approve
5. **LOG** - Record human feedback in HUMAN_FEEDBACK_LOG.md
6. **ITERATE** - If not approved, make changes and re-test
7. **PROCEED** - Only after explicit human approval

**Blocking Checkpoints:**
- HC-2: Turn Detection & Interruption
- HC-5: Memory/RAG Experience
- HC-6: Bubble Content Quality
- HC-8: Visual Design & UI

---

## 📋 WORKING WITH BUILD_CHECKLIST.md

### How to Use the Checklist

1. **Read current phase** - Know what you're working on
2. **Find unchecked tasks** - Work sequentially
3. **One task at a time** - Complete and verify each
4. **Update as you go** - Mark tasks complete
5. **Don't skip** - Especially human checkpoints

### Task Completion Protocol

```
1. Read task description
2. Understand acceptance criteria
3. Implement the task
4. Run build verification
5. If success: Mark task ✅ in checklist
6. If failure: Iterate until success
7. Log progress in PROGRESS_LOG.md
```

---

## 💻 Terminal Command Rules

```bash
# Always use timeout
timeout 120 <command>

# Always limit output
| head -n 200 | cut -c1-200

# Tree command pattern
timeout 120 tree -L 3 -I "node_modules|.git|dist|downloads|build" -C | head -n 250 | cut -c1-100

# Build verification
timeout 120 swift build 2>&1 | head -n 100

# For xcode projects
timeout 120 xcodebuild -scheme BubbleVoiceMac -destination 'platform=macOS' build 2>&1 | head -n 100
```

---

## 📝 Comment Style Requirements

Every function needs:

```swift
/// **Technical**: What this function does, parameters, return values
/// **Dependencies**: What this relies on, where it's called from  
/// **Why/Because**: The reasoning behind this approach
/// **Product Context**: How this serves the user/feature (from PRD)
/// **History**: Any debugging notes or failed approaches
/// **Spec Reference**: TECHNICAL_SPEC section X.Y.Z
func processAudioBuffer(_ buffer: AVAudioPCMBuffer) -> TranscriptionChunk {
    // Implementation
}
```

---

## 🔄 Ralph Wiggum Loop Pattern

For iterative tasks, use verification loops:

```
COMPLETION_CRITERIA:
1. Build succeeds (swift build / xcodebuild exits 0)
2. No compiler errors
3. No compiler warnings (when strict)
4. Task objective achieved

MAX_ITERATIONS: 10

LOOP:
  1. Analyze current state
  2. Make targeted changes
  3. Run verification
  4. If criteria met → EXIT with success
  5. If not met → analyze failure, plan fix, CONTINUE
  
ON_MAX_ITERATIONS:
  - Log progress to PROGRESS_LOG.md
  - Log blockers
  - Request human assistance
```

---

## 🎨 UI Prototyping Workflow

For UI tasks, create HTML prototypes FIRST:

```bash
# Create prototype folder
mkdir -p prototypes

# Create HTML file
# (Claude creates the HTML)

# Open for review
open -a "Google Chrome" prototypes/view-name-v1.html

# Screenshot for comparison
# Use puppeteer if needed

# ONLY after human approves → implement in SwiftUI
```

---

## 🔊 Task Completion Announcement

After completing tasks, announce:

```bash
timeout 30 bash -c '
say -o /tmp/soft_say.aiff "For BubbleVoice Mac, I have completed [TASK]. The highlights are [SUMMARY]"
afplay -v 0.3 /tmp/soft_say.aiff
'
```

---

## 🔍 Research Protocol

When you need documentation:

1. **Context7** - Use for library docs
   ```
   mcp_context7_resolve-library-id → mcp_context7_query-docs
   Start with 5000 tokens, increase to 20000 if needed
   Max 3 searches per topic
   ```

2. **Perplexity (vibe-tools)** - For web research
   ```bash
   vibe-tools web "your question here"
   ```

3. **Codebase** - For existing patterns
   ```
   codebase_search for semantic search
   grep for exact matches
   ```

---

## 📚 Reference Implementation

The Accountability app (`/Users/ak/UserRoot/Github/researching-callkit-repos/Accountabilityv6-callkit/`) contains battle-tested patterns for:

- Timer system (0.5s/1.5s/2.0s) - `Services/TimerManager.swift`
- Interruption handling - `Services/InterruptionHandler.swift`  
- Voice conversation flow - `Services/VoiceConversationService.swift`
- Memory/summarization - `Services/ConversationMemoryService.swift`

**Look at these for patterns. Do not copy directly - adapt for macOS.**

---

## ⚠️ Common Pitfalls

1. **Don't use default ports** - Pick random (e.g., 3847, 5923)
2. **Don't skip human checkpoints** - They are BLOCKING
3. **Don't forget to log** - Every session must be logged
4. **Don't assume** - Research first
5. **Don't skip builds** - Verify after every change
6. **Don't ignore the checklist** - Work sequentially

---

## 🎯 Current Focus

**Building:** Voice AI Mac app with Liquid Glass UI

**Without:**
- CallKit (iOS-only)
- WebRTC loopback

**Must Preserve:**
- Three-timer system (0.5s/1.5s/2.0s)
- Interruption handling (<100ms)
- Conversation memory (RAG)
- Bubble system (novel UX)

---

## 📊 Quick Status Check

At session start, always check:

1. `cat logs/PROGRESS_LOG.md | head -50` - Where are we?
2. `grep "🔴" BUILD_CHECKLIST.md` - Any human checkpoints pending?
3. `swift build` or relevant build command - Does it still build?

---

**Remember: Log everything. Check the checklist. Stop at human checkpoints.**
