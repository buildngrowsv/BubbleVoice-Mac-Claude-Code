#!/bin/bash
# BubbleVoice Mac - Claude Code Reviewer Instance
# Run this in a separate IDE terminal tab AFTER implementer creates files

set -e

PROJECT_DIR="/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code"
LOG_DIR="$PROJECT_DIR/claude-orchestration/logs"
STATUS_DIR="$PROJECT_DIR/claude-orchestration/status"
SESSION_ID=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$LOG_DIR/reviewer_${SESSION_ID}.log"
STATUS_FILE="$STATUS_DIR/reviewer.status"

# Create status file
echo "STARTING" > "$STATUS_FILE"
echo "Started: $(date)" >> "$STATUS_FILE"

cd "$PROJECT_DIR"

echo "=========================================="
echo "BubbleVoice Mac - REVIEWER Instance"
echo "Session: $SESSION_ID"
echo "Log: $LOG_FILE"
echo "=========================================="
echo ""

# Check if there are Swift files to review
if [ ! -d "Sources/BubbleVoiceMac" ]; then
    echo "ERROR: No Sources/BubbleVoiceMac directory found."
    echo "Run the IMPLEMENTER first to create files."
    echo "WAITING" > "$STATUS_FILE"
    exit 1
fi

echo "Starting Claude Code Reviewer..."
echo "Expected duration: 5-15 minutes"
echo ""

# Update status
echo "RUNNING" > "$STATUS_FILE"

# Run Claude Code reviewer
claude --dangerously-skip-permissions -p "You are the CODE REVIEWER for BubbleVoice Mac.

## YOUR MISSION
Review all Swift files in Sources/BubbleVoiceMac/ for quality.

## REVIEW CHECKLIST
For each file, check:
1. [ ] Has extensive comments (Technical, Why/Because, Product Context)
2. [ ] Follows one-function-per-class pattern
3. [ ] Uses descriptive names
4. [ ] Has proper error handling
5. [ ] Thread safety considerations documented
6. [ ] No hardcoded secrets or API keys

## OUTPUT FORMAT
Write review to: claude-orchestration/logs/review_${SESSION_ID}.md

Format:
# Code Review - [Date]

## File: [filename]
### Score: [1-10]
### Issues Found:
- Issue 1 (Severity: High/Medium/Low)
- Issue 2

### Recommendations:
- Recommendation 1
- Recommendation 2

## Overall Summary
[Summary of code quality]

## DO NOT
- Modify any code (you are REVIEWER only)
- Skip any files

START reviewing now." 2>&1 | tee "$LOG_FILE"

echo "COMPLETED" > "$STATUS_FILE"
echo "Finished: $(date)" >> "$STATUS_FILE"

echo ""
echo "Review complete. Check: $LOG_FILE"
