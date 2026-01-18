#!/bin/bash
# Monitor progress of all Claude Code instances

PROJECT_DIR="/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code"
STATUS_DIR="$PROJECT_DIR/claude-orchestration/status"

clear
echo "=========================================="
echo "BubbleVoice Mac - Claude Code Monitor"
echo "$(date)"
echo "=========================================="
echo ""

# Check if instances are running
echo "🔍 Running Processes:"
ps aux | grep -E "claude.*Phase 1" | grep -v grep | awk '{print "  PID " $2 ": " $11 " " $12 " " $13 " " $14}' || echo "  No Claude instances running"
echo ""

# Check status files
echo "📊 Instance Status:"
for status_file in "$STATUS_DIR"/*.status; do
    if [ -f "$status_file" ]; then
        instance=$(basename "$status_file" .status)
        echo "  [$instance]"
        cat "$status_file" | sed 's/^/    /'
        echo ""
    fi
done

# Check recent logs
echo "📝 Recent Activity:"
echo ""
echo "  Implementer (last 10 lines):"
tail -n 10 /tmp/phase1_implementer.out 2>/dev/null | sed 's/^/    /' || echo "    No log yet"
echo ""
echo "  Tester (last 10 lines):"
tail -n 10 /tmp/phase1_tester.out 2>/dev/null | sed 's/^/    /' || echo "    No log yet"
echo ""

# Check build status
echo "🔨 Build Status:"
cd "$PROJECT_DIR"
if swift build --show-dependencies 2>&1 | grep -q "error:"; then
    echo "  ❌ Build has errors"
else
    echo "  ✅ Build is clean"
fi
echo ""

# Check progress log
echo "📈 Progress Log (last 20 lines):"
tail -n 20 "$PROJECT_DIR/logs/PROGRESS_LOG.md" | sed 's/^/  /'
echo ""

echo "=========================================="
echo "Press Ctrl+C to stop monitoring"
echo "Refresh: watch -n 10 $0"
echo "=========================================="
