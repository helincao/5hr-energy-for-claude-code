#!/bin/bash
# One-time setup: installs the launchd agent and grants passwordless sudo for pmset.
# Reads the wake interval from ../config (INTERVAL_HOURS).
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
: "${INTERVAL_HOURS:?INTERVAL_HOURS not set in $CONFIG_FILE}"
INTERVAL_SECONDS=$((INTERVAL_HOURS * 3600))

PLIST_DST="$HOME/Library/LaunchAgents/com.user.5hrenergy.plist"
# Install the script to ~/Library so launchd can read it without TCC restrictions.
# launchd agents cannot read files in ~/Documents/~/Desktop/~/Downloads — macOS TCC
# (Transparency, Consent, and Control) blocks access with EPERM for those locations.
INSTALL_DIR="$HOME/Library/Application Support/5hr-energy"
INSTALLED_SCRIPT="$INSTALL_DIR/5hr_energy.sh"
INSTALLED_CONFIG="$INSTALL_DIR/config"
SUDOERS_FILE="/etc/sudoers.d/5hr_energy_pmset"
WHOAMI="$(whoami)"

echo "=== 5hr Energy for Claude Code — Setup (interval: ${INTERVAL_HOURS}h) ==="

# 1. Install the script + config to ~/Library (TCC-safe) and make script executable.
mkdir -p "$INSTALL_DIR"
cp "$SCRIPT_DIR/5hr_energy.sh" "$INSTALLED_SCRIPT"
cp "$CONFIG_FILE" "$INSTALLED_CONFIG"
xattr -d com.apple.quarantine "$INSTALLED_SCRIPT" 2>/dev/null || true
xattr -d com.apple.quarantine "$INSTALLED_CONFIG" 2>/dev/null || true
chmod +x "$INSTALLED_SCRIPT"
echo "[1/4] Installed script and config to $INSTALL_DIR."

# 2. Generate and load the launchd plist pointing to the installed script location.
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
    <key>StartInterval</key>
    <integer>$INTERVAL_SECONDS</integer>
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
echo "[2/4] LaunchAgent installed and loaded (StartInterval=${INTERVAL_SECONDS}s)."

# 3. Grant passwordless sudo for pmset (required for sleep-wake scheduling)
echo "[3/4] Adding sudoers entry so pmset can run without a password..."
echo "$WHOAMI ALL=(ALL) NOPASSWD: /usr/bin/pmset schedule wake *" \
    | sudo tee "$SUDOERS_FILE" > /dev/null
sudo chmod 440 "$SUDOERS_FILE"
echo "      Written: $SUDOERS_FILE"

# 4. Schedule the first wake INTERVAL_HOURS from now
NEXT=$(date -v+"${INTERVAL_HOURS}"H "+%m/%d/%Y %H:%M:%S")
sudo /usr/bin/pmset schedule wake "$NEXT"
echo "[4/4] First wake scheduled: $NEXT"

echo ""
echo "Done. The agent will run 'claude -p \"say hi\"' every ${INTERVAL_HOURS} hours."
echo "Logs: ~/Library/Logs/5hr_energy.log"
echo ""
echo "To change the interval, edit $CONFIG_FILE and re-run ./setup.sh"
echo "To uninstall, run: ./teardown.sh"
