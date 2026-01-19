#!/bin/bash

# ============================================================================
# check-app-status.sh - Comprehensive BubbleVoice App Status Check
# ============================================================================
#
# **Purpose**: Diagnoses whether BubbleVoice Mac is running correctly and
# identifies any issues.
#
# **Checks**:
# - Process status (is it running?)
# - Window status (is window visible?)
# - Memory/CPU usage
# - Recent crash reports
# - System logs for errors
#
# **Usage**: ./check-app-status.sh
#
# **Date**: 2026-01-18
# ============================================================================

echo "============================================================================"
echo "BubbleVoice Mac - Status Check"
echo "============================================================================"
echo ""

# Check if app is running
echo "1. Process Status:"
echo "-------------------"
if pgrep -f "BubbleVoiceMac" > /dev/null; then
    PID=$(pgrep -f "BubbleVoiceMac" | head -n 1)
    echo "✅ App is running (PID: $PID)"
    
    # Get process details
    ps -p $PID -o pid,ppid,%cpu,%mem,state,start,time,command | tail -n 1
    
    # Check how long it's been running
    START_TIME=$(ps -p $PID -o lstart | tail -n 1)
    echo "   Started: $START_TIME"
else
    echo "❌ App is NOT running"
    echo ""
    echo "2. Checking for recent crashes..."
    echo "-----------------------------------"
    
    # Check for crash reports
    CRASH_DIR="$HOME/Library/Logs/DiagnosticReports"
    RECENT_CRASHES=$(find "$CRASH_DIR" -name "BubbleVoiceMac*.crash" -o -name "BubbleVoiceMac*.ips" -mmin -10 2>/dev/null)
    
    if [ -n "$RECENT_CRASHES" ]; then
        echo "❌ Recent crash reports found:"
        echo "$RECENT_CRASHES"
        echo ""
        echo "Most recent crash summary:"
        LATEST_CRASH=$(echo "$RECENT_CRASHES" | head -n 1)
        echo "File: $LATEST_CRASH"
        echo ""
        echo "Exception Type:"
        grep -A 2 "Exception Type:" "$LATEST_CRASH" 2>/dev/null || echo "Could not read crash report"
        echo ""
        echo "Crashed Thread:"
        grep -A 5 "Crashed Thread:" "$LATEST_CRASH" 2>/dev/null || echo "Could not read crash report"
    else
        echo "✅ No recent crash reports found"
    fi
    
    exit 1
fi

echo ""
echo "2. Window Status:"
echo "------------------"
# Check if window is visible
WINDOWS=$(osascript -e 'tell application "System Events" to get name of every window of every process whose name contains "BubbleVoice"' 2>/dev/null)
if [ -n "$WINDOWS" ]; then
    echo "✅ Windows found: $WINDOWS"
else
    echo "⚠️  No windows visible (app may be in background)"
fi

echo ""
echo "3. Menu Bar Status:"
echo "--------------------"
# Check if app is in menu bar
if osascript -e 'tell application "System Events" to get name of every process whose background only is false' 2>/dev/null | grep -q "BubbleVoiceMac"; then
    echo "✅ App is in foreground applications list"
else
    echo "⚠️  App not in foreground list"
fi

echo ""
echo "4. Recent System Logs (last 30 seconds):"
echo "------------------------------------------"
# Get recent logs
log show --predicate 'process == "BubbleVoiceMac"' --last 30s --style compact 2>/dev/null | tail -n 20

echo ""
echo "5. Console Output Check:"
echo "-------------------------"
# Check if there are any error messages in system log
ERRORS=$(log show --predicate 'process == "BubbleVoiceMac" AND messageType == "Error"' --last 5m 2>/dev/null | wc -l)
if [ "$ERRORS" -gt 0 ]; then
    echo "⚠️  Found $ERRORS error messages in last 5 minutes"
    log show --predicate 'process == "BubbleVoiceMac" AND messageType == "Error"' --last 5m --style compact 2>/dev/null | tail -n 10
else
    echo "✅ No error messages in last 5 minutes"
fi

echo ""
echo "6. App Health Summary:"
echo "-----------------------"
if pgrep -f "BubbleVoiceMac" > /dev/null; then
    UPTIME=$(ps -p $PID -o etime | tail -n 1 | xargs)
    echo "✅ App is healthy"
    echo "   Uptime: $UPTIME"
    echo "   Memory: $(ps -p $PID -o %mem | tail -n 1 | xargs)%"
    echo "   CPU: $(ps -p $PID -o %cpu | tail -n 1 | xargs)%"
else
    echo "❌ App is not running"
fi

echo ""
echo "============================================================================"
