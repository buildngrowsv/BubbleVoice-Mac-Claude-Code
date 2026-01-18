# BubbleVoice Mac - Build Checklist Audit

> **Generated:** January 18, 2026  
> **Auditor:** Claude Code (Reviewer Instance)  
> **Purpose:** Review BUILD_CHECKLIST.md for gaps, risks, and missing items

---

## Audit Summary

After reviewing the BUILD_CHECKLIST.md against PRD_BUBBLEVOICE_MAC.md and TECHNICAL_SPEC_BUBBLEVOICE_MAC.md, I've identified the following gaps and additions.

| Category | Gap Count | Priority |
|----------|-----------|----------|
| Missing Tasks | 23 | Mixed |
| Dependency Risks | 5 | High |
| Architectural Gaps | 4 | High |
| Testing Gaps | 6 | Medium |
| Security Gaps | 3 | High |
| UX Gaps | 5 | Medium |

---

## 🔴 Critical Missing Items

### 1. Wake Word Detection (P1 Feature - Not in Checklist!)

The PRD lists wake word activation ("Hey Turtle"/"Hey Rabbit") as P1, but it's completely missing from the checklist.

**Add to Phase 1:**
- [ ] Create `Core/Speech/WakeWordDetector.swift`
- [ ] Implement always-on low-power listening
- [ ] Support configurable wake phrases
- [ ] Handle false positive filtering
- [ ] Test: Wake word triggers activation reliably

### 2. Voice Command Parser (P1 Feature - Missing)

The PRD lists voice commands (stop, pause, interrupt) as P1.

**Add to Phase 1:**
- [ ] Create `Core/Speech/VoiceCommandParser.swift`
- [ ] Parse commands: "stop", "pause", "wait", "nevermind", "cancel"
- [ ] Distinguish commands from regular speech
- [ ] Execute commands immediately
- [ ] Test: Commands work mid-conversation

### 3. Conversation Summary Generation (In PRD, Missing from Implementation)

The PRD mentions conversation summaries for context compression.

**Add to Phase 5:**
- [ ] Create `Core/RAG/ConversationSummarizer.swift`
- [ ] Generate summaries for long conversations
- [ ] Use summaries in context when conversation exceeds token limit
- [ ] Store summaries with conversations
- [ ] Test: Long conversation summarized correctly

### 4. Menu Bar Popover (UI Component Missing)

Technical spec mentions `MenuBarPopover.swift` but not in checklist.

**Add to Phase 8:**
- [ ] Create `UI/Components/MenuBarPopover.swift`
- [ ] Quick actions from menu bar icon
- [ ] Show recent conversations
- [ ] Quick start new conversation
- [ ] Test: Popover appears and functions

### 5. Summary Card Artifact (Listed in Tech Spec, Missing from Phase 7)

**Add to Phase 7.1:**
- [ ] Create `SummaryCardArtifact.swift`
- [ ] Add `SummaryCardView.swift` renderer

---

## 🟠 High Priority Gaps

### 6. ObjectBox Generator Setup

ObjectBox requires a code generator that runs at build time. This is NOT mentioned.

**Add to Phase 0.2:**
- [ ] Install ObjectBox code generator (`Sourcery` based)
- [ ] Configure build phase to run generator
- [ ] Verify entity annotations generate code
- [ ] Test: Generated files appear in build

### 7. Model Download UI

Phase 9.4 mentions model download but no UI for progress.

**Add to Phase 9.4:**
- [ ] Create `Features/Settings/ModelDownloadView.swift`
- [ ] Show download progress bar
- [ ] Show estimated time remaining
- [ ] Allow cancel download
- [ ] Show model size before downloading
- [ ] Test: User can monitor and cancel downloads

### 8. Conversation Token Counting

The spec mentions token counting for context management but no implementation task.

**Add to Phase 5.5:**
- [ ] Implement token counting (tiktoken or similar)
- [ ] Track tokens per message
- [ ] Track tokens per conversation
- [ ] Warn when approaching context limit
- [ ] Test: Token counts are accurate

### 9. API Key Validation

Settings include API key entry but no validation.

**Add to Phase 8.6:**
- [ ] Add API key validation on entry
- [ ] Test key with lightweight API call
- [ ] Show success/failure indicator
- [ ] Clear feedback on invalid key
- [ ] Test: Invalid key rejected with explanation

### 10. Conversation Title Auto-Generation

PRD mentions auto-generated titles but no task.

**Add to Phase 5:**
- [ ] Implement auto-title generation from first exchange
- [ ] Use LLM to create concise title
- [ ] Allow user override
- [ ] Test: Conversations get meaningful titles

---

## 🟡 Medium Priority Gaps

### 11. Image Artifact (P2 Feature)

PRD mentions image generation as P2 but completely missing.

**Add to Phase 7 (mark as optional):**
- [ ] Create `ImageArtifact.swift`
- [ ] Integrate FLUX.1 or similar for generation
- [ ] Create `ImageArtifactView.swift` renderer
- [ ] Handle image caching
- [ ] Test: "Generate an image of X" works

### 12. Multi-Paragraph RAG Query

Technical spec mentions `multiParagraphRetrieve` but not in checklist.

**Add to Phase 5.4:**
- [ ] Implement multi-paragraph query
- [ ] Combine results with deduplication
- [ ] Use for complex memory queries
- [ ] Test: Multi-part query returns comprehensive results

### 13. Bubble Types Handling

The Bubble model has types (question, probe, memory, suggestion, action) but no differentiation in display.

**Add to Phase 8.5:**
- [ ] Style bubbles differently by type
- [ ] Memory bubbles reference past conversations
- [ ] Action bubbles are tappable commands
- [ ] Test: Different bubble types display distinctly

### 14. Conversation Archiving

Data model has `isArchived` but no UI to archive.

**Add to Phase 8.2:**
- [ ] Add archive action to conversation list
- [ ] Filter archived vs active conversations
- [ ] Show archived section
- [ ] Support unarchive
- [ ] Test: Archive/unarchive works

### 15. Audio Recording for Replay

Message model has `audioData` for replay but no implementation.

**Add to Phase 4:**
- [ ] Store original audio with message
- [ ] Add replay button to user messages
- [ ] Play back original audio
- [ ] Test: Can replay what user said

---

## 🔵 Dependency Risks Identified

### Risk 1: ObjectBox Swift Compatibility

**Issue:** ObjectBox Swift 4.0 may have compatibility issues with Swift 6.0 and macOS 15.

**Mitigation:**
- [ ] Verify ObjectBox works with Swift 6.0 before Phase 0
- [ ] Have fallback plan (SQLite + custom HNSW)
- [ ] Consider SwiftData as alternative
- [ ] Test early in Phase 0.2

### Risk 2: MLX Swift Examples Stability

**Issue:** Using `branch: "main"` for mlx-swift-examples is unstable.

**Mitigation:**
- [ ] Pin to specific commit once working version found
- [ ] Monitor for breaking changes
- [ ] Have local fork if needed
- [ ] Document known working commit

### Risk 3: OpenAI Swift SDK Limitations

**Issue:** MacPaw's OpenAI SDK may not support all needed features.

**Mitigation:**
- [ ] Verify structured output support
- [ ] Verify streaming support
- [ ] Have direct API fallback ready
- [ ] Test all features in Phase 3.2

### Risk 4: Apple Silicon Only Distribution

**Issue:** Excluding Intel Macs limits audience.

**Mitigation:**
- [ ] Document system requirements clearly
- [ ] Consider cloud-only mode for Intel (no local LLM)
- [ ] Add runtime check with graceful messaging

### Risk 5: 60-Second Speech Recognition Limit

**Issue:** Apple's SFSpeechRecognizer has 60-second limit.

**Mitigation:**
- [ ] Task already mentions auto-restart (Phase 1.2)
- [ ] Ensure seamless restart with no dropped audio
- [ ] Test long conversations (10+ minutes)
- [ ] Consider storing pending audio during restart

---

## 🔒 Security Gaps

### Security Gap 1: API Key Input Security

**Issue:** API key text field might allow paste from clipboard which could be logged.

**Add to Phase 8.6:**
- [ ] Use SecureField for API key entry
- [ ] Clear clipboard after paste (optional, with consent)
- [ ] Never log API key values
- [ ] Test: Key not visible in logs or debug output

### Security Gap 2: Conversation Data Encryption

**Issue:** Conversations stored in ObjectBox aren't encrypted by default.

**Consider adding:**
- [ ] Option for conversation encryption at rest
- [ ] Use app-specific encryption key
- [ ] Document reliance on FileVault

### Security Gap 3: Network Request Security

**Issue:** No mention of certificate pinning or TLS verification.

**Add to Phase 3.2:**
- [ ] Verify TLS 1.3 for all API calls
- [ ] Consider certificate pinning for LLM APIs
- [ ] Log but don't expose request/response bodies

---

## 🎨 UX Gaps

### UX Gap 1: First Run Experience

**Missing entirely. Add new section:**

**Add Phase 0.6: First Run Onboarding**
- [ ] Create `Features/Onboarding/WelcomeView.swift`
- [ ] Request microphone permission with explanation
- [ ] Request speech recognition permission
- [ ] Prompt for API key entry
- [ ] Optional: Download local model
- [ ] Brief tutorial overlay
- [ ] Test: First launch is smooth and clear

### UX Gap 2: Empty States

**No empty state designs mentioned.**

**Add to Phase 8:**
- [ ] Design empty history state ("No conversations yet")
- [ ] Design empty artifact state
- [ ] Design no-API-key state
- [ ] Provide actionable next steps in each
- [ ] Test: Empty states are helpful

### UX Gap 3: Loading States

**Minimal mention of loading states.**

**Add throughout UI phases:**
- [ ] Loading indicator for LLM generation
- [ ] Loading indicator for TTS synthesis
- [ ] Skeleton loaders for history list
- [ ] Progress indicator for model download
- [ ] Test: User never confused about what's happening

### UX Gap 4: Offline Behavior

**No handling for offline mode.**

**Add to Phase 9:**
- [ ] Detect network connectivity
- [ ] Gracefully degrade when offline
- [ ] Show offline indicator
- [ ] Queue actions for when online
- [ ] Test: App usable without internet (if local LLM)

### UX Gap 5: Keyboard Shortcuts

**Only global hotkey mentioned, but app should be keyboard-navigable.**

**Add to Phase 8:**
- [ ] Cmd+N: New conversation
- [ ] Cmd+W: Close window
- [ ] Cmd+,: Settings
- [ ] Escape: Cancel current action
- [ ] Up/Down: Navigate history
- [ ] Document all shortcuts
- [ ] Test: Power users can use keyboard only

---

## 🧪 Testing Gaps

### Testing Gap 1: No E2E Tests Planned

**Add to Phase 11:**
- [ ] Set up UI testing framework
- [ ] E2E: Complete conversation flow
- [ ] E2E: Settings change flow
- [ ] E2E: Artifact creation flow
- [ ] Run on CI

### Testing Gap 2: No Load Testing

**Add to Phase 11.3:**
- [ ] Test with 1000+ conversations in history
- [ ] Test with 100k+ RAG chunks
- [ ] Test 10+ minute continuous conversation
- [ ] Measure memory under load
- [ ] Test: Performance doesn't degrade at scale

### Testing Gap 3: No Network Failure Testing

**Add to Phase 11:**
- [ ] Test LLM timeout recovery
- [ ] Test TTS timeout recovery
- [ ] Test partial response handling
- [ ] Test rate limit handling
- [ ] Test: Graceful degradation works

### Testing Gap 4: No Memory Leak Testing

**Add to Phase 11.3:**
- [ ] Profile memory over extended use
- [ ] Check for audio buffer leaks
- [ ] Check for vector store leaks
- [ ] Run Instruments memory profiler
- [ ] Test: No memory growth over time

### Testing Gap 5: No Accessibility Testing

**Add to Phase 10.3:**
- [ ] Test with VoiceOver enabled
- [ ] Test with increased text size
- [ ] Test with reduced motion
- [ ] Verify focus management
- [ ] Test: App fully accessible

### Testing Gap 6: No Localization Testing

**Note:** PRD says v1 is English only, but should still test for future:
- [ ] Ensure all user-facing strings are localizable
- [ ] Use NSLocalizedString or equivalent
- [ ] Test date/number formatting
- [ ] Document localization readiness

---

## 📋 Additional Recommended Tasks

### Crash Reporting
- [ ] Integrate crash reporting (Sentry, etc.)
- [ ] Set up symbolication
- [ ] Create crash reporting consent flow
- [ ] Test: Crashes reported correctly

### Analytics (Optional, Privacy-Respecting)
- [ ] Define metrics to track (from PRD Section 5)
- [ ] Implement local-only analytics
- [ ] Add opt-in sharing to help improve
- [ ] Test: Metrics collected correctly

### App Lifecycle
- [ ] Handle app backgrounding
- [ ] Handle app termination
- [ ] Save state on terminate
- [ ] Restore state on launch
- [ ] Test: State persists correctly

### Update Interruption Handling
- [ ] Handle app update during conversation
- [ ] Save conversation before update
- [ ] Restore after update
- [ ] Test: Updates don't lose work

---

## Checklist Order Issues

### Issue 1: Dependencies in Wrong Order

Phase 3 (LLM) should come before Phase 4 (TTS) in the timer integration, which is correct. However, Phase 5 (RAG) should be earlier because:
- RAG context improves LLM responses
- Auto-retrieval should be part of LLM calls

**Recommendation:** Consider moving RAG core (5.1-5.4) to Phase 3.5, before LLM-timer integration.

### Issue 2: Agent System Depends on Artifacts

Phase 6 (Agents) includes ArtifactAgent, but Phase 7 (Artifacts) defines the artifact types. 

**Recommendation:** Move artifact type definitions (7.1) to before Phase 6, or have ArtifactAgent work with a generic JSON interface initially.

---

## Risk Matrix Summary

| Risk | Probability | Impact | Mitigation Status |
|------|-------------|--------|-------------------|
| ObjectBox incompatibility | Medium | High | Needs early testing |
| MLX examples breaking | Medium | High | Pin to commit |
| 60s speech limit issues | Low | Medium | Auto-restart planned |
| Memory pressure from local LLM | Medium | Medium | Memory budgets defined |
| Wake word false positives | Medium | Low | Needs tuning |
| First run experience poor | High | High | **MISSING - Add now** |
| Long conversation performance | Medium | Medium | Needs load testing |

---

## Recommended Priority Additions

### Must Have (Add Immediately)
1. ✅ First Run Onboarding (Phase 0.6)
2. ✅ Wake Word Detection (Phase 1)
3. ✅ Voice Command Parser (Phase 1)
4. ✅ ObjectBox compatibility verification (Phase 0)
5. ✅ Empty states (throughout UI)
6. ✅ Loading states (throughout UI)

### Should Have (Add to Plan)
1. Conversation summarization (Phase 5)
2. Auto-title generation (Phase 5)
3. API key validation (Phase 8)
4. Keyboard shortcuts (Phase 8)
5. E2E tests (Phase 11)

### Nice to Have (Consider)
1. Image artifact generation
2. Offline mode
3. Analytics
4. Crash reporting

---

## Audit Conclusion

The BUILD_CHECKLIST.md is comprehensive but has significant gaps that could cause problems:

1. **Wake word and voice commands are P1 features completely missing** - Must add
2. **First run experience is missing** - Critical for user adoption
3. **Dependency risks need early validation** - Especially ObjectBox
4. **Security needs attention** - API key handling, data encryption
5. **Testing strategy incomplete** - Missing E2E, load, and accessibility tests

**Recommendation:** Update BUILD_CHECKLIST.md with the items marked as "Must Have" before beginning development. Schedule early dependency validation in first week.

---

## Audit Sign-Off

| Role | Status | Notes |
|------|--------|-------|
| Primary Checklist Author | Created | See BUILD_CHECKLIST.md |
| Auditor (Claude Reviewer) | Audited | This document |
| Human Review | Pending | User should review both |

---

**End of Audit**
