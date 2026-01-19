#!/bin/bash

# ============================================================================
# run-with-logging.sh - Run BubbleVoice with comprehensive logging
# ============================================================================
#
# **Purpose**: Runs the BubbleVoice Mac app with full logging capture to help
# diagnose crashes and runtime issues.
#
# **Features**:
# - Captures stdout and stderr to log file
# - Monitors for crashes and saves crash reports
# - Shows real-time log output
# - Detects when app exits and reports exit code
#
# **Usage**: ./run-with-logging.sh
#
# **Date**: 2026-01-18
# ============================================================================

set -e

# Configuration
LOG_DIR="./logs/runtime"
LOG_FILE="$LOG_DIR/bubblevoice-$(date +%Y%m%d-%H%M%S).log"
CRASH_DIR="$HOME/Library/Logs/DiagnosticReports"

# Create log directory
mkdir -p "$LOG_DIR"

echo "============================================================================"
echo "BubbleVoice Mac - Run with Logging"
echo "============================================================================"
echo "Log file: $LOG_FILE"
echo "Crash reports: $CRASH_DIR"
echo "============================================================================"
echo ""

# Function to check for crashes
check_for_crashes() {
    echo ""
    echo "Checking for crash reports..."
    
    # Find recent crash reports for BubbleVoiceMac
    find "$CRASH_DIR" -name "BubbleVoiceMac*.crash" -o -name "BubbleVoiceMac*.ips" 2>/dev/null | \
    while read -r crash_file; do
        # Check if file was modified in last 5 minutes
        if [[ $(find "$crash_file" -mmin -5 2>/dev/null) ]]; then
            echo "❌ CRASH DETECTED: $crash_file"
            echo ""
            echo "Crash report summary:"
            head -n 50 "$crash_file"
            echo ""
            echo "Full crash report saved at: $crash_file"
            return 1
        fi
    done
    
    echo "✅ No recent crashes found"
    return 0
}

# Function to monitor app process
monitor_app() {
    local pid=$1
    echo "Monitoring process $pid..."
    
    # Wait for process to exit
    while kill -0 "$pid" 2>/dev/null; do
        sleep 1
    done
    
    # Get exit code
    wait "$pid" 2>/dev/null
    local exit_code=$?
    
    echo ""
    echo "============================================================================"
    echo "App exited with code: $exit_code"
    echo "============================================================================"
    
    if [ $exit_code -ne 0 ]; then
        echo "❌ Non-zero exit code detected"
        check_for_crashes
    else
        echo "✅ Clean exit"
    fi
    
    return $exit_code
}

# Build and run the app
echo "Building BubbleVoice Mac..."
swift build 2>&1 | tee -a "$LOG_FILE"

if [ ${PIPESTATUS[0]} -ne 0 ]; then
    echo "❌ Build failed"
    exit 1
fi

echo ""
echo "✅ Build successful"
echo ""
echo "Starting BubbleVoice Mac..."
echo "Press Ctrl+C to stop"
echo "============================================================================"
echo ""

# Run the app with logging
.build/arm64-apple-macosx/debug/BubbleVoiceMac 2>&1 | tee -a "$LOG_FILE" &
APP_PID=$!

echo "App started with PID: $APP_PID"
echo ""

# Monitor the app
monitor_app $APP_PID
EXIT_CODE=$?

echo ""
echo "Log saved to: $LOG_FILE"
echo ""

exit $EXIT_CODE
