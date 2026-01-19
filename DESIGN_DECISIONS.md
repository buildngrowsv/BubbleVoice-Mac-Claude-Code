# Design Decisions - BubbleVoice Mac

**Date:** 2026-01-18  
**Status:** Approved by Human (HC-8A)

---

## Core UX Principles

### 1. Voice-First, Not Software-First
- **The orb is the center of attention** - everything else fades into background
- **Ambient, meditative aesthetic** - dark background, glowing elements
- **Minimal distractions** - no panels until needed
- **Feels like thinking with a companion**, not using a tool

### 2. Conversation Layout (35% / 65% Split)

**When artifacts appear:**
- **Left (35%)**: Conversation area with voice orb, bubbles, transcription
- **Right (65%)**: Full artifact display with majority of screen space

**Rationale:**
- Artifacts need space for complex visualizations, graphs, tables
- Conversation remains visible but compressed
- Smooth animated transition between states

### 3. Bubble Interaction

**Behavior:**
- **Appear**: Expand from center point (scale 0 → 1.2 → 1) with upward float
- **Position**: Float organically around the orb at different heights
- **Lifetime**: 8 seconds, then contract and disappear (scale 1 → 0)
- **Stagger**: 400ms delay between each bubble appearing

**Design:**
- Rounded pills with glass morphism
- Subtle, not demanding attention
- Hover effect: slight scale up + glow
- Click to interact/save

### 4. Artifact Display

**Layout:**
- **Vertical scroll** through stacked artifact cards
- **Each card**: Max height 600px with internal scroll
- **Gap**: 20px between cards
- **Drag to reorder**: User can rearrange by importance

**Rendering:**
- **Full UI rendered** in each card (not previews)
- **Scrollable within card** for long content
- **Types**: Timeline, Checklist, Budget Chart, Data Table, Comparison Card

**Interaction:**
- Scroll panel to browse artifacts
- Scroll within card to read content
- Drag cards to reorder
- Each artifact is self-contained

### 5. Visual Aesthetic

**Liquid Glass Design:**
- `backdrop-filter: blur(40px)`
- `background: rgba(255, 255, 255, 0.03-0.08)`
- `border: 1px solid rgba(255, 255, 255, 0.1)`
- Subtle shadows and glows

**Color Palette:**
- Background: `#0a0a0f` (near black)
- Accent gradient: `rgba(102, 126, 234)` → `rgba(118, 75, 162)`
- Text: `rgba(255, 255, 255, 0.85-0.95)`
- Subtle elements: `rgba(255, 255, 255, 0.4-0.6)`

**Animations:**
- Cubic-bezier easing: `cubic-bezier(0.4, 0, 0.2, 1)`
- Smooth transitions: 0.3-0.4s
- Organic bubble animations with overshoot

### 6. Information Hierarchy

**Priority Order:**
1. **Voice Orb** - primary interaction point
2. **Transcription/Response** - what's being said
3. **Bubbles** - gentle suggestions
4. **Artifacts** - supporting visualizations (slide in when needed)
5. **History** - accessible but hidden (slide in from left)

---

## Implementation Notes for SwiftUI

### Key Components to Build:

1. **VoiceOrbView**
   - 200x200 circular gradient
   - Pulse animation when listening
   - Glow effects with shadows

2. **BubbleView**
   - Appear/disappear animations
   - Organic positioning
   - Auto-lifecycle (8s)

3. **ArtifactPanelView**
   - 65% width when visible
   - Vertical ScrollView with stacked cards
   - Drag gesture for reordering

4. **ArtifactCardView**
   - Max height 600px
   - Internal ScrollView
   - Glass morphism styling

5. **MainLayoutView**
   - HStack with dynamic widths
   - Smooth animated transitions
   - Conversation area compression

### Design System Values:

```swift
// Colors
static let backgroundDark = Color(hex: "0a0a0f")
static let accentPurple = Color(hex: "667eea")
static let accentViolet = Color(hex: "764ba2")
static let glassWhite = Color.white.opacity(0.08)
static let glassBorder = Color.white.opacity(0.1)

// Spacing
static let artifactGap: CGFloat = 20
static let cardPadding: CGFloat = 30
static let cardMaxHeight: CGFloat = 600

// Layout
static let conversationWidth: CGFloat = 0.35 // 35%
static let artifactWidth: CGFloat = 0.65 // 65%

// Animation
static let standardDuration: Double = 0.4
static let bubbleAppearDuration: Double = 0.6
static let bubbleLifetime: Double = 8.0
```

---

## Human Feedback Summary

**What worked:**
- ✅ Voice-first, orb-centered design
- ✅ Ambient, sophisticated aesthetic
- ✅ Bubbles that appear/disappear organically
- ✅ Artifacts taking majority of screen (65%)
- ✅ Vertical scroll through artifacts
- ✅ Scrollable within each artifact card

**What was rejected:**
- ❌ Three-panel dashboard layout (too "software-like")
- ❌ Horizontal carousel for artifacts (arrows to switch)
- ❌ Small artifact panel (500px was too narrow)
- ❌ List of artifact previews (need full rendering)

**Key insight:**
> "This is about THINKING, not WORKING"

The design should feel like talking to a thoughtful companion, not using productivity software.

---

## Next Steps

1. Implement VoiceOrbView with animations
2. Build BubbleView with lifecycle management
3. Create ArtifactPanelView with vertical scroll
4. Implement artifact renderers (Timeline, Checklist, etc.)
5. Add drag-to-reorder for artifacts
6. Polish with Liquid Glass design system

---

**Approved:** 2026-01-18  
**Prototype:** `prototypes/voice-first-v3.html`
