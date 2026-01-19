# Phase 8 Implementation Plan - SwiftUI

**Based on approved prototype:** `voice-first-v3.html`  
**Date:** 2026-01-18

---

## Implementation Order

### 1. Design System (Foundation)
**File:** `Sources/BubbleVoiceMac/UI/Design/DesignSystem.swift`

```swift
- ColorTokens (background, accents, glass effects)
- Typography (font sizes, weights)
- Spacing (gaps, padding, margins)
- Animation (durations, curves)
- Layout (width ratios, max heights)
```

### 2. Voice Orb Component
**File:** `Sources/BubbleVoiceMac/UI/Components/VoiceOrbView.swift`

- Circular gradient background
- Pulse animation when listening
- Glow/shadow effects
- Tap gesture handling
- State-driven appearance

### 3. Bubble System
**Files:**
- `Sources/BubbleVoiceMac/UI/Components/BubbleView.swift`
- `Sources/BubbleVoiceMac/UI/Components/BubbleContainerView.swift`

- Individual bubble with appear/disappear animations
- Container managing multiple bubbles
- Organic positioning logic
- 8-second lifecycle
- Tap gesture handling

### 4. Artifact Renderers (Polish existing)
**Files:** `Sources/BubbleVoiceMac/Core/Artifacts/Views/*.swift`

- Apply Liquid Glass styling
- Add max-height + scroll
- Polish animations
- Hover effects

### 5. Artifact Panel
**File:** `Sources/BubbleVoiceMac/Features/Artifacts/ArtifactPanelView.swift`

- 65% width when visible
- Vertical ScrollView
- Stacked artifact cards
- Drag-to-reorder gestures
- Smooth slide-in animation

### 6. Main Layout
**File:** `Sources/BubbleVoiceMac/UI/MainLayoutView.swift`

- HStack with dynamic widths
- Conversation area (35% when compressed)
- Artifact panel (65% when visible)
- Animated transitions
- State management

---

## Estimated Time: 6-8 hours

**Priority:** High - This is the core UX  
**Blocking:** None - can proceed immediately  
**Next Checkpoint:** HC-8B (Bubble UI polish) after implementation
