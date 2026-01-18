# BubbleVoice Mac - Learnings Log

> **Purpose:** Capture what worked, what didn't, and key insights  
> **Format:** What Happened → What Worked → What Didn't → Key Insight → Apply To

---

## 2026-01-18 - Planning Documents Are Essential

**What Happened:**
Created comprehensive planning documents before any code was written: PRD, Tech Spec, Build Checklist, Audit, Human-in-the-Loop requirements.

**What Worked:**
- Having the PRD forces clarity on what we're building
- Tech Spec provides code-level guidance
- Build Checklist breaks work into discrete tasks
- Audit catches gaps before they become problems
- Human-in-the-Loop prevents shipping broken UX

**What Didn't Work:**
- N/A (haven't started building yet)

**Key Insight:**
Spending time on planning documents BEFORE coding saves much more time than it costs. The audit alone found 23 missing items that would have been discovered mid-implementation otherwise.

**Apply To:**
- Every new project should start with PRD + Tech Spec
- Always audit the checklist before starting
- Identify human checkpoints upfront

---

## 2026-01-18 - Novel UX Requires Human Validation

**What Happened:**
Identified that bubbles, turn detection, and memory features are novel UX patterns that AI cannot validate.

**What Worked:**
- Recognizing early that "feels natural" is human-only judgment
- Creating explicit human checkpoints in the build process
- Estimating iteration cycles (3-10 per checkpoint)

**What Didn't Work:**
- N/A (prediction, not yet validated)

**Key Insight:**
AI can build features but cannot judge subjective experience. For novel UX, human testing isn't optional - it's the only way to know if it works.

**Apply To:**
- Any feature where success criteria is subjective
- Any feature that involves timing/feel
- Any feature that could be "creepy" (memory, proactive suggestions)

---

## Template for Future Learnings

```markdown
## [Date] - [Title]

**What Happened:**
Description of the situation

**What Worked:**
- Success factor 1
- Success factor 2

**What Didn't Work:**
- Failure 1 and why
- Failure 2 and why

**Key Insight:**
The main takeaway

**Apply To:**
Where else this applies
```

---

*Add new learnings above this line*
