# Claude Code Orchestration System

This folder contains scripts to run and monitor multiple Claude Code instances for BubbleVoice Mac development.

## Quick Start

### Option 1: Start Everything (Opens Terminal Windows)

```bash
./scripts/start-all-phase0.sh
```

This opens a new Terminal window with the Implementer instance.

### Option 2: Run Manually in IDE Terminals

Open IDE terminal tabs and run:

```bash
# Terminal 1: Implementer
./scripts/start-implementer.sh

# Terminal 2: Reviewer (after implementer creates files)
./scripts/start-reviewer.sh

# Terminal 3: Monitor
./scripts/monitor-instances.sh
```

### Option 3: Ralph Wiggum Loop

```bash
./scripts/ralph-wiggum-loop.sh "Complete Phase 0 tasks"
```

This runs Claude Code in a verification loop until the build succeeds.

---

## Scripts

| Script | Purpose | Duration |
|--------|---------|----------|
| `start-implementer.sh` | Main coding instance | 15-30 min |
| `start-reviewer.sh` | Reviews code quality | 5-10 min |
| `monitor-instances.sh` | Check status of all instances | Instant |
| `start-all-phase0.sh` | Launch Phase 0 in Terminal.app | - |
| `ralph-wiggum-loop.sh` | Verification loop (iterate until success) | Varies |

---

## Monitoring

### Check Instance Status

```bash
./scripts/monitor-instances.sh
```

Shows:
- 🟢 RUNNING - Instance active
- ✅ COMPLETED - Instance finished
- 🟡 WAITING - Waiting for dependency
- 🔴 ERROR - Something went wrong

### Watch Logs Live

```bash
# All logs
tail -f logs/*.log

# Specific instance
tail -f logs/implementer_*.log
```

### Check Build Status

```bash
cd /Users/ak/UserRoot/Github/researching-callkit-repos/BubbleVoice-Mac-Claude-Code
swift build
```

---

## Folder Structure

```
claude-orchestration/
├── scripts/
│   ├── start-implementer.sh    # Main implementer
│   ├── start-reviewer.sh       # Code reviewer
│   ├── monitor-instances.sh    # Status checker
│   ├── start-all-phase0.sh     # Launch all Phase 0
│   └── ralph-wiggum-loop.sh    # Verification loop
├── logs/
│   ├── implementer_YYYYMMDD_HHMMSS.log
│   ├── reviewer_YYYYMMDD_HHMMSS.log
│   └── ralph_wiggum_YYYYMMDD_HHMMSS.log
├── status/
│   ├── implementer.status
│   ├── reviewer.status
│   └── ralph_wiggum.status
└── README.md
```

---

## Expected Timeline

| Phase | Instances | Total Time |
|-------|-----------|------------|
| Phase 0: Setup | 1 Implementer | 20-40 min |
| Phase 1: Voice | 1 Impl + 1 Tester | 1-2 hours |
| Phase 2: Conversation | 1 Impl + 1 Reviewer | 2-3 hours |
| ... | ... | ... |

**Human Checkpoints add additional time for review and iteration.**

---

## Troubleshooting

### Claude Code Hangs

If Claude Code seems stuck:
1. Check the log file: `tail -f logs/implementer_*.log`
2. It may be doing a large operation
3. Wait up to 5 minutes before killing

### Build Fails

1. Check error in log: `grep -i error logs/*.log`
2. Run manually: `swift build 2>&1 | head -50`
3. Restart implementer with fix instructions

### Permission Denied

```bash
chmod +x scripts/*.sh
```

---

## For Cursor Agent

When the human asks you to check on Claude Code instances:

1. Run: `./scripts/monitor-instances.sh`
2. Check logs: `tail -50 logs/implementer_*.log`
3. Report status and any issues
4. If complete, verify build: `swift build`
