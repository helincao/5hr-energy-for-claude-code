# 5hr Energy for Claude Code — Windows

## How it works

- **Task Scheduler** schedules the job every 5 hours. If the PC was asleep when the interval elapsed, the job runs as soon as it wakes.
- **WakeToRun** is enabled on the task so Windows wakes the PC from sleep on its own to run it — no separate wake-scheduling step needed (unlike the macOS `pmset` approach).

## Requirements

- Windows 10 or 11
- PowerShell 5.1+ (built into Windows)
- [Claude Code](https://claude.ai/code) CLI installed (`claude` available in your PATH)

## Install

All scripts live in the `windows/` directory at the project root. Run PowerShell **as Administrator** for setup and teardown.

```powershell
cd windows
.\setup.ps1
```

`setup.ps1` will:
1. Register a scheduled task (`5hrEnergyForClaudeCode`) firing every 5 hours
2. Enable **WakeToRun** so the PC wakes from sleep automatically
3. Run the task immediately for the first time

## Change the interval

Edit `INTERVAL_HOURS` in the root `config` file, then re-run setup (as
Administrator):

```powershell
cd windows
.\setup.ps1
```

`setup.ps1` re-reads `..\config` and re-registers the task with the new
`PT<H>H` repetition interval.

## Verify

```powershell
# Check the task is registered
Get-ScheduledTask -TaskName "5hrEnergyForClaudeCode"

# View the log
Get-Content "$env:LOCALAPPDATA\5hr_energy\5hr_energy.log" -Tail 20
```

## Uninstall

```powershell
cd windows
.\teardown.ps1
```

This removes the scheduled task. The log file at `%LOCALAPPDATA%\5hr_energy\` is left in place.

## Files

```
config             # Repo-root shared config (INTERVAL_HOURS)
windows/
  5hr_energy.ps1   # Main script — runs claude and logs output
  setup.ps1        # One-time install (run as Administrator); reads ..\config
  teardown.ps1     # Uninstall
```
