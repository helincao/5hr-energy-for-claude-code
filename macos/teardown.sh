#!/bin/bash
# Uninstalls the launchd agent, removes sudoers entry, cancels pending wakes,
# and cleans up all installed files and logs for a full fresh-machine reset.

PLIST_DST="$HOME/Library/LaunchAgents/com.user.5hrenergy.plist"
INSTALL_DIR="$HOME/Library/Application Support/5hr-energy"
SUDOERS_FILE="/etc/sudoers.d/5hr_energy_pmset"

echo "=== Teardown ==="

launchctl unload "$PLIST_DST" 2>/dev/null && echo "LaunchAgent unloaded." || true
rm -f "$PLIST_DST" && echo "Plist removed."

rm -rf "$INSTALL_DIR" && echo "Installed script removed."

rm -f "$HOME/Library/Logs/5hr_energy.log" \
      "$HOME/Library/Logs/5hr_energy_out.log" \
      "$HOME/Library/Logs/5hr_energy_err.log" \
  && echo "Logs removed."

sudo rm -f "$SUDOERS_FILE" && echo "Sudoers entry removed."

# Cancel any scheduled wakes from this agent (cancels all user-scheduled wakes)
sudo /usr/bin/pmset schedule cancelall 2>/dev/null && echo "Scheduled wakes cancelled." || true

echo "Done."
