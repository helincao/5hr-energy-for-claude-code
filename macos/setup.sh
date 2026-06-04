#!/bin/bash
# One-time setup: installs the launchd agent and grants passwordless sudo for pmset.
# Reads fixed calendar wake times from ../config (MACOS_CALENDAR_TIMES).
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="$REPO_ROOT/config"

if [ ! -f "$CONFIG_FILE" ]; then
    echo "Error: config file not found at $CONFIG_FILE" >&2
    exit 1
fi
# shellcheck disable=SC1090
. "$CONFIG_FILE"
: "${MACOS_CALENDAR_TIMES:=04:00 09:00 16:00 21:00}"

PLIST_DST="$HOME/Library/LaunchAgents/com.user.5hrenergy.plist"
# Install the script to ~/Library so launchd can read it without TCC restrictions.
# launchd agents cannot read files in ~/Documents/~/Desktop/~/Downloads — macOS TCC
# (Transparency, Consent, and Control) blocks access with EPERM for those locations.
INSTALL_DIR="$HOME/Library/Application Support/5hr-energy"
INSTALLED_SCRIPT="$INSTALL_DIR/5hr_energy.sh"
INSTALLED_CONFIG="$INSTALL_DIR/config"
SUDOERS_FILE="/etc/sudoers.d/5hr_energy_pmset"
SUDOERS_TMP="$(mktemp "${TMPDIR:-/tmp}/5hr_energy_pmset.XXXXXX")"
WHOAMI="$(whoami)"

cleanup() {
    rm -f "$SUDOERS_TMP"
}

trap cleanup EXIT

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

build_start_calendar_interval() {
    local slot hour minute
    for slot in $MACOS_CALENDAR_TIMES; do
        hour=$((10#${slot%:*}))
        minute=$((10#${slot#*:}))
        cat <<PLIST_SLOT
        <dict>
            <key>Hour</key>
            <integer>$hour</integer>
            <key>Minute</key>
            <integer>$minute</integer>
        </dict>
PLIST_SLOT
    done
}

echo "=== 5hr Energy for Claude Code — Setup (macOS schedule: ${MACOS_CALENDAR_TIMES}) ==="

# 1. Install the script + config to ~/Library (TCC-safe) and make script executable.
mkdir -p "$INSTALL_DIR"
cp "$SCRIPT_DIR/5hr_energy.sh" "$INSTALLED_SCRIPT"
cp "$CONFIG_FILE" "$INSTALLED_CONFIG"
xattr -d com.apple.quarantine "$INSTALLED_SCRIPT" 2>/dev/null || true
xattr -d com.apple.quarantine "$INSTALLED_CONFIG" 2>/dev/null || true
chmod +x "$INSTALLED_SCRIPT"
echo "[1/4] Installed script and config to $INSTALL_DIR."

# 2. Grant passwordless sudo for pmset wake scheduling.
echo "[2/4] Installing passwordless sudo for pmset wake scheduling..."
sudo -v
cat > "$SUDOERS_TMP" <<EOF
$WHOAMI ALL=(root) NOPASSWD: /usr/bin/pmset schedule wake *
EOF
sudo /usr/sbin/visudo -cf "$SUDOERS_TMP" > /dev/null
sudo install -m 440 "$SUDOERS_TMP" "$SUDOERS_FILE"
echo "      Written: $SUDOERS_FILE"

# 3. Schedule the first wake at the next configured calendar time.
echo "[3/4] Scheduling first wake at the next configured time..."
NEXT="$(next_calendar_wake)"
if /usr/bin/pmset -g sched | grep -F "wake at $NEXT by 'pmset'" > /dev/null; then
    echo "[3/4] Wake already scheduled: $NEXT"
else
    sudo /usr/bin/pmset schedule wake "$NEXT"
    echo "[3/4] First wake scheduled: $NEXT"
fi

# 4. Generate and load the launchd plist pointing to the installed script location.
# Use StartCalendarInterval so the job runs at fixed times each day.
cat > "$PLIST_DST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.user.5hrenergy</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$INSTALLED_SCRIPT</string>
    </array>
    <key>StartCalendarInterval</key>
    <array>
$(build_start_calendar_interval)
    </array>
    <key>WorkingDirectory</key>
    <string>/tmp</string>
    <key>RunAtLoad</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$HOME/Library/Logs/5hr_energy_out.log</string>
    <key>StandardErrorPath</key>
    <string>$HOME/Library/Logs/5hr_energy_err.log</string>
</dict>
</plist>
PLIST
# Unload first (ignore error if not loaded)
launchctl unload "$PLIST_DST" 2>/dev/null || true
launchctl load -w "$PLIST_DST"
echo "[4/4] LaunchAgent installed and loaded (StartCalendarInterval=${MACOS_CALENDAR_TIMES})."

echo ""
echo "Done. On macOS, the agent runs at fixed local times: ${MACOS_CALENDAR_TIMES}."
echo "Logs: ~/Library/Logs/5hr_energy.log"
echo ""
echo "To change the macOS schedule, edit MACOS_CALENDAR_TIMES in $CONFIG_FILE and re-run ./setup.sh"
echo "To uninstall, run: ./teardown.sh"
