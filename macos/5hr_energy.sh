#!/bin/bash
# Runs `claude -p "say hi"` and schedules the next macOS wake.
# Invoked by launchd (com.user.5hrenergy) at the fixed calendar times in `config`.

LOG="$HOME/Library/Logs/5hr_energy.log"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# Load fixed calendar times from the config installed next to this script.
# shellcheck disable=SC1091
. "$SCRIPT_DIR/config"
: "${MACOS_CALENDAR_TIMES:=04:00 09:00 16:00 21:00}"

# launchd has a minimal PATH — probe common install locations if not on PATH.
CLAUDE_BIN="$(command -v claude 2>/dev/null \
    || ls "$HOME/.local/bin/claude" 2>/dev/null \
    || ls /usr/local/bin/claude 2>/dev/null \
    || ls /opt/homebrew/bin/claude 2>/dev/null \
    || echo claude)"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG"; }

next_calendar_wake() {
    MACOS_CALENDAR_TIMES="$MACOS_CALENDAR_TIMES" python3 - <<'PY'
from datetime import datetime, timedelta
import os

slots = []
for slot in os.environ["MACOS_CALENDAR_TIMES"].split():
    hour_text, minute_text = slot.split(":", 1)
    slots.append((int(hour_text), int(minute_text)))

now = datetime.now()
candidates = []
for hour, minute in slots:
    candidate = now.replace(hour=hour, minute=minute, second=0, microsecond=0)
    if candidate <= now:
        candidate += timedelta(days=1)
    candidates.append(candidate)

print(min(candidates).strftime("%m/%d/%Y %H:%M:%S"))
PY
}

schedule_next_wake() {
    local next_wake

    next_wake="$(next_calendar_wake)"
    if /usr/bin/pmset -g sched | grep -F "wake at $next_wake by 'pmset'" > /dev/null; then
        log "Wake already scheduled: $next_wake"
        return
    fi

    log "Scheduling next wake: $next_wake"
    sudo /usr/bin/pmset schedule wake "$next_wake" >> "$LOG" 2>&1
}

log "--- wake/tick (fixed schedule: ${MACOS_CALENDAR_TIMES}) ---"
schedule_next_wake
log "Running: MAX_THINKING_TOKENS=0 claude --model haiku -p 'say hi'"
MAX_THINKING_TOKENS=0 "$CLAUDE_BIN" --model haiku -p "say hi" >> "$LOG" 2>&1
log "Exit code: $?"
