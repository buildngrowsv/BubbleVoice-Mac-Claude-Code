#!/bin/bash
# BubbleVoice Mac - Phase 1 Tester Instance
# Run this in a separate IDE terminal tab (after implementer creates files)

set -e

PROJECT_DIR="/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code"
LOG_DIR="$PROJECT_DIR/claude-orchestration/logs"
STATUS_DIR="$PROJECT_DIR/claude-orchestration/status"
SESSION_ID=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$LOG_DIR/phase1_tester_${SESSION_ID}.log"
STATUS_FILE="$STATUS_DIR/phase1_tester.status"

mkdir -p "$LOG_DIR" "$STATUS_DIR"

# Create status file
echo "STARTING" > "$STATUS_FILE"
echo "Started: $(date)" >> "$STATUS_FILE"
echo "Log: $LOG_FILE" >> "$STATUS_FILE"

cd "$PROJECT_DIR"

echo "=========================================="
echo "BubbleVoice Mac - PHASE 1 TESTER"
echo "Session: $SESSION_ID"
echo "Log: $LOG_FILE"
echo "=========================================="
echo ""
echo "Starting Claude Code for Phase 1 Testing..."
echo ""

# Update status
echo "RUNNING" > "$STATUS_FILE"
echo "Started: $(date)" >> "$STATUS_FILE"
echo "Phase: 1 - Testing" >> "$STATUS_FILE"

# Run Claude Code
claude "
You are the TESTER for BubbleVoice Mac Phase 1: Voice Pipeline.

## YOUR MISSION
Create comprehensive tests for Phase 1 components as they are implemented.

## CONTEXT
- Phase 1 components are being implemented by another Claude instance
- You create tests to verify each component works correctly
- Read TECHNICAL_SPEC Section 4.1 for expected behavior

## YOUR TASKS
For each Phase 1 component:

### 1.1 AudioEngineManager Tests
- Create Tests/BubbleVoiceMacTests/AudioEngineManagerTests.swift
- Test: Engine starts and stops
- Test: Capture can start/stop
- Test: Audio level is calculated
- Test: Playback works
- Test: Interruption stops playback
- Test: Permission checking works
- Mock AVAudioEngine where needed

### 1.2 SpeechRecognitionService Tests
- Create Tests/BubbleVoiceMacTests/SpeechRecognitionServiceTests.swift
- Test: Authorization flow
- Test: Recognition starts/stops
- Test: Partial transcripts published
- Test: Final transcripts published
- Test: 60-second timeout handling
- Mock SFSpeechRecognizer

### 1.3 EditableSpeechInput Tests
- Create Tests/BubbleVoiceMacTests/EditableSpeechInputTests.swift
- Test: TextField updates with speech
- Test: User can edit text
- Test: Send button works
- Test: Enter key sends
- Test: Partial vs final styling

### 1.4 AudioPlaybackService Tests
- Create Tests/BubbleVoiceMacTests/AudioPlaybackServiceTests.swift
- Test: Audio data converts to buffer
- Test: Playback schedules correctly
- Test: Interruption stops quickly (<100ms)
- Test: Completion callback fires

### 1.5 WaveformView Tests
- Create Tests/BubbleVoiceMacTests/WaveformViewTests.swift
- Test: View updates with audio level
- Test: Animation is smooth
- Test: Canvas renders correctly

## RALPH WIGGUM TECHNIQUE
For EACH test file:
1. Wait for implementer to create the component
2. Read the component implementation
3. Write comprehensive tests
4. Run swift test
5. Fix any test failures
6. Achieve >80% code coverage
7. Update logs/PROGRESS_LOG.md

## VERIFICATION CRITERIA
- All tests pass
- Code coverage >80% for Phase 1 components
- Tests are well-documented
- Tests use proper mocking/stubbing

## COMPLETION PROMISE
I will create tests for all Phase 1 components and ensure they pass.

Run tests continuously: swift test --parallel
" 2>&1 | tee "$LOG_FILE"

# Update status on completion
echo "COMPLETED" > "$STATUS_FILE"
echo "Finished: $(date)" >> "$STATUS_FILE"

echo ""
echo "=========================================="
echo "Phase 1 Tester COMPLETE"
echo "Check log: $LOG_FILE"
echo "=========================================="
