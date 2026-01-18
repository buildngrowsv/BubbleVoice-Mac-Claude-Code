#!/bin/bash
# BubbleVoice Mac - Monitor Claude Code Instances
# Run this to check status of all instances

PROJECT_DIR="/Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code"
STATUS_DIR="$PROJECT_DIR/claude-orchestration/status"
LOG_DIR="$PROJECT_DIR/claude-orchestration/logs"

clear
echo "=========================================="
echo "  BubbleVoice Mac - Instance Monitor"
echo "  $(date)"
echo "=========================================="
echo ""

# Check each instance status
echo "📊 INSTANCE STATUS"
echo "-------------------"

for status_file in "$STATUS_DIR"/*.status 2>/dev/null; do
    if [ -f "$status_file" ]; then
        instance=$(basename "$status_file" .status)
        status=$(head -1 "$status_file")
        
        case $status in
            "RUNNING")
                echo "🟢 $instance: RUNNING"
                ;;
            "COMPLETED")
                echo "✅ $instance: COMPLETED"
                ;;
            "WAITING")
                echo "🟡 $instance: WAITING"
                ;;
            "ERROR")
                echo "🔴 $instance: ERROR"
                ;;
            *)
                echo "⚪ $instance: $status"
                ;;
        esac
        
        # Show additional info
        tail -n +2 "$status_file" 2>/dev/null | sed 's/^/   /'
        echo ""
    fi
done

if [ ! "$(ls -A $STATUS_DIR 2>/dev/null)" ]; then
    echo "No instances running yet."
    echo ""
fi

# Check latest logs
echo ""
echo "📝 LATEST LOG ENTRIES"
echo "---------------------"

for log_file in $(ls -t "$LOG_DIR"/*.log 2>/dev/null | head -3); do
    if [ -f "$log_file" ]; then
        echo ""
        echo "📄 $(basename $log_file):"
        echo "   Last 5 lines:"
        tail -5 "$log_file" 2>/dev/null | sed 's/^/   /'
    fi
done

if [ ! "$(ls -A $LOG_DIR/*.log 2>/dev/null)" ]; then
    echo "No logs yet."
fi

# Check build status
echo ""
echo ""
echo "🔨 BUILD STATUS"
echo "---------------"
cd "$PROJECT_DIR"
if [ -f "Package.swift" ]; then
    echo "Package.swift: ✅ EXISTS"
    
    # Quick build check (with timeout)
    echo "Running swift build check (10s timeout)..."
    if timeout 10 swift build 2>&1 | tail -3; then
        echo "Build: ✅ SUCCESS"
    else
        echo "Build: ⚠️ Check logs"
    fi
else
    echo "Package.swift: ❌ NOT FOUND"
fi

echo ""
echo "=========================================="
echo "  Refresh: Run this script again"
echo "  Logs: $LOG_DIR/"
echo "=========================================="
