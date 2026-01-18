#!/bin/bash
# BubbleVoice Mac - Claude Code Implementer Instance
# Run this in a separate IDE terminal tab

set -e

PROJECT_DIR="/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code"
LOG_DIR="$PROJECT_DIR/claude-orchestration/logs"
STATUS_DIR="$PROJECT_DIR/claude-orchestration/status"
SESSION_ID=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$LOG_DIR/implementer_${SESSION_ID}.log"
STATUS_FILE="$STATUS_DIR/implementer.status"

# Create status file
echo "STARTING" > "$STATUS_FILE"
echo "Started: $(date)" >> "$STATUS_FILE"
echo "Log: $LOG_FILE" >> "$STATUS_FILE"

cd "$PROJECT_DIR"

echo "=========================================="
echo "BubbleVoice Mac - IMPLEMENTER Instance"
echo "Session: $SESSION_ID"
echo "Log: $LOG_FILE"
echo "=========================================="
echo ""
echo "Starting Claude Code..."
echo "Expected duration: 10-30 minutes per phase"
echo ""

# Update status
echo "RUNNING" > "$STATUS_FILE"
echo "Started: $(date)" >> "$STATUS_FILE"
echo "Phase: 0" >> "$STATUS_FILE"

# Run Claude Code with output to both terminal and log file
claude --dangerously-skip-permissions -p "You are the IMPLEMENTER for BubbleVoice Mac.

## YOUR MISSION
Complete Phase 0 of BUILD_CHECKLIST.md. Work through tasks 0.1 through 0.6 sequentially.

## RULES
1. Read BUILD_CHECKLIST.md first to understand tasks
2. For each task:
   - Implement it
   - Run 'swift build' to verify
   - If build fails, fix and retry (max 10 attempts)
   - If succeeds, move to next task
3. Write detailed progress to: claude-orchestration/logs/progress_${SESSION_ID}.md
4. After each major task, create a checkpoint file in claude-orchestration/status/

## TASKS FOR THIS SESSION
- 0.1: Create Swift Package (if not done)
- 0.2: Add dependencies  
- 0.3: Create app shell files
- 0.4: Create entitlements
- 0.5: Create logging service
- 0.6: First run experience concept (HTML mockup)

## OUTPUT
Write detailed thinking and progress to the log file.
Create files directly - you have full permissions.

START NOW with reading BUILD_CHECKLIST.md and executing tasks." 2>&1 | tee "$LOG_FILE"

# Update status when done
echo "COMPLETED" > "$STATUS_FILE"
echo "Finished: $(date)" >> "$STATUS_FILE"
echo "Log: $LOG_FILE" >> "$STATUS_FILE"

echo ""
echo "=========================================="
echo "IMPLEMENTER session complete"
echo "Check log: $LOG_FILE"
echo "=========================================="
