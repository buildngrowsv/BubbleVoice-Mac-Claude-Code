#!/bin/bash
# BubbleVoice Mac - Phase 1 Implementer Instance
# Run this in a separate IDE terminal tab

set -e

PROJECT_DIR="/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code"
LOG_DIR="$PROJECT_DIR/claude-orchestration/logs"
STATUS_DIR="$PROJECT_DIR/claude-orchestration/status"
SESSION_ID=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$LOG_DIR/phase1_implementer_${SESSION_ID}.log"
STATUS_FILE="$STATUS_DIR/phase1_implementer.status"

mkdir -p "$LOG_DIR" "$STATUS_DIR"

# Create status file
echo "STARTING" > "$STATUS_FILE"
echo "Started: $(date)" >> "$STATUS_FILE"
echo "Log: $LOG_FILE" >> "$STATUS_FILE"

cd "$PROJECT_DIR"

echo "=========================================="
echo "BubbleVoice Mac - PHASE 1 IMPLEMENTER"
echo "Session: $SESSION_ID"
echo "Log: $LOG_FILE"
echo "=========================================="
echo ""
echo "Starting Claude Code for Phase 1: Voice Pipeline..."
echo "Expected duration: 2-4 hours"
echo ""

# Update status
echo "RUNNING" > "$STATUS_FILE"
echo "Started: $(date)" >> "$STATUS_FILE"
echo "Phase: 1 - Voice Pipeline" >> "$STATUS_FILE"

# Run Claude Code with Ralph Wiggum loop
claude "
You are the IMPLEMENTER for BubbleVoice Mac Phase 1: Voice Pipeline Foundation.

## YOUR MISSION
Complete Phase 1 tasks (1.1-1.5) from BUILD_CHECKLIST.md.

## CONTEXT
- Phase 0 is complete: Package.swift, AppDelegate, AppState, LoggingService exist
- Phase 1.1 AudioEngineManager is COMPLETE
- Read BUILD_CHECKLIST.md for Phase 1 tasks
- Read TECHNICAL_SPEC_BUBBLEVOICE_MAC.md Section 4.1 for specs
- Read .claude/CLAUDE.md for project rules

## YOUR TASKS (in order)
1. ✅ Phase 1.1: AudioEngineManager (DONE)
2. Phase 1.2: SpeechRecognitionService
   - Create Core/Speech/SpeechRecognitionService.swift
   - Implement SFSpeechRecognizer wrapper
   - Add authorization request flow
   - Enable on-device recognition mode
   - Implement buffer appending from AudioEngineManager
   - Publish partialTranscript and finalTranscript
   - Handle 60-second timeout with auto-restart
   - Test: Speak → see text appear <100ms

3. Phase 1.3: EditableSpeechInput View
   - Create Features/Conversation/EditableSpeechInput.swift
   - SwiftUI TextField showing speech in real-time
   - Allow user to edit/correct before sending
   - Add Send button and Enter key binding
   - Show partial vs final text differently

4. Phase 1.4: AudioPlaybackService
   - Create Core/Audio/AudioPlaybackService.swift
   - Or integrate into AudioEngineManager (decide based on complexity)
   - Accept audio Data and AVAudioFormat
   - Schedule playback through AudioEngineManager's playerNode
   - Implement play() and stopPlayback() (<100ms interruption)

5. Phase 1.5: WaveformView
   - Create Features/Conversation/WaveformView.swift
   - Subscribe to AudioEngineManager.audioLevel
   - Render animated bars or sine wave
   - Use SwiftUI Canvas for performance

## RALPH WIGGUM TECHNIQUE
For EACH task:
1. Read relevant spec sections
2. Implement the file
3. Run swift build
4. Fix any errors
5. Run swift test (if tests exist)
6. Update logs/PROGRESS_LOG.md
7. VERIFY task is complete before moving to next

## VERIFICATION CRITERIA
After each task:
- swift build succeeds with no errors or warnings
- Code has extensive comments per project guidelines
- Logging uses correct API: Log.category(message, level: .info)
- All @MainActor and Sendable issues resolved
- Progress logged to logs/PROGRESS_LOG.md

## COMPLETION PROMISE
I will complete Phase 1.2-1.5 by iterating until:
- All 5 Phase 1 tasks are checked off
- swift build succeeds
- Phase 1 Verification criteria met (see BUILD_CHECKLIST.md)

DO NOT STOP until Phase 1 is complete.
" 2>&1 | tee "$LOG_FILE"

# Update status on completion
echo "COMPLETED" > "$STATUS_FILE"
echo "Finished: $(date)" >> "$STATUS_FILE"

echo ""
echo "=========================================="
echo "Phase 1 Implementer COMPLETE"
echo "Check log: $LOG_FILE"
echo "=========================================="
