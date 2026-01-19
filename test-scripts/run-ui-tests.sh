#!/bin/bash
# ============================================================================
# run-ui-tests.sh - Execute XCUITest UI Automation Suite
# ============================================================================
#
# TECHNICAL: Runs UI tests with xcodebuild and captures results.
# Outputs screenshots to test-screenshots/ directory.
#
# USAGE:
#   ./test-scripts/run-ui-tests.sh              # Run all UI tests
#   ./test-scripts/run-ui-tests.sh smoke        # Run smoke tests only
#   ./test-scripts/run-ui-tests.sh screenshots  # Run screenshot capture tests
#   ./test-scripts/run-ui-tests.sh animations   # Run animation tests
#
# PREREQUISITES:
# - Xcode installed with command line tools
# - BubbleVoiceMac scheme configured
# - macOS 15.0+ for Liquid Glass features
#
# DATE: 2026-01-19
# ============================================================================

set -e

# ----------------------------------------------------------------------------
# Configuration
# ----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
RESULTS_DIR="$PROJECT_DIR/test-results"
SCREENSHOTS_DIR="$PROJECT_DIR/test-screenshots"
SCHEME="BubbleVoiceMac"
DESTINATION="platform=macOS"
TIMEOUT=300

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Create necessary directories
setup_directories() {
    log_info "Setting up directories..."
    mkdir -p "$RESULTS_DIR"
    mkdir -p "$SCREENSHOTS_DIR"
    mkdir -p "$SCREENSHOTS_DIR/baselines"
}

# Run all UI tests
run_all_tests() {
    log_info "Running all UI tests..."
    
    timeout $TIMEOUT xcodebuild test \
        -scheme "$SCHEME" \
        -destination "$DESTINATION" \
        -only-testing:BubbleVoiceMacUITests \
        -resultBundlePath "$RESULTS_DIR/ui-tests-$(date +%Y%m%d-%H%M%S)" \
        2>&1 | tail -100
    
    if [ $? -eq 0 ]; then
        log_success "All UI tests passed!"
    else
        log_error "Some UI tests failed. Check results in $RESULTS_DIR"
        return 1
    fi
}

# Run smoke tests only
run_smoke_tests() {
    log_info "Running smoke tests..."
    
    timeout $TIMEOUT xcodebuild test \
        -scheme "$SCHEME" \
        -destination "$DESTINATION" \
        -only-testing:BubbleVoiceMacUITests/BubbleVoiceMacUITests/testAppLaunches \
        -only-testing:BubbleVoiceMacUITests/BubbleVoiceMacUITests/testMenuBarItemExists \
        -only-testing:BubbleVoiceMacUITests/BubbleVoiceMacUITests/testVoiceActivationButtonExists \
        -resultBundlePath "$RESULTS_DIR/smoke-tests-$(date +%Y%m%d-%H%M%S)" \
        2>&1 | tail -50
    
    if [ $? -eq 0 ]; then
        log_success "Smoke tests passed!"
    else
        log_error "Smoke tests failed."
        return 1
    fi
}

# Run screenshot capture tests
run_screenshot_tests() {
    log_info "Running screenshot capture tests..."
    
    timeout $TIMEOUT xcodebuild test \
        -scheme "$SCHEME" \
        -destination "$DESTINATION" \
        -only-testing:BubbleVoiceMacUITests/ScreenshotCaptureTests \
        -only-testing:BubbleVoiceMacUITests/BubbleVoiceMacUITests/testCaptureAllUIStates \
        -resultBundlePath "$RESULTS_DIR/screenshot-tests-$(date +%Y%m%d-%H%M%S)" \
        2>&1 | tail -50
    
    log_success "Screenshot tests completed. Check $RESULTS_DIR for captured screenshots."
}

# Run animation tests
run_animation_tests() {
    log_info "Running animation performance tests..."
    
    timeout $TIMEOUT xcodebuild test \
        -scheme "$SCHEME" \
        -destination "$DESTINATION" \
        -only-testing:BubbleVoiceMacUITests/AnimationPerformanceTests \
        -only-testing:BubbleVoiceMacUITests/BubbleVoiceMacUITests/testWaveformAnimation \
        -resultBundlePath "$RESULTS_DIR/animation-tests-$(date +%Y%m%d-%H%M%S)" \
        2>&1 | tail -50
    
    log_success "Animation tests completed."
}

# Extract screenshots from result bundle
extract_screenshots() {
    local result_bundle="$1"
    
    if [ -z "$result_bundle" ]; then
        log_warning "No result bundle specified for screenshot extraction"
        return
    fi
    
    log_info "Extracting screenshots from $result_bundle..."
    
    # Use xcresulttool to extract attachments
    if command -v xcrun &> /dev/null; then
        xcrun xcresulttool get --path "$result_bundle" --format json > "$RESULTS_DIR/results.json" 2>/dev/null || true
        log_info "Results exported to $RESULTS_DIR/results.json"
    fi
}

# Print help
print_help() {
    echo "BubbleVoice Mac UI Test Runner"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  all          Run all UI tests (default)"
    echo "  smoke        Run smoke tests only (quick verification)"
    echo "  screenshots  Run screenshot capture tests"
    echo "  animations   Run animation performance tests"
    echo "  help         Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0              # Run all tests"
    echo "  $0 smoke        # Quick smoke test"
    echo "  $0 screenshots  # Capture UI screenshots"
}

# ----------------------------------------------------------------------------
# Main
# ----------------------------------------------------------------------------

main() {
    cd "$PROJECT_DIR"
    
    echo "=============================================="
    echo "  BubbleVoice Mac UI Test Runner"
    echo "=============================================="
    echo ""
    
    setup_directories
    
    local command="${1:-all}"
    
    case "$command" in
        all)
            run_all_tests
            ;;
        smoke)
            run_smoke_tests
            ;;
        screenshots)
            run_screenshot_tests
            ;;
        animations)
            run_animation_tests
            ;;
        help|--help|-h)
            print_help
            ;;
        *)
            log_error "Unknown command: $command"
            print_help
            exit 1
            ;;
    esac
    
    echo ""
    log_info "Results saved to: $RESULTS_DIR"
    log_info "Screenshots saved to: $SCREENSHOTS_DIR"
}

main "$@"
