---
name: hydrate-cc-with-5hr-energy
description: Set up, verify, or remove the 5hr Energy for Claude Code keep-alive system. Use this skill whenever the user wants to install, configure, check, or uninstall the scheduled Claude keep-alive agent — including questions like "how do I get this running", "set it up for me", "is it working", or "how do I remove it". Handles both macOS and Windows.
---

# 5hr Energy for Claude Code

This skill walks through installing, verifying, and uninstalling the 5hr Energy system — a scheduled agent that runs `claude -p "say hi"` every 5 hours and wakes the machine from sleep to do it.

## Step 1: Detect the OS

Run the following to determine which platform you're on:

```bash
uname -s 2>/dev/null || echo "Windows"
```

- Output starts with `Darwin` → **macOS**. Read `references/macos.md` and follow the steps there.
- Output is `Windows` or the command errors → **Windows**. Read `references/windows.md` and follow the steps there.

---

## Step 2: Clone the repo (all platforms)

```bash
git clone <repo-url>
cd 5hr-energy-for-claude-code
```

Then continue in the OS-specific reference file.

---

## Configuring the interval (all platforms)

The wake interval is defined once in `config` at the repo root:

```
INTERVAL_HOURS=5
```

Both `macos/setup.sh` and `windows/setup.ps1` read this value at install time
and bake it into the platform-specific scheduler (launchd `StartInterval` /
Task Scheduler `PT<H>H` repetition). To change the cadence, edit `config` and
re-run the OS-specific setup script — see the reference file for the exact
re-run command. There is no need to touch any other file.

`INTERVAL_HOURS` must be a positive integer (hours).

---

## Troubleshooting tips

- **`claude` not found**: Verify `claude` is in PATH. Run `which claude` (macOS) or `where claude` (Windows). If missing, install Claude Code first.
- **macOS: pmset permission denied**: The sudoers entry may not have been written. Re-run `setup.sh` or add it manually: `echo "$(whoami) ALL=(ALL) NOPASSWD: /usr/bin/pmset schedule wake *" | sudo tee /etc/sudoers.d/5hr_energy_pmset && sudo chmod 440 /etc/sudoers.d/5hr_energy_pmset`
- **macOS: agent not in launchctl list**: Try `launchctl load -w ~/Library/LaunchAgents/com.user.5hrenergy.plist` manually.
- **macOS: agent loaded but never ran (`5hr_energy.log` missing, `5hr_energy_err.log` has "Operation not permitted")**: macOS quarantine blocked the script on first RunAtLoad. Re-run `./setup.sh` — it now strips the quarantine attribute before loading the plist.
- **Windows: WakeToRun blocked**: Some machines have BIOS/firmware power settings that override Windows wake timers. Check your BIOS power management settings.
