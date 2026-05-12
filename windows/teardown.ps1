# Uninstalls the 5hr Energy scheduled task.

$TaskName = "5hrEnergyForClaudeCode"

Write-Host "=== Teardown ==="

if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    Write-Host "Scheduled task '$TaskName' removed."
} else {
    Write-Host "Task '$TaskName' not found (already removed?)."
}

Write-Host "Done."
