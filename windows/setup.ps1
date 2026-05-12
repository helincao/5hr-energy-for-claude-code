# One-time setup: registers 5hr Energy as a Windows Scheduled Task.
# Must be run as Administrator (required for the WakeToRun setting).
# Reads the wake interval from ..\config (INTERVAL_HOURS).

param()

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "Please run this script as Administrator (right-click -> Run as administrator)."
    exit 1
}

$ScriptDir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot   = Split-Path -Parent $ScriptDir
$ConfigFile = Join-Path $RepoRoot "config"
$MainScript = Join-Path $ScriptDir "5hr_energy.ps1"
$TaskName   = "5hrEnergyForClaudeCode"

if (-not (Test-Path $ConfigFile)) {
    Write-Error "Config file not found at $ConfigFile"
    exit 1
}

# Parse INTERVAL_HOURS=<int> out of the shared config file.
$intervalLine = Select-String -Path $ConfigFile -Pattern '^\s*INTERVAL_HOURS\s*=\s*(\d+)' | Select-Object -First 1
if (-not $intervalLine) {
    Write-Error "INTERVAL_HOURS not set (or not a positive integer) in $ConfigFile"
    exit 1
}
$IntervalHours = [int]$intervalLine.Matches[0].Groups[1].Value

Write-Host "=== 5hr Energy for Claude Code - Setup (interval: ${IntervalHours}h) ==="

# Action: run the main PowerShell script
$action = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-NonInteractive -ExecutionPolicy Bypass -File `"$MainScript`""

# Trigger: fire once now, then repeat every INTERVAL_HOURS indefinitely.
# Task Scheduler wakes the PC if it is asleep when the interval elapses.
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date)
$trigger.Repetition.Interval = "PT${IntervalHours}H"   # ISO 8601 duration
$trigger.Repetition.Duration = ""                       # empty = run indefinitely

# Settings: wake the computer to run this task
$settings = New-ScheduledTaskSettingsSet `
    -WakeToRun `
    -ExecutionTimeLimit (New-TimeSpan -Hours 1) `
    -MultipleInstances IgnoreNew

# Principal: run as current user, only when logged on
$principal = New-ScheduledTaskPrincipal `
    -UserId "$env:USERDOMAIN\$env:USERNAME" `
    -LogonType InteractiveToken `
    -RunLevel Highest

Register-ScheduledTask `
    -TaskName  $TaskName `
    -Action    $action `
    -Trigger   $trigger `
    -Settings  $settings `
    -Principal $principal `
    -Force | Out-Null

Write-Host "[1/1] Scheduled task '$TaskName' registered (PT${IntervalHours}H repetition)."
Write-Host ""
Write-Host "Done. The task will run 'claude -p `"say hi`"' every $IntervalHours hours."
Write-Host "Logs: $env:LOCALAPPDATA\5hr_energy\5hr_energy.log"
Write-Host ""
Write-Host "To change the interval, edit $ConfigFile and re-run .\setup.ps1"
Write-Host "To uninstall, run: .\teardown.ps1"
