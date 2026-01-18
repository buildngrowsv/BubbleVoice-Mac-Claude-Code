#!/bin/bash
# BubbleVoice Mac - Ralph Wiggum Verification Loop
# Runs Claude Code in a loop until verification passes

set -e

PROJECT_DIR="/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code"
LOG_DIR="$PROJECT_DIR/claude-orchestration/logs"
STATUS_DIR="$PROJECT_DIR/claude-orchestration/status"

# Configuration
MAX_ITERATIONS=10
TASK="${1:-Phase 0 implementation}"
SESSION_ID=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$LOG_DIR/ralph_wiggum_${SESSION_ID}.log"
STATUS_FILE="$STATUS_DIR/ralph_wiggum.status"

echo "=========================================="
echo "  Ralph Wiggum Verification Loop"
echo "  Task: $TASK"
echo "  Max Iterations: $MAX_ITERATIONS"
echo "  Log: $LOG_FILE"
echo "=========================================="
echo ""

cd "$PROJECT_DIR"

# Initialize
iteration=0
success=false

echo "STARTING" > "$STATUS_FILE"
echo "Task: $TASK" >> "$STATUS_FILE"
echo "Started: $(date)" >> "$STATUS_FILE"

while [ $iteration -lt $MAX_ITERATIONS ] && [ "$success" = false ]; do
    iteration=$((iteration + 1))
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  ITERATION $iteration of $MAX_ITERATIONS"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    
    # Update status
    echo "RUNNING" > "$STATUS_FILE"
    echo "Iteration: $iteration/$MAX_ITERATIONS" >> "$STATUS_FILE"
    echo "Started: $(date)" >> "$STATUS_FILE"
    
    # Run Claude Code
    echo "Running Claude Code..." | tee -a "$LOG_FILE"
    
    claude --dangerously-skip-permissions -p "
RALPH WIGGUM ITERATION $iteration

## TASK
$TASK

## VERIFICATION CRITERIA
1. swift build succeeds (exit code 0)
2. No compiler errors
3. All required files exist

## INSTRUCTIONS
1. Check current state
2. If task incomplete, implement missing parts
3. Run 'swift build' to verify
4. Report: SUCCESS or NEEDS_MORE_WORK

## OUTPUT
End your response with exactly one of:
- VERIFICATION: SUCCESS
- VERIFICATION: NEEDS_MORE_WORK [reason]
" 2>&1 | tee -a "$LOG_FILE"
    
    # Check if Claude reported success
    if tail -20 "$LOG_FILE" | grep -q "VERIFICATION: SUCCESS"; then
        echo ""
        echo "✅ Claude reported SUCCESS"
        
        # Double-check with actual build
        echo "Verifying with swift build..."
        if swift build 2>&1 | tee -a "$LOG_FILE"; then
            echo ""
            echo "✅ Build verification PASSED"
            success=true
        else
            echo ""
            echo "⚠️ Build failed despite Claude saying success"
            echo "Continuing to next iteration..."
        fi
    else
        echo ""
        echo "🔄 Claude reported NEEDS_MORE_WORK"
        echo "Continuing to next iteration..."
    fi
    
    # Brief pause between iterations
    if [ "$success" = false ] && [ $iteration -lt $MAX_ITERATIONS ]; then
        echo ""
        echo "Pausing 5 seconds before next iteration..."
        sleep 5
    fi
done

echo ""
echo "=========================================="
if [ "$success" = true ]; then
    echo "  ✅ RALPH WIGGUM LOOP: SUCCESS"
    echo "  Completed in $iteration iteration(s)"
    echo "COMPLETED_SUCCESS" > "$STATUS_FILE"
else
    echo "  ❌ RALPH WIGGUM LOOP: MAX ITERATIONS"
    echo "  Reached $MAX_ITERATIONS iterations without success"
    echo "COMPLETED_MAX_ITERATIONS" > "$STATUS_FILE"
fi
echo "  Log: $LOG_FILE"
echo "=========================================="

echo "Iterations: $iteration" >> "$STATUS_FILE"
echo "Finished: $(date)" >> "$STATUS_FILE"
