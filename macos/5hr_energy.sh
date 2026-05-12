#!/bin/bash
# Runs `claude -p "say hi"` and schedules the next macOS wake.
# Invoked by launchd (com.user.5hrenergy) on the interval defined in `config`.

LOG="$HOME/Library/Logs/5hr_energy.log"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# Load INTERVAL_HOURS from the config installed next to this script.
# shellcheck disable=SC1091
. "$SCRIPT_DIR/config"

# launchd has a minimal PATH — probe common install locations if not on PATH.
CLAUDE_BIN="$(command -v claude 2>/dev/null \
    || ls "$HOME/.local/bin/claude" 2>/dev/null \
    || ls /usr/local/bin/claude 2>/dev/null \
    || ls /opt/homebrew/bin/claude 2>/dev/null \
    || echo claude)"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG"; }

log "--- wake/tick (interval=${INTERVAL_HOURS}h) ---"
log "Running: MAX_THINKING_TOKENS=0 claude --model haiku -p 'say hi'"
MAX_THINKING_TOKENS=0 "$CLAUDE_BIN" --model haiku -p "say hi" >> "$LOG" 2>&1
log "Exit code: $?"

# Cancel any previously scheduled wakes from this agent, then set a fresh one.
sudo /usr/bin/pmset schedule cancelall >> "$LOG" 2>&1
NEXT=$(date -v+"${INTERVAL_HOURS}"H "+%m/%d/%Y %H:%M:%S")
log "Scheduling next wake: $NEXT"
sudo /usr/bin/pmset schedule wake "$NEXT" >> "$LOG" 2>&1
