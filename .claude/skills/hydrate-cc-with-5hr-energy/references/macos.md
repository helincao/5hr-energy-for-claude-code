# 5hr Energy for Claude Code — macOS

## How it works

- **launchd** schedules the job every 5 hours. If the Mac was asleep when the interval elapsed, the job runs as soon as it wakes.
- **pmset** is called at the end of each run to schedule a hardware wake 5 hours later, so the Mac wakes on its own even from deep sleep.

## Requirements

- macOS
- [Claude Code](https://claude.ai/code) CLI installed (`claude` available in your PATH)

## Install

All scripts live in the `macos/` directory at the project root.

```bash
cd macos
./setup.sh
```

`setup.sh` will:
1. Make `5hr_energy.sh` executable
2. Install and load the launchd agent (`com.user.5hrenergy`)
3. Add a passwordless-sudo sudoers entry for `pmset`
4. Schedule the first wake 5 hours from now

The user will be prompted for their password once (for the `sudo` steps).

## Change the interval

Edit `INTERVAL_HOURS` in the root `config` file, then re-run setup:

```bash
cd macos
./setup.sh
```

`setup.sh` re-reads `../config`, regenerates the plist with the new
`StartInterval` (`INTERVAL_HOURS * 3600` seconds), reloads the launchd agent,
and re-installs `config` alongside `5hr_energy.sh` so the next pmset wake also
uses the new value.

## Verify

```bash
# Check the launchd agent is loaded
launchctl list | grep 5hrenergy

# Tail the log to see the last run
tail -20 ~/Library/Logs/5hr_energy.log

# See any pending scheduled wakes
pmset -g sched
```

If `launchctl list` returns a line with the agent label, it's running. The log shows timestamped entries for each tick.

**Log files note:** The script writes to `~/Library/Logs/5hr_energy.log`. launchd also captures raw stdout/stderr to `5hr_energy_out.log` / `5hr_energy_err.log`. If `5hr_energy.log` is missing but `5hr_energy_err.log` contains `Operation not permitted`, the script was blocked by macOS quarantine on first RunAtLoad — re-run `./setup.sh` to clear it.

## Uninstall

```bash
cd macos
./teardown.sh
```

This unloads the launchd agent, removes the plist, removes the sudoers entry, and cancels any pending pmset wake events.

## Files

```
config                       # Repo-root shared config (INTERVAL_HOURS)
macos/
  5hr_energy.sh              # Main script — runs claude, schedules next wake
  com.user.5hrenergy.plist   # launchd agent definition (reference only)
  setup.sh                   # One-time install; reads ../config
  teardown.sh                # Uninstall
```
