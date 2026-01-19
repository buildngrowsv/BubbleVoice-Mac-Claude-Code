# BubbleVoice Mac - User Stories & Test Scenarios

> **Purpose**: Comprehensive user stories, flows, and test scenarios to validate functionality, UX, and visual quality.
> 
> **Date**: 2026-01-18
> 
> **Status**: Ready for testing and iteration

---

## Table of Contents

1. [User Personas](#user-personas)
2. [Core User Stories](#core-user-stories)
3. [Detailed User Flows](#detailed-user-flows)
4. [Test Scenarios](#test-scenarios)
5. [Visual Quality Checks](#visual-quality-checks)
6. [Edge Cases & Error Scenarios](#edge-cases--error-scenarios)

---

## User Personas

### 1. Sarah - The Busy Professional
- **Role**: Product Manager at tech startup
- **Goals**: Quick task management, meeting prep, decision support
- **Tech Savvy**: High
- **Usage Pattern**: Multiple short conversations throughout the day
- **Pain Points**: Context switching, forgetting action items

### 2. Marcus - The Creative Writer
- **Role**: Freelance content creator
- **Goals**: Brainstorming, research, content planning
- **Tech Savvy**: Medium
- **Usage Pattern**: Long, exploratory conversations
- **Pain Points**: Organizing ideas, tracking research

### 3. Elena - The Student
- **Role**: Graduate student in data science
- **Goals**: Study help, concept explanation, problem solving
- **Tech Savvy**: High
- **Usage Pattern**: Study sessions with complex queries
- **Pain Points**: Understanding complex topics, note organization

### 4. David - The Executive
- **Role**: CEO of mid-size company
- **Goals**: Quick insights, data analysis, strategic thinking
- **Tech Savvy**: Medium
- **Usage Pattern**: Short, focused queries for decision-making
- **Pain Points**: Information overload, time constraints

---

## Core User Stories

### Story 1: First-Time Setup
**As a** new user  
**I want to** set up BubbleVoice quickly with my API keys  
**So that** I can start having conversations immediately

**Acceptance Criteria:**
- ✅ App launches with clear onboarding
- ✅ Settings are easy to find (Cmd+, or menu)
- ✅ API key input is secure (password field)
- ✅ Validation provides immediate feedback
- ✅ Clear instructions for getting API keys
- ✅ Default to Gemini 2.5 Flash-Lite (fastest, cheapest)

**Test Flow:**
1. Launch app for first time
2. See welcome message or settings prompt
3. Open Settings (Cmd+,)
4. Navigate to API Keys tab
5. Enter Gemini key: `AIzaSy...`
6. Click "Validate" - see green checkmark
7. Click "Save" - see success message
8. Close settings
9. Ready to start conversation

**Visual Quality Checks:**
- [ ] Settings window is properly sized (550x450)
- [ ] Tab bar is clear and accessible
- [ ] Input fields are properly aligned
- [ ] Success/error states are visually distinct
- [ ] Liquid glass background is subtle
- [ ] Text is readable in both light/dark mode

---

### Story 2: Quick Task Conversation
**As a** busy professional (Sarah)  
**I want to** quickly capture tasks from a voice conversation  
**So that** I don't forget action items

**Acceptance Criteria:**
- ✅ Can activate with Cmd+Shift+Space from any app
- ✅ Voice input starts immediately
- ✅ Real-time transcription visible
- ✅ AI generates checklist artifact
- ✅ Can check off items
- ✅ Conversation saved to history

**Test Flow:**
1. Working in Slack
2. Press Cmd+Shift+Space
3. BubbleVoice window appears
4. Say: "I need to prepare for tomorrow's product review"
5. See transcription appear in real-time
6. Stop speaking (2 second pause)
7. AI responds: "I'll help you prepare. What aspects should we cover?"
8. Say: "Create a checklist for the review"
9. AI generates checklist artifact:
   - [ ] Review product metrics
   - [ ] Prepare demo
   - [ ] Update roadmap slides
   - [ ] Gather customer feedback
   - [ ] Practice presentation
10. Check off first item
11. See progress bar update (20% → 40%)
12. Close window
13. Later: reopen and see conversation in history

**Visual Quality Checks:**
- [ ] Window appears smoothly (spring animation)
- [ ] Waveform animates during speech
- [ ] Transcription is clearly visible
- [ ] AI response streams smoothly
- [ ] Checklist artifact has liquid glass background
- [ ] Checkboxes are large enough to click
- [ ] Progress bar updates smoothly
- [ ] Completed items show strikethrough

---

### Story 3: Research & Comparison
**As a** content creator (Marcus)  
**I want to** compare different approaches for my article  
**So that** I can make an informed decision

**Acceptance Criteria:**
- ✅ Can have exploratory conversation
- ✅ AI generates comparison card artifact
- ✅ Pros/cons are clearly organized
- ✅ Can reference artifact while continuing conversation
- ✅ Bubbles provide additional context

**Test Flow:**
1. Open BubbleVoice
2. Say: "I'm writing about remote work vs office work. Help me compare them."
3. AI responds with analysis
4. AI generates comparison card artifact:
   - **Title**: Remote Work vs Office Work
   - **Pros**: Flexibility, No commute, Work-life balance, Cost savings
   - **Cons**: Isolation, Communication challenges, Home distractions
5. Bubble appears: "💡 Consider hybrid model"
6. Continue: "What about hybrid?"
7. AI discusses hybrid approach
8. New comparison card generated
9. Can see both artifacts in artifact viewer
10. Switch between them using tabs

**Visual Quality Checks:**
- [ ] Comparison card has clear two-column layout
- [ ] Pros are green, cons are red
- [ ] Icons are appropriate (checkmark, x-mark)
- [ ] Card is properly sized (not too wide)
- [ ] Bubble appears with smooth animation
- [ ] Bubble icon matches type (lightbulb)
- [ ] Artifact tabs are easy to navigate
- [ ] Tab switching is smooth

---

### Story 4: Data Analysis with Table
**As an** executive (David)  
**I want to** quickly analyze quarterly data  
**So that** I can make strategic decisions

**Acceptance Criteria:**
- ✅ Can request data in table format
- ✅ Table is clearly formatted
- ✅ Can scroll if data is large
- ✅ Data is easy to compare

**Test Flow:**
1. Say: "Show me Q4 revenue by region in a table"
2. AI generates data table artifact:
   - **Headers**: Region, Q4 Revenue, Growth, Target
   - **Rows**:
     - North America, $2.5M, +15%, $2.3M
     - Europe, $1.8M, +22%, $1.5M
     - Asia, $1.2M, +35%, $1.0M
     - South America, $0.8M, +8%, $0.9M
3. Say: "Which regions exceeded target?"
4. AI highlights: "North America, Europe, and Asia all exceeded their targets"
5. Progress chart artifact generated showing performance

**Visual Quality Checks:**
- [ ] Table headers are bold and clear
- [ ] Rows are properly aligned
- [ ] Dividers between rows are subtle
- [ ] Numbers are right-aligned
- [ ] Table scrolls smoothly if needed
- [ ] Background is consistent with theme
- [ ] Text is readable at default size

---

### Story 5: Project Planning with Timeline
**As a** product manager (Sarah)  
**I want to** plan a product launch timeline  
**So that** my team knows key milestones

**Acceptance Criteria:**
- ✅ Can discuss project dates
- ✅ AI generates timeline artifact
- ✅ Milestones are chronological
- ✅ Completion status is clear
- ✅ Can reference timeline in follow-up questions

**Test Flow:**
1. Say: "Help me plan our Q1 product launch"
2. AI asks about key dates
3. Discuss: beta date, testing period, launch date
4. AI generates timeline artifact:
   - **Jan 15**: Alpha Release (✅ Completed)
   - **Feb 1**: Beta Launch (✅ Completed)
   - **Feb 15**: User Testing (⏳ In Progress)
   - **Mar 1**: Final QA (⏳ Pending)
   - **Mar 15**: Public Launch (⏳ Pending)
5. Say: "What should we focus on this week?"
6. AI references timeline: "Based on your timeline, you're in user testing phase..."

**Visual Quality Checks:**
- [ ] Timeline is vertically aligned
- [ ] Connecting lines between milestones
- [ ] Dates are formatted consistently (MMM DD)
- [ ] Completion circles are color-coded (green/orange/blue)
- [ ] Descriptions are readable
- [ ] Spacing between milestones is consistent
- [ ] Past/present/future are visually distinct

---

### Story 6: Progress Tracking
**As a** student (Elena)  
**I want to** track my study goals  
**So that** I stay motivated

**Acceptance Criteria:**
- ✅ Can discuss goals
- ✅ AI generates progress chart
- ✅ Progress bars show current vs target
- ✅ Color coding indicates status
- ✅ Percentages are clear

**Test Flow:**
1. Say: "I want to track my study goals for this week"
2. Discuss goals: 20 hours study, 5 chapters, 3 problem sets
3. Say: "I've done 15 hours, 4 chapters, and 2 problem sets"
4. AI generates progress chart:
   - Study Hours: 15/20 (75%) - Blue bar
   - Chapters: 4/5 (80%) - Blue bar
   - Problem Sets: 2/3 (67%) - Orange bar
5. Say: "Am I on track?"
6. AI: "You're doing great! You're 75% through the week..."

**Visual Quality Checks:**
- [ ] Progress bars are smooth and animated
- [ ] Colors change at thresholds (red < 50%, orange < 80%, blue < 100%, green >= 100%)
- [ ] Percentages are clearly visible
- [ ] Labels are aligned
- [ ] Bars fill from left to right
- [ ] Animation is smooth (spring physics)
- [ ] Card background is subtle

---

### Story 7: Conversation History & Resume
**As a** user  
**I want to** find and resume previous conversations  
**So that** I can continue where I left off

**Acceptance Criteria:**
- ✅ All conversations are saved automatically
- ✅ History panel shows recent conversations
- ✅ Can search by title/content
- ✅ Can click to load conversation
- ✅ Can delete old conversations

**Test Flow:**
1. Have 3 conversations over 2 days
2. Open history panel (sidebar or menu)
3. See list of conversations:
   - "Product launch planning" - 2 hours ago - 15 messages
   - "Remote work comparison" - Yesterday - 8 messages
   - "Q4 revenue analysis" - Yesterday - 12 messages
4. Type in search: "launch"
5. See filtered: "Product launch planning"
6. Click on it
7. Conversation loads in main view
8. See all messages and artifacts
9. Continue conversation: "What's next?"
10. AI references previous context

**Visual Quality Checks:**
- [ ] History panel is properly sized (300px wide)
- [ ] Search bar is prominent
- [ ] Conversation rows are scannable
- [ ] Timestamps use relative format ("2 hours ago")
- [ ] Selected conversation is highlighted
- [ ] Empty state is friendly
- [ ] Delete action is clear but not too prominent
- [ ] Loading state is smooth

---

### Story 8: Multi-Artifact Workflow
**As a** power user  
**I want to** work with multiple artifacts simultaneously  
**So that** I can reference different views

**Acceptance Criteria:**
- ✅ Can generate multiple artifacts in one conversation
- ✅ Artifact viewer shows tabs
- ✅ Can switch between artifacts easily
- ✅ Each artifact maintains its state

**Test Flow:**
1. Say: "Help me plan a product launch"
2. AI generates timeline artifact
3. Say: "What are the pros and cons of launching in Q1?"
4. AI generates comparison card
5. Say: "Create a checklist for pre-launch tasks"
6. AI generates checklist
7. Artifact viewer shows 3 tabs:
   - 📊 Launch Timeline
   - 📋 Q1 Launch Analysis
   - ✅ Pre-Launch Checklist
8. Click between tabs
9. Each artifact displays correctly
10. Check off checklist item
11. Switch to timeline
12. Switch back to checklist
13. Checked item is still checked

**Visual Quality Checks:**
- [ ] Tab bar is horizontally scrollable
- [ ] Active tab is clearly highlighted
- [ ] Tab labels are readable
- [ ] Icons match artifact types
- [ ] Switching is smooth (no flicker)
- [ ] State is preserved per artifact
- [ ] Empty state when no artifacts

---

### Story 9: Interruption & Correction
**As a** user  
**I want to** interrupt AI when it misunderstands  
**So that** I can correct course quickly

**Acceptance Criteria:**
- ✅ Can interrupt AI while speaking
- ✅ AI stops immediately
- ✅ Can provide correction
- ✅ Conversation continues naturally

**Test Flow:**
1. Say: "Tell me about machine learning"
2. AI starts responding (TTS playing)
3. Start speaking: "Wait, I meant deep learning specifically"
4. AI stops immediately
5. Waveform shows user is speaking
6. User transcript appears
7. AI: "Got it, let me focus on deep learning..."
8. Conversation continues with correct topic

**Visual Quality Checks:**
- [ ] Audio stops immediately when user speaks
- [ ] Waveform switches to user input
- [ ] No audio overlap
- [ ] Transcription is immediate
- [ ] State transition is smooth
- [ ] No visual glitches

---

### Story 10: Error Recovery
**As a** user  
**I want** clear feedback when something goes wrong  
**So that** I know how to fix it

**Acceptance Criteria:**
- ✅ API errors show friendly messages
- ✅ Network issues are detected
- ✅ Invalid API keys are caught early
- ✅ Can retry failed operations
- ✅ App doesn't crash

**Test Flow:**
1. **Invalid API Key**:
   - Enter wrong key
   - Click validate
   - See: "❌ API key is invalid. Check the key and try again."
   - Can fix and retry

2. **Network Error**:
   - Disconnect internet
   - Try to send message
   - See: "⚠️ Network connection lost. Check your connection."
   - Reconnect
   - Retry automatically

3. **Rate Limit**:
   - Hit API rate limit
   - See: "⏳ Rate limit reached. Please wait a moment."
   - Auto-retry after delay

4. **TTS Failure**:
   - TTS command fails
   - See text response instead
   - Notification: "Audio playback unavailable, showing text"

**Visual Quality Checks:**
- [ ] Error messages are clear and actionable
- [ ] Error icons are appropriate
- [ ] Colors indicate severity (red = error, orange = warning)
- [ ] Retry buttons are prominent
- [ ] Loading states during retry
- [ ] Success feedback after recovery

---

## Detailed User Flows

### Flow 1: Complete First Conversation

```
1. Launch App
   ├─ App opens to main window
   ├─ See: "Press Space or click mic to start"
   └─ Status: Ready

2. Activate Voice Input
   ├─ Press Space bar
   ├─ Microphone button turns red
   ├─ Waveform starts animating
   └─ Status: "Listening..."

3. Speak
   ├─ Say: "Help me plan my day"
   ├─ See transcription appear: "Help me plan my day"
   ├─ Waveform reflects audio level
   └─ Status: "Listening..."

4. Stop Speaking
   ├─ 2 second silence
   ├─ Microphone button returns to blue
   ├─ Status: "AI is responding..."
   └─ Transcription finalizes

5. AI Response
   ├─ Text streams in: "I'd be happy to help..."
   ├─ TTS plays audio
   ├─ Waveform shows AI speaking
   └─ Message appears in history

6. Continue Conversation
   ├─ Press Space again
   ├─ Say: "Create a checklist"
   ├─ AI generates checklist artifact
   └─ Artifact appears in right panel

7. Interact with Artifact
   ├─ Click checkbox
   ├─ Item gets strikethrough
   ├─ Progress bar updates
   └─ Continue conversation

8. End Session
   ├─ Close window or say "goodbye"
   ├─ Conversation auto-saves
   └─ Appears in history
```

---

### Flow 2: Research & Artifact Generation

```
1. Start Research Query
   ├─ "Compare electric vs gas cars"
   └─ AI starts analysis

2. First Artifact: Comparison Card
   ├─ AI generates pros/cons
   ├─ Appears in artifact viewer
   └─ Can reference while talking

3. Follow-up Question
   ├─ "What about cost over 5 years?"
   └─ AI provides detailed analysis

4. Second Artifact: Data Table
   ├─ Shows cost breakdown
   ├─ Year-by-year comparison
   └─ Tab appears in artifact viewer

5. Deeper Dive
   ├─ "Show me environmental impact"
   └─ AI discusses sustainability

6. Third Artifact: Progress Chart
   ├─ Shows CO2 reduction over time
   ├─ Multiple data series
   └─ Can switch between all 3 artifacts

7. Synthesis
   ├─ "Summarize the key points"
   ├─ AI creates final summary
   └─ Can export artifacts
```

---

### Flow 3: Daily Task Management

```
Morning:
1. Cmd+Shift+Space from email
2. "What's on my agenda today?"
3. AI references previous conversations
4. Generates checklist of tasks
5. Close window

Midday:
1. Reopen BubbleVoice
2. See morning conversation
3. Check off completed tasks
4. "Add: Review design mockups"
5. Checklist updates
6. Close

Evening:
1. Open history
2. See today's conversation
3. Review completed tasks (80%)
4. "What should I prioritize tomorrow?"
5. AI generates new checklist
6. Save for tomorrow
```

---

## Test Scenarios

### Scenario 1: Speed Test
**Goal**: Validate response times

**Test**:
1. Measure time from end of speech to AI response start
2. Target: < 1 second for Gemini 2.5 Flash-Lite
3. Measure TTS latency
4. Target: < 500ms to audio start

**Pass Criteria**:
- ✅ LLM response < 1.5s
- ✅ TTS start < 500ms
- ✅ Total latency < 2s
- ✅ Feels conversational

---

### Scenario 2: Interruption Accuracy
**Goal**: Validate interruption detection

**Test**:
1. Start AI response
2. Interrupt at various points (early, mid, late)
3. Verify audio stops immediately
4. Verify no audio overlap
5. Verify conversation continues naturally

**Pass Criteria**:
- ✅ Audio stops < 100ms
- ✅ No overlap
- ✅ Transcription accurate
- ✅ Context maintained

---

### Scenario 3: Artifact Quality
**Goal**: Validate artifact generation

**Test**:
1. Request each artifact type
2. Verify JSON schema is valid
3. Verify visual rendering
4. Verify interactivity (checkboxes)
5. Verify state persistence

**Pass Criteria**:
- ✅ All 5 types generate correctly
- ✅ Schemas validate
- ✅ Visuals match design
- ✅ Interactions work
- ✅ State persists

---

### Scenario 4: Memory & Context
**Goal**: Validate conversation memory

**Test**:
1. Have conversation about topic A
2. Close app
3. Reopen and continue
4. Verify AI remembers context
5. Reference previous artifacts
6. Verify AI recalls them

**Pass Criteria**:
- ✅ Context maintained across sessions
- ✅ Artifacts accessible
- ✅ RAG retrieves relevant history
- ✅ Responses are contextual

---

### Scenario 5: Multi-Provider Test
**Goal**: Validate all LLM providers

**Test**:
1. Configure OpenAI key
2. Have conversation
3. Switch to Anthropic
4. Have conversation
5. Switch to Gemini
6. Have conversation
7. Compare quality, speed, cost

**Pass Criteria**:
- ✅ All providers work
- ✅ Switching is seamless
- ✅ Quality is acceptable
- ✅ Gemini is fastest

---

## Visual Quality Checks

### Overall Aesthetic
- [ ] Liquid glass backgrounds throughout
- [ ] Consistent color palette
- [ ] Smooth animations (spring physics)
- [ ] No jarring transitions
- [ ] Works in light and dark mode
- [ ] Text is always readable
- [ ] Icons are consistent

### Typography
- [ ] Hierarchy is clear (headlines, body, captions)
- [ ] Line heights are comfortable
- [ ] No text clipping
- [ ] Proper alignment
- [ ] Consistent font weights

### Spacing
- [ ] Consistent padding (12px, 16px, 20px)
- [ ] Proper margins between elements
- [ ] No cramped layouts
- [ ] Breathing room around content
- [ ] Aligned to 8px grid

### Colors
- [ ] Accent color is prominent but not overwhelming
- [ ] Secondary colors support hierarchy
- [ ] Error states are red
- [ ] Success states are green
- [ ] Warnings are orange
- [ ] Disabled states are gray

### Animations
- [ ] Spring animations (response: 0.6, damping: 0.7)
- [ ] No animation longer than 0.8s
- [ ] Smooth 60fps
- [ ] Purposeful (not decorative)
- [ ] Can be reduced for accessibility

---

## Edge Cases & Error Scenarios

### Edge Case 1: Very Long Conversation
**Scenario**: 500+ messages in one conversation

**Expected**:
- ✅ Scrolling remains smooth
- ✅ Memory usage stays reasonable
- ✅ Persistence works (truncates to 500)
- ✅ RAG still retrieves relevant context

---

### Edge Case 2: Rapid Interruptions
**Scenario**: User interrupts every 2 seconds

**Expected**:
- ✅ Each interruption is handled
- ✅ No audio overlap
- ✅ No crashes
- ✅ Conversation remains coherent

---

### Edge Case 3: No Internet
**Scenario**: Network disconnects mid-conversation

**Expected**:
- ✅ Clear error message
- ✅ Can continue when reconnected
- ✅ No data loss
- ✅ Auto-retry

---

### Edge Case 4: Invalid Artifact JSON
**Scenario**: AI generates malformed JSON

**Expected**:
- ✅ Graceful error handling
- ✅ Error message in artifact viewer
- ✅ Conversation continues
- ✅ Can retry artifact generation

---

### Edge Case 5: Empty Conversation
**Scenario**: User opens app, closes immediately

**Expected**:
- ✅ No empty conversation saved
- ✅ No errors
- ✅ Clean state on reopen

---

## Success Metrics

### Performance
- ✅ App launch < 2s
- ✅ LLM response < 1.5s
- ✅ TTS latency < 500ms
- ✅ 60fps animations
- ✅ Memory < 200MB

### Quality
- ✅ Transcription accuracy > 95%
- ✅ Interruption detection < 100ms
- ✅ Artifact generation success > 90%
- ✅ Zero crashes in testing

### UX
- ✅ Users can complete first conversation < 1 minute
- ✅ Settings configuration < 2 minutes
- ✅ Artifact interaction is intuitive
- ✅ Error recovery is clear

---

## Next Steps

1. **Manual Testing**: Go through each user story
2. **Visual Review**: Check all quality criteria
3. **Performance Testing**: Measure all metrics
4. **Edge Case Testing**: Validate error handling
5. **User Testing**: Get feedback from real users
6. **Iteration**: Fix issues, improve UX
7. **Polish**: Final visual refinements

---

**Document Status**: Ready for Testing  
**Last Updated**: 2026-01-18  
**Version**: 1.0
