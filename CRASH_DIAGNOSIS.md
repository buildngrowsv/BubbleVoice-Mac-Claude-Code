# BubbleVoice Mac - Crash Diagnosis Report

**Date**: 2026-01-18  
**Status**: App runs but crashes after ~2 minutes

## Summary

The BubbleVoice Mac app successfully builds and launches, but experiences issues:

1. ✅ **Build**: Compiles successfully with only minor warnings
2. ✅ **Launch**: Process starts (confirmed via `ps`)
3. ⚠️ **Window**: No window visible
4. ❌ **Crash**: App crashes after running for ~2 minutes

## Identified Issues

### 1. Missing Bundle Identifier Configuration

**Error Message**:
```
Cannot index window tabs due to missing main bundle identifier
```

**Root Cause**: Swift Package Manager builds don't automatically use the `Info.plist` file. The app is running without proper bundle configuration.

**Impact**: 
- System can't properly identify the app
- Window management issues
- Menu bar integration may fail

### 2. Layout Recursion Warning

**Error Message**:
```
It's not legal to call -layoutSubtreeIfNeeded on a view which is already being laid out
```

**Root Cause**: One of the SwiftUI views is causing a layout recursion, likely in:
- `MainLayoutView`
- `VoiceOrbView`
- `BubbleView`
- Or another custom view

**Impact**:
- Performance degradation
- Potential crash after repeated layout cycles

### 3. LSUIElement Configuration Issue

**Issue**: `Info.plist` has `LSUIElement` set to `true`, making the app run as menu bar-only (no dock icon, no visible windows by default).

**Impact**:
- Window doesn't appear automatically
- App appears to "not work" even though it's running
- User can't interact with the app without knowing the hotkey

## Why It Crashes

Based on the evidence, the app likely crashes due to:

1. **Layout Recursion**: The layout warning indicates a view is triggering infinite layout cycles, eventually exhausting resources
2. **Missing Bundle Configuration**: Without proper Info.plist integration, AppKit may behave unpredictably
3. **Window Management**: The combination of `LSUIElement=true` and SwiftUI WindowGroup may be causing conflicts

## Solutions

### Immediate Fix: Run with Xcode Project

Swift Package Manager is great for libraries but has limitations for full macOS apps. We need to:

1. **Create an Xcode project** that wraps the Swift Package
2. **Properly configure Info.plist** in the Xcode project
3. **Set up entitlements** correctly
4. **Configure bundle identifier** in project settings

### Short-term Fix: Disable LSUIElement

For testing, we can temporarily set `LSUIElement` to `false` to make the window visible:

```xml
<key>LSUIElement</key>
<false/>
```

### Long-term Fix: Debug Layout Issue

We need to find and fix the view causing layout recursion:

1. Add layout debugging to views
2. Use Xcode's View Debugger
3. Check for circular dependencies in view updates
4. Review `@State`, `@Binding`, and `@Published` property usage

## How to Detect Crashes

### Method 1: Check Process Status
```bash
ps aux | grep BubbleVoiceMac | grep -v grep
```

If no output, the app crashed or was killed.

### Method 2: Check Crash Reports
```bash
ls -lt ~/Library/Logs/DiagnosticReports/ | grep -i bubble
```

### Method 3: Monitor System Logs
```bash
log stream --predicate 'process == "BubbleVoiceMac"' --level debug
```

### Method 4: Use Our Status Script
```bash
./check-app-status.sh
```

## Recommended Next Steps

1. **Create Xcode Project**: Convert from pure SPM to Xcode project with SPM dependencies
2. **Fix Layout Issue**: Debug the layout recursion warning
3. **Test Window Visibility**: Ensure window shows on launch
4. **Add Crash Reporting**: Integrate crash reporting for better diagnostics
5. **Add Logging**: Use OSLog for proper system logging instead of print()

## Files Created for Debugging

- `run-with-logging.sh` - Runs app with comprehensive logging
- `check-app-status.sh` - Checks app health and diagnoses issues
- `logs/runtime/` - Runtime log directory

## Current Workaround

To run the app and see it:

1. Launch the app: `swift run BubbleVoiceMac`
2. Press **Cmd+Shift+Space** to activate (global hotkey)
3. Or click the menu bar icon (if visible)

The app IS working, but the window management needs fixing.
