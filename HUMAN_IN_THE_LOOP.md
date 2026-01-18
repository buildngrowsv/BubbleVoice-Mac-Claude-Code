# BubbleVoice Mac - Human-in-the-Loop Requirements

> **Generated:** January 18, 2026  
> **Purpose:** Define where human feedback is essential, iteration cycles required, and novel UX refinement processes

---

## Why This Document Exists

BubbleVoice Mac contains **several novel UX patterns** that cannot be validated by AI alone:

1. **Turn Detection Timing** - Feels natural vs awkward
2. **Bubble System** - Helpful vs gimmicky vs overwhelming
3. **Voice Interruption** - Satisfying vs jarring
4. **Conversation Memory** - Helpful vs creepy
5. **Artifact Generation** - Useful vs confusing
6. **Liquid Glass UI** - Beautiful vs cheap-looking

These require **human judgment, iteration, and refinement** that must be built into the development process, not added as an afterthought.

---

## 🔬 Human Checkpoints vs. Sweet Spot Experiments

**IMPORTANT DISTINCTION:**

### Human Checkpoints (This Document)
**Subjective UX decisions requiring human aesthetic/feel judgment:**
- Does the turn detection FEEL natural?
- Are bubbles HELPFUL or annoying?
- Does the UI look BEAUTIFUL or cheap?
- Is the interruption SATISFYING or jarring?

**These cannot be automated. Humans must test, iterate, and approve.**

### Sweet Spot Experiments (Phase 10.5 in BUILD_CHECKLIST.md)
**Objective optimization experiments with measurable outcomes:**
- What timer values minimize false positives/negatives? (quantifiable metrics)
- What RAG retrieval count maximizes quality while staying under 20ms? (benchmark)
- What context length causes LLM degradation? (measured quality drop)
- What temperature/top_p produces best coherence scores? (rated by multiple humans, statistical analysis)
- What buffer size optimizes latency vs. accuracy tradeoff? (measured)

**These ARE partially automatable. AI can run experiments, collect data, and recommend settings.**

**When Both Overlap:**
Some decisions need BOTH:
- Sweet Spot Experiment: "Timer values X minimize false positives" (objective)
- Human Checkpoint: "Timer values X FEEL natural" (subjective)

The experiment finds candidates; the human picks the winner based on feel.

---

## 🔴 Critical Human Decision Points

### Decision Point Matrix

| Feature | Why Human Needed | When in Build | Iteration Estimate | Blocking? |
|---------|------------------|---------------|-------------------|-----------|
| Turn detection timings | Feel/flow judgment | Phase 2 | 3-5 cycles | YES |
| Bubble content quality | Relevance judgment | Phase 6 | 5-10 cycles | YES |
| Bubble UI presentation | Aesthetic/UX judgment | Phase 8 | 3-5 cycles | YES |
| Interruption responsiveness | Feel judgment | Phase 2 | 2-3 cycles | YES |
| Wake word sensitivity | False positive tolerance | Phase 1 | 3-5 cycles | NO |
| Memory recall phrasing | Creepy vs helpful | Phase 5 | 5-10 cycles | YES |
| Artifact type selection | Usefulness judgment | Phase 7 | 3-5 cycles | NO |
| UI aesthetic | Visual judgment | Phase 8 | 5-10 cycles | YES |
| First run experience | Clarity/delight | Phase 0 | 3-5 cycles | YES |

---

## 📍 Human Checkpoint 1: Turn Detection & Flow (Phase 2)

### What's Novel

The three-timer system (0.5s/1.5s/2.0s) is the core of natural conversation. These numbers came from the Accountability app but may need adjustment for:
- Different user speaking patterns
- Different conversation contexts (brainstorming vs quick questions)
- User expectation from other voice assistants

### Human Testing Required

```
ITERATION CYCLE: Turn Detection Tuning

1. Build basic timer system with CONFIGURABLE values
2. Create test harness with slider controls for:
   - LLM timer (current: 0.5s, range: 0.3s-1.0s)
   - TTS timer (current: 1.5s, range: 1.0s-2.5s)
   - Play timer (current: 2.0s, range: 1.5s-3.0s)
3. Human test session (30 min minimum):
   - Natural conversation
   - Quick Q&A
   - Rambling/thinking out loud
   - Interrupting mid-thought
4. Record feedback:
   - "Cut me off" moments (timer too short)
   - "Awkward pause" moments (timer too long)
   - "Just right" moments
5. Adjust values based on feedback
6. REPEAT until human declares "feels natural"
```

### Human-Provided Acceptance Criteria

The human must answer YES to all:

- [ ] "I never feel cut off when I'm just pausing to think"
- [ ] "I never feel like I'm waiting awkwardly for the AI"
- [ ] "The conversation flows like talking to a thoughtful person"
- [ ] "I can naturally interrupt without it feeling broken"
- [ ] "The timing feels consistent, not random"

### Estimated Iterations: 3-5 full testing sessions

---

## 📍 Human Checkpoint 2: Interruption Experience (Phase 2)

### What's Novel

Interrupting an AI mid-response is unusual. Users need to feel:
- Immediate response (AI stops)
- Not rude (it's expected/natural)
- Clean reset (no stale content plays later)

### Human Testing Required

```
ITERATION CYCLE: Interruption Polish

1. Build basic interruption handler
2. Human test scenarios:
   a. Interrupt in first 2 words of AI response
   b. Interrupt mid-sentence
   c. Interrupt near end of response
   d. Interrupt, then stay silent (should reset)
   e. Interrupt with question (should respond to new question)
   f. Interrupt with "wait" or "stop" command
3. Record feelings:
   - "That felt satisfying" vs "That felt jarring"
   - "I wasn't sure if it heard me"
   - "It kept talking for a moment after I spoke"
4. Tune:
   - Audio fade-out duration (instant? 50ms fade?)
   - Visual feedback when interrupted
   - State reset completeness
5. REPEAT until human declares "interruption feels natural"
```

### Human-Provided Acceptance Criteria

- [ ] "Interrupting feels as natural as interrupting a human"
- [ ] "I'm confident the AI heard my interruption immediately"
- [ ] "The AI never plays stale content after I interrupted"
- [ ] "I never have to repeat myself after interrupting"
- [ ] "The visual feedback confirms my interruption registered"

### Estimated Iterations: 2-3 sessions

---

## 📍 Human Checkpoint 3: Bubble System (Phase 6 & 8)

### What's Novel

Bubbles are the most experimental feature. They could be:
- 🎯 **Brilliant** - Surfaces perfect follow-up questions
- 🤷 **Meh** - Generic and ignorable
- 😤 **Annoying** - Distracting, overwhelming, gimmicky

### Phase 6: Bubble Content Quality

```
ITERATION CYCLE: Bubble Content Tuning

1. Build bubble agent with configurable:
   - Number of bubbles (1-7)
   - Types enabled (question/probe/memory/suggestion/action)
   - Relevance threshold
   - Memory context amount

2. Human testing (requires REAL conversations, not contrived):
   a. 10 conversations about work projects
   b. 10 conversations about personal decisions
   c. 10 conversations about creative brainstorming
   d. 10 conversations about learning/questions

3. For EACH bubble shown, human rates:
   - Relevance (1-5): Does this relate to what I said?
   - Usefulness (1-5): Would I want to explore this?
   - Timing (1-5): Did this appear at the right moment?
   - Tone (1-5): Does this feel helpful vs nosy?

4. Analyze patterns:
   - Which bubble types score highest?
   - When are bubbles most useful?
   - What makes bubbles feel intrusive?

5. Tune prompt engineering for bubble agent
6. REPEAT until average scores >4.0

SUCCESS CRITERIA: Human says "These bubbles actually help me think"
```

### Phase 8: Bubble UI Presentation

```
ITERATION CYCLE: Bubble Visual Design

1. Create HTML prototypes of bubble designs:
   a. Floating pills near transcript
   b. Side panel list
   c. Subtle inline suggestions
   d. Overlay cards
   e. Minimalist dots that expand

2. Human A/B comparison:
   - "Which feels more natural?"
   - "Which is less distracting?"
   - "Which would you actually click?"

3. For chosen design, iterate on:
   - Animation (fade in, slide, pop)
   - Duration visible before fade
   - Positioning (where on screen)
   - Interaction (tap, hover, swipe)
   - Dismiss behavior

4. Human live testing with real conversations
5. REPEAT until human loves the bubble UX

SUCCESS CRITERIA: Human says "I look forward to seeing what bubbles appear"
```

### Human-Provided Acceptance Criteria

- [ ] "Bubbles feel like helpful suggestions, not spam"
- [ ] "I've actually clicked bubbles that led somewhere useful"
- [ ] "Bubbles don't distract me from the main conversation"
- [ ] "The number of bubbles feels right (not too few, not overwhelming)"
- [ ] "Memory-based bubbles feel insightful, not creepy"

### Estimated Iterations: 5-10 cycles (most iteration here)

---

## 📍 Human Checkpoint 4: Memory/RAG Experience (Phase 5)

### What's Novel

Conversational memory can feel:
- 🎯 **Magical** - "Wow, it remembered that!"
- 😬 **Creepy** - "Why does it know so much?"
- 🤔 **Confusing** - "Where did that come from?"

### Human Testing Required

```
ITERATION CYCLE: Memory UX Tuning

1. Have human use app for 5+ conversations over 3+ days
2. Let RAG accumulate real context

3. Test memory recall:
   a. Explicit: "What did we discuss about X?"
   b. Implicit: AI naturally references past conversation
   c. Bubble-based: Memory bubbles surface past context

4. For EACH memory reference, human rates:
   - Accuracy (1-5): Is this what we actually discussed?
   - Relevance (1-5): Is this the RIGHT thing to remember?
   - Presentation (1-5): How was it phrased?
   - Comfort (1-5): Did this feel helpful or invasive?

5. Identify patterns:
   - When does memory feel magical?
   - When does memory feel creepy?
   - What phrasing makes memory comfortable?

6. Tune:
   - How AI phrases memory ("You mentioned..." vs "Last week you said...")
   - What gets remembered vs forgotten
   - How prominently memory is surfaced

7. REPEAT until human consistently comfortable

SUCCESS CRITERIA: Human says "It remembers exactly what I'd want it to remember"
```

### Human-Provided Acceptance Criteria

- [ ] "Memory recall feels helpful, not surveillance-like"
- [ ] "The AI references past conversations naturally, not robotically"
- [ ] "I trust that private things stay private"
- [ ] "Memory makes the AI feel like it knows me"
- [ ] "I can easily see/delete what the AI remembers"

### Estimated Iterations: 5-10 cycles over extended use

---

## 📍 Human Checkpoint 5: Artifact Experience (Phase 7)

### What's Novel

AI-generated visual artifacts must be:
- Actually useful (not just flashy)
- Correctly formatted (no hallucinated layouts)
- Editable/updatable
- Worth keeping

### Human Testing Required

```
ITERATION CYCLE: Artifact Usefulness

1. Human requests various artifacts naturally:
   - "Show me a comparison of X vs Y"
   - "Track my progress on Z"
   - "List the pros and cons of..."
   - "Create a timeline for..."
   - "Give me a checklist for..."

2. For EACH artifact, human rates:
   - Intent Match (1-5): Is this what I wanted?
   - Completeness (1-5): Does it have everything I need?
   - Visual Quality (1-5): Does it look good?
   - Usability (1-5): Can I actually use this?
   - Updates (1-5): Can I easily modify it?

3. Identify patterns:
   - Which artifact types are most useful?
   - What's missing from each type?
   - When does the AI pick the wrong artifact type?

4. Tune:
   - Intent classification for artifact type
   - JSON schema completeness
   - Visual rendering quality

5. REPEAT until artifacts consistently useful

SUCCESS CRITERIA: Human says "I'd actually use these artifacts in real life"
```

### Human-Provided Acceptance Criteria

- [ ] "Artifacts save me time vs creating manually"
- [ ] "The AI picks the right artifact type for my request"
- [ ] "Artifacts look professional enough to share"
- [ ] "I can easily update artifacts through conversation"
- [ ] "Old artifacts are easy to find and revisit"

### Estimated Iterations: 3-5 cycles

---

## 📍 Human Checkpoint 6: Visual Design/UI (Phase 8)

### What's Novel

"Liquid Glass" aesthetic must feel:
- Premium and modern
- Native to macOS
- Not cheap or generic
- Distinctive (not "AI slop")

### Human Testing Required

```
ITERATION CYCLE: Visual Design Polish

1. Create HTML mockups FIRST (before SwiftUI):
   - Main conversation view
   - Artifact viewer
   - History panel
   - Settings
   - First run experience

2. Open in browser, take screenshot, show to human:
   - "Does this feel premium?"
   - "Does this feel native to Mac?"
   - "Would you be proud to show this to others?"
   - "What feels cheap or generic?"

3. Iterate on HTML mockups:
   - Color palette refinement
   - Typography choices
   - Spacing and layout
   - Animation timing
   - Glass/translucency levels

4. Only AFTER human approves mockups, implement in SwiftUI

5. Final human review of live app:
   - Compare to approved mockups
   - Check real-world lighting/contexts
   - Test with different wallpapers

6. REPEAT until human declares "this looks beautiful"

SUCCESS CRITERIA: Human says "I'm proud to have this on my Mac"
```

### Human-Provided Acceptance Criteria

- [ ] "The app looks and feels premium"
- [ ] "It fits naturally with macOS aesthetic"
- [ ] "Nothing looks cheap, generic, or 'AI-generated'"
- [ ] "The animations feel smooth and intentional"
- [ ] "I'd show this app to friends"

### Estimated Iterations: 5-10 cycles on mockups, 2-3 on implementation

---

## 📍 Human Checkpoint 7: First Run Experience (Phase 0.6)

### What's Novel

First impression determines retention. Must:
- Explain the novel features (bubbles, memory)
- Get permissions without friction
- Delight immediately

### Human Testing Required

```
ITERATION CYCLE: First Run Polish

1. Create first run flow mockups:
   - Welcome screen
   - Permission requests (mic, speech)
   - API key entry (or local model choice)
   - Tutorial/demo
   - First conversation

2. Test with FRESH perspective:
   - Someone who's never seen the app
   - Record their face/reactions
   - Note confusion points
   - Note delight points

3. For each screen, evaluate:
   - Clarity (1-5): Is it obvious what to do?
   - Speed (1-5): Can I get through quickly?
   - Trust (1-5): Do I feel safe giving permissions?
   - Excitement (1-5): Am I eager to use the app?

4. Iterate on:
   - Copy/wording
   - Visual design
   - Flow order
   - Demo content

5. Test again with DIFFERENT fresh user

6. REPEAT until first-time users complete setup with delight

SUCCESS CRITERIA: New user says "That was easy and I'm excited to use this"
```

### Human-Provided Acceptance Criteria

- [ ] "I understood what this app does immediately"
- [ ] "Permission requests made sense and felt trustworthy"
- [ ] "I was able to start using it within 2 minutes"
- [ ] "The first conversation was surprisingly good"
- [ ] "I want to use this again"

### Estimated Iterations: 3-5 cycles with different fresh users

---

## 🔄 Iteration Process Framework

### For Each Human Checkpoint

```
┌─────────────────────────────────────────────────────────────────┐
│                    HUMAN ITERATION CYCLE                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   1. BUILD minimum viable feature                               │
│      └─ Just enough to test, not production quality             │
│                                                                  │
│   2. CREATE test scenarios                                       │
│      └─ Natural usage, not contrived demos                      │
│                                                                  │
│   3. HUMAN TESTS (minimum 30 min session)                       │
│      └─ Real tasks, not "click here then here"                  │
│      └─ Record reactions, frustrations, delights                │
│                                                                  │
│   4. CAPTURE FEEDBACK                                           │
│      └─ Structured: ratings 1-5 on dimensions                   │
│      └─ Unstructured: "what would make this better?"            │
│      └─ Behavioral: what did they actually do?                  │
│                                                                  │
│   5. ANALYZE patterns                                           │
│      └─ What consistently works?                                │
│      └─ What consistently fails?                                │
│      └─ What's the root cause?                                  │
│                                                                  │
│   6. ADJUST implementation                                       │
│      └─ Make targeted changes                                   │
│      └─ Don't change too many things at once                    │
│                                                                  │
│   7. REPEAT until human acceptance criteria met                 │
│      └─ Usually 3-10 cycles depending on feature                │
│                                                                  │
│   8. DOCUMENT final decisions                                   │
│      └─ WHY these values/designs                                │
│      └─ What didn't work (prevent regression)                   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### HTML Prototype Workflow

For UI iterations, use rapid HTML prototyping:

```bash
# Create prototype
/Users/ak/.../BubbleVoice-Mac-Claude-Code/prototypes/bubble-design-v1.html

# Open in Chrome for review
open -a "Google Chrome" prototypes/bubble-design-v1.html

# Take screenshot for comparison
# Use puppeteer to capture

# Human reviews and provides feedback
# Iterate on HTML (fast!)
# Only implement in SwiftUI after HTML approved
```

---

## 📊 Human Review Schedule

### Weekly Human Review Sessions

| Week | Focus | Duration | Deliverable |
|------|-------|----------|-------------|
| Week 1 | Project setup review | 30 min | Architecture approval |
| Week 2 | Voice pipeline demo | 1 hour | Turn detection tuning |
| Week 3 | Timer system testing | 2 hours | Timing values locked |
| Week 4 | LLM integration review | 1 hour | Response quality check |
| Week 5 | TTS voice selection | 1 hour | Voice choice locked |
| Week 6 | RAG/memory testing | 2 hours | Memory UX tuning |
| Week 7 | Bubble system testing | 3 hours | Bubble content+UI tuning |
| Week 8 | Artifact testing | 2 hours | Artifact types refined |
| Week 9 | UI mockup review | 3 hours | Visual design approved |
| Week 10 | Full app testing | 4 hours | Polish priorities |
| Week 11 | First run testing | 2 hours | Onboarding approved |
| Week 12 | Final review | 2 hours | Launch decision |

**Total Human Time: ~24 hours over 12 weeks**

---

## 🚫 Things AI Cannot Judge

These absolutely require human decision:

| Aspect | Why AI Can't Judge |
|--------|-------------------|
| "Feels natural" | Subjective human perception |
| "Looks beautiful" | Aesthetic judgment |
| "Feels creepy vs helpful" | Emotional response |
| "Would I use this?" | Personal utility judgment |
| "Is this delightful?" | Emotional response |
| "Does this flow well?" | Gestalt perception |
| "Trust this with my data" | Personal risk assessment |
| "Worth the price" | Value judgment |

---

## 📝 Human Feedback Templates

### Quick Feedback Form

```markdown
## Feature: [Name]
## Date: [Date]
## Session Duration: [Time]

### Overall Rating: [1-5] ⭐

### What Worked Well:
-
-
-

### What Needs Improvement:
-
-
-

### Specific Issues:
| Issue | Severity (1-5) | Suggested Fix |
|-------|----------------|---------------|
| | | |

### Would You Use This? [Yes/No/Maybe]

### One Thing to Change:
[Most important single improvement]

### Ready to Ship? [Yes/No]
If No, what's blocking:
```

### Detailed UX Feedback Form

```markdown
## Feature: [Name]
## Iteration: [#]

### Task Completion
- Could you complete the intended task? [Yes/No]
- How long did it take? [Time]
- Did you need help? [Yes/No]

### Experience Quality
Rate 1-5:
- Clarity: [ ] (Did you know what to do?)
- Speed: [ ] (Was it fast enough?)
- Delight: [ ] (Did it make you smile?)
- Trust: [ ] (Did you feel in control?)
- Polish: [ ] (Did it feel finished?)

### Emotional Response
- How did this make you feel?
- Any frustration moments?
- Any delight moments?

### Comparison
- Better or worse than [competitor]?
- Better or worse than last iteration?

### Verbatim Quotes
(Things you said out loud while using)
-
-
```

---

## ✅ Definition of "Done" for Each Checkpoint

A feature is NOT done until:

1. ✅ Human has tested with real scenarios (not demos)
2. ✅ Human acceptance criteria all marked YES
3. ✅ No blocking issues remain
4. ✅ "Would you use this?" answer is YES
5. ✅ Human explicitly says "Ready to move on"
6. ✅ Decisions documented (WHY not just WHAT)

---

## 🔗 Integration with Build Checklist

Each Human Checkpoint maps to specific phases:

| Checkpoint | Integrates With |
|------------|-----------------|
| HC1: Turn Detection | Phase 2.1-2.2 |
| HC2: Interruption | Phase 2.3 |
| HC3: Bubbles | Phase 6.3, 8.5 |
| HC4: Memory | Phase 5.4-5.6 |
| HC5: Artifacts | Phase 7.5-7.6 |
| HC6: Visual Design | Phase 8.8 |
| HC7: First Run | Phase 0.6 |

**Rule:** Cannot mark phase complete until associated Human Checkpoint is approved.

---

## Summary: Human Time Investment

| Phase | Human Hours | Human Checkpoint |
|-------|-------------|------------------|
| Phase 0 | 1.5 | First run concept |
| Phase 1 | 1 | Voice basics |
| Phase 2 | 4 | Turn detection + interruption |
| Phase 3 | 1 | LLM quality |
| Phase 4 | 1 | TTS quality |
| Phase 5 | 3 | Memory experience |
| Phase 6 | 4 | Bubble content |
| Phase 7 | 2 | Artifact usefulness |
| Phase 8 | 5 | UI polish + bubbles UI |
| Phase 9 | 0.5 | Data handling |
| Phase 10 | 1 | Final polish |
| Phase 11 | 1 | Testing review |
| Phase 12 | 1 | Launch approval |
| **Total** | **~26 hours** | |

This is the **minimum** human involvement. Novel features may require more.

---

**End of Human-in-the-Loop Requirements**
