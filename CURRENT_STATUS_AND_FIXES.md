# BubbleVoice Mac - Current Status & Fixes Needed

**Date**: 2026-01-18  
**Status**: App builds successfully but has UI integration issues

---

## ✅ What's Working

### Speech Recognition (STT)
- ✅ **Apple Native**: Using `SFSpeechRecognizer` (Apple's Speech framework)
- ✅ **On-device**: Privacy-first, no data sent to servers
- ✅ **Real-time**: Partial results for live transcription
- ✅ **Continuous**: Streams audio buffers from `AVAudioEngine`
- ✅ **60s limit**: Apple restriction, auto-restarts for long conversations

**Location**: `Sources/BubbleVoiceMac/Core/Speech/SpeechRecognitionService.swift`

### Text-to-Speech (TTS)
- ✅ **macOS `say` command**: Using `/usr/bin/say` as requested
- ✅ **NOT using AppleScript**: Direct Process execution
- ✅ **High quality voices**: Access to all 184 macOS voices
- ✅ **Offline**: No internet required
- ✅ **Zero cost**: Built-in system utility

**Location**: `Sources/BubbleVoiceMac/Core/TTS/MacOSTTSProvider.swift`

**Example usage**:
```swift
// Synthesize to file
say -v Samantha -r 200 -o output.aiff "Hello world"
```

### Bubble System
- ✅ **BubbleView**: Individual bubble with animations (appear/disappear/hover)
- ✅ **BubbleContainerView**: Manages multiple bubbles with positioning
- ✅ **Positioning logic**: Polar coordinates around orb (angle + distance)
- ✅ **Animations**: Expand/contract, float up, fade in/out
- ✅ **Lifecycle**: 8 second lifetime, auto-disappear
- ✅ **Staggered appearance**: Bubbles appear with delays

**Location**: `Sources/BubbleVoiceMac/UI/Components/BubbleView.swift`

**Positioning strategy**:
```swift
// 5 predefined positions around the orb
BubblePosition(angle: 45, distance: 180, height: -40)   // Top-right
BubblePosition(angle: 135, distance: 200, height: 20)   // Top-left
BubblePosition(angle: 225, distance: 190, height: -20)  // Bottom-left
BubblePosition(angle: 315, distance: 210, height: 40)   // Bottom-right
BubblePosition(angle: 90, distance: 220, height: 0)     // Right
```

### Editable Speech Input
- ✅ **EditableSpeechInput component**: Fully built with all features
- ✅ **Real-time editing**: Click to edit while speaking
- ✅ **Microphone button**: Visual feedback, pulsing when listening
- ✅ **Send button**: Appears when text is ready
- ✅ **Keyboard shortcuts**: Space to speak, Enter to send

**Location**: `Sources/BubbleVoiceMac/Features/Conversation/EditableSpeechInput.swift`

---

## ❌ What's NOT Working

### Issue 1: Bubbles Stacking on Top of Each Other

**Problem**: Bubbles appear all in one place instead of positioned around the orb

**Root Cause**: The `BubbleContainerView` IS being used in `MainLayoutView`, but the positioning might not be visible because:
1. The orb is centered in a ZStack
2. Bubbles use polar coordinates (angle + distance) to position around orb
3. The ZStack needs proper frame sizing for positioning to work

**Current Code** (MainLayoutView.swift lines 92-99):
```swift
BubbleContainerView(
    bubbles: $activeBubbles,
    onBubbleTap: { bubbleText in
        handleBubbleTap(bubbleText)
    }
)
```

**Fix Needed**:
- Ensure the ZStack has proper dimensions
- Verify the orb is at the center of the coordinate space
- Add visual debugging to see bubble positions

### Issue 2: EditableSpeechInput Not in MainLayoutView

**Problem**: `MainLayoutView` shows simple "Listening..." text instead of the editable input

**Current Code** (MainLayoutView.swift lines 133-145):
```swift
if conversationState == .listening {
    Text("Listening...")
        .font(.system(size: Typography.body, weight: Typography.medium))
        .foregroundColor(ColorTokens.textSecondary)
        // ... styling ...
}
```

**Fix Needed**: Replace with `EditableSpeechInput` component

**Status**: ✅ **FIXED** in `ConversationView.swift` but NOT in `MainLayoutView.swift`

### Issue 3: Two Different Views for Conversation

**Problem**: There are TWO conversation views:
1. `MainLayoutView` - Voice-first with orb (used in app)
2. `ConversationView` - Chat-style with messages (not used?)

**Current Setup**:
- `BubbleVoiceMacApp` → `ContentView` → `MainLayoutView`
- `ConversationView` exists but isn't integrated

**Fix Needed**: Decide which view to use or merge them

---

## 🔧 Fixes to Implement

### Fix 1: Integrate EditableSpeechInput into MainLayoutView

Replace the transcription view in `MainLayoutView.swift`:

```swift
// BEFORE (lines 130-164)
private var transcriptionView: some View {
    VStack(spacing: Spacing.sm) {
        if conversationState == .listening {
            Text("Listening...")
                // ... styling ...
        }
        
        if conversationState == .speaking {
            Text("AI is responding...")
                // ... styling ...
        }
    }
}

// AFTER
private var transcriptionView: some View {
    EditableSpeechInput(
        text: $currentTranscript,
        isListening: conversationState == .listening,
        isPartial: conversationState == .listening,
        placeholder: "Speak or type your message...",
        onSend: { text in
            handleSendMessage(text)
        },
        onMicrophoneTap: {
            handleOrbTap()
        }
    )
    .frame(maxWidth: 600)
    .padding(.horizontal, Spacing.xl)
}
```

### Fix 2: Add State for Current Transcript

Add to `MainLayoutView`:

```swift
@State private var currentTranscript: String = ""

// Method to handle sending
private func handleSendMessage(_ text: String) {
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
    
    // Process the message
    print("[MainLayoutView] Sending message: \(text)")
    
    // Clear transcript
    currentTranscript = ""
    
    // TODO: Send to ConversationOrchestrator
}
```

### Fix 3: Debug Bubble Positioning

Add visual debugging to see where bubbles are:

```swift
// In BubbleContainerView, add debug overlay
#if DEBUG
.overlay(
    ForEach(visibleBubbles) { bubble in
        Circle()
            .fill(Color.red.opacity(0.3))
            .frame(width: 20, height: 20)
            .offset(
                x: bubble.position.distance * cos(bubble.position.angle * .pi / 180),
                y: bubble.position.distance * sin(bubble.position.angle * .pi / 180) + bubble.position.height
            )
    }
)
#endif
```

### Fix 4: Ensure Bubbles Have Content

Check that `activeBubbles` array is being populated:

```swift
// In handleOrbTap() after state changes to .speaking
activeBubbles = [
    "Create a timeline",
    "Show me a chart",
    "Make a checklist",
    "Tell me more",
    "What else?"
]
```

---

## 🎯 Summary

### STT/TTS Status
- ✅ **STT**: Apple native `SFSpeechRecognizer` (on-device)
- ✅ **TTS**: macOS `say` command (NOT AppleScript, direct Process)

### UI Components Status
- ✅ **BubbleView**: Built and working
- ✅ **BubbleContainerView**: Built with positioning logic
- ✅ **EditableSpeechInput**: Built but not integrated into MainLayoutView
- ❌ **Integration**: Need to connect EditableSpeechInput to MainLayoutView
- ❌ **Bubble positioning**: May need debugging to verify positions

### Next Steps
1. Integrate `EditableSpeechInput` into `MainLayoutView`
2. Add `currentTranscript` state binding
3. Debug bubble positioning with visual overlay
4. Test the full flow: speak → see text → edit → send → bubbles appear
5. Verify bubbles position correctly around orb

---

## 📝 Code Locations

| Component | File Path |
|-----------|-----------|
| Speech Recognition | `Sources/BubbleVoiceMac/Core/Speech/SpeechRecognitionService.swift` |
| TTS Provider | `Sources/BubbleVoiceMac/Core/TTS/MacOSTTSProvider.swift` |
| Bubble View | `Sources/BubbleVoiceMac/UI/Components/BubbleView.swift` |
| Editable Input | `Sources/BubbleVoiceMac/Features/Conversation/EditableSpeechInput.swift` |
| Main Layout | `Sources/BubbleVoiceMac/UI/MainLayoutView.swift` |
| Conversation View | `Sources/BubbleVoiceMac/Features/Conversation/ConversationView.swift` |
| App Entry | `Sources/BubbleVoiceMac/BubbleVoiceMacApp.swift` |

---

**Last Updated**: 2026-01-18
