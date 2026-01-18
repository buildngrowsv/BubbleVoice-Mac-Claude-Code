#!/bin/bash
# BubbleVoice Mac - Start All Phase 0 Instances
# This creates multiple terminal windows/tabs for parallel work

PROJECT_DIR="/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code"
SCRIPTS_DIR="$PROJECT_DIR/claude-orchestration/scripts"

echo "=========================================="
echo "  BubbleVoice Mac - Phase 0 Orchestrator"
echo "=========================================="
echo ""
echo "This will open Claude Code instances in Terminal.app"
echo ""
echo "Expected timeline:"
echo "  - Implementer: 15-30 minutes"
echo "  - Reviewer: 5-10 minutes (after implementer)"
echo ""
echo "You can monitor progress with:"
echo "  $SCRIPTS_DIR/monitor-instances.sh"
echo ""
read -p "Press Enter to start, or Ctrl+C to cancel..."

# Open Implementer in new Terminal tab
echo "Starting IMPLEMENTER instance..."
osascript -e "tell application \"Terminal\"
    activate
    do script \"cd $PROJECT_DIR && $SCRIPTS_DIR/start-implementer.sh\"
end tell"

echo ""
echo "✅ Implementer started in new Terminal window"
echo ""
echo "Once implementer creates files, you can start reviewer with:"
echo "  $SCRIPTS_DIR/start-reviewer.sh"
echo ""
echo "Monitor all instances with:"
echo "  $SCRIPTS_DIR/monitor-instances.sh"
echo ""
echo "Or check logs directly:"
echo "  tail -f $PROJECT_DIR/claude-orchestration/logs/*.log"
