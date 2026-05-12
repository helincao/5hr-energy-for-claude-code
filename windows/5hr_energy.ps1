# Runs `claude -p "say hi"` via Windows Task Scheduler.
# Invoked by the scheduled task "5hrEnergyForClaudeCode" on the interval
# configured in ..\config (INTERVAL_HOURS), set when setup.ps1 was run.

$LogDir = "$env:LOCALAPPDATA\5hr_energy"
$Log    = "$LogDir\5hr_energy.log"

if (-not (Test-Path $LogDir)) {
    New-Item -ItemType Directory -Path $LogDir | Out-Null
}

function Write-Log($msg) {
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $Log -Value "[$ts] $msg"
}

Write-Log "--- wake/tick ---"
Write-Log "Running: claude -p 'say hi'"

$claudeCmd = Get-Command claude -ErrorAction SilentlyContinue
$claudeBin  = if ($claudeCmd) { $claudeCmd.Source } else { "claude" }

$output = & $claudeBin -p "say hi" 2>&1
$output | ForEach-Object { Add-Content -Path $Log -Value "$_" }
Write-Log "Exit code: $LASTEXITCODE"
