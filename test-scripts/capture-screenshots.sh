#!/bin/bash
# ============================================================================
# capture-screenshots.sh - Quick Screenshot Capture for BubbleVoice Mac
# ============================================================================
#
# TECHNICAL: Captures screenshots of the running BubbleVoice app using
# macOS screencapture. Works without needing XCUITest setup.
#
# USAGE:
#   ./test-scripts/capture-screenshots.sh           # Capture main window
#   ./test-scripts/capture-screenshots.sh all       # Capture all states
#   ./test-scripts/capture-screenshots.sh baseline  # Save as baselines
#
# PREREQUISITES:
# - BubbleVoiceMac app must be running
# - Screen Recording permission granted to Terminal
#
# DATE: 2026-01-19
# ============================================================================

set -e

# ----------------------------------------------------------------------------
# Configuration
# ----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
SCREENSHOTS_DIR="$PROJECT_DIR/test-screenshots"
BASELINES_DIR="$SCREENSHOTS_DIR/baselines"
APP_NAME="BubbleVoiceMac"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

# ----------------------------------------------------------------------------
# Functions
# ----------------------------------------------------------------------------

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Setup directories
setup() {
    mkdir -p "$SCREENSHOTS_DIR"
    mkdir -p "$BASELINES_DIR"
}

# Check if app is running
check_app_running() {
    if ! pgrep -x "$APP_NAME" > /dev/null; then
        log_warning "$APP_NAME is not running. Starting it..."
        open -a "$APP_NAME" 2>/dev/null || {
            log_warning "Could not start $APP_NAME. Capturing screen instead."
            return 1
        }
        sleep 2
    fi
    return 0
}

# Get window ID for the app
get_window_id() {
    osascript -e "tell application \"System Events\" to get id of first window of process \"$APP_NAME\"" 2>/dev/null || echo ""
}

# Capture full screen
capture_screen() {
    local name="${1:-screen}"
    local output="$SCREENSHOTS_DIR/${name}-$TIMESTAMP.png"
    
    log_info "Capturing full screen: $output"
    screencapture -x "$output"
    log_success "Saved: $output"
}

# Capture specific window
capture_window() {
    local name="${1:-window}"
    local output="$SCREENSHOTS_DIR/${name}-$TIMESTAMP.png"
    
    local window_id=$(get_window_id)
    
    if [ -n "$window_id" ]; then
        log_info "Capturing window (ID: $window_id): $output"
        screencapture -l "$window_id" "$output"
        log_success "Saved: $output"
    else
        log_warning "Could not find window, capturing screen instead"
        capture_screen "$name"
    fi
}

# Capture as baseline (for visual regression)
capture_baseline() {
    local name="${1:-baseline}"
    local output="$BASELINES_DIR/${name}.png"
    
    local window_id=$(get_window_id)
    
    if [ -n "$window_id" ]; then
        log_info "Capturing baseline: $output"
        screencapture -l "$window_id" "$output"
        log_success "Baseline saved: $output"
    else
        log_warning "Could not find window, capturing screen"
        screencapture -x "$output"
        log_success "Baseline saved: $output"
    fi
}

# Capture all UI states (requires manual interaction)
capture_all_states() {
    log_info "Capturing all UI states..."
    log_info "Please interact with the app as prompted."
    echo ""
    
    # Main window
    read -p "Press Enter to capture: Main window (idle state)..."
    capture_window "main-idle"
    
    # Voice active
    read -p "Press Enter to capture: Voice button clicked (listening)..."
    capture_window "voice-listening"
    
    # Processing
    read -p "Press Enter to capture: Processing state..."
    capture_window "processing"
    
    # Response
    read -p "Press Enter to capture: AI response visible..."
    capture_window "response"
    
    # Settings (open with Cmd+,)
    read -p "Open Settings (Cmd+,), then press Enter to capture..."
    capture_window "settings"
    
    # Bubbles visible
    read -p "Press Enter to capture: Bubbles panel visible..."
    capture_window "bubbles"
    
    log_success "All states captured!"
    log_info "Screenshots saved to: $SCREENSHOTS_DIR"
}

# Print help
print_help() {
    echo "BubbleVoice Mac Screenshot Capture"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  window       Capture app window (default)"
    echo "  screen       Capture full screen"
    echo "  all          Interactive capture of all UI states"
    echo "  baseline     Save current window as baseline"
    echo "  help         Show this help"
    echo ""
    echo "Output Directory: $SCREENSHOTS_DIR"
}

# ----------------------------------------------------------------------------
# Main
# ----------------------------------------------------------------------------

main() {
    setup
    
    local command="${1:-window}"
    
    case "$command" in
        window)
            check_app_running
            capture_window "bubblevoice"
            ;;
        screen)
            capture_screen "screen"
            ;;
        all)
            check_app_running
            capture_all_states
            ;;
        baseline)
            check_app_running
            capture_baseline "main-window"
            ;;
        help|--help|-h)
            print_help
            ;;
        *)
            # Treat as custom name
            check_app_running
            capture_window "$command"
            ;;
    esac
}

main "$@"
