# IIS Application Pool Recycle Time Configuration Script
# Sets all app pools to recycle at a specific time instead of interval-based recycling
# Time is based on SERVER LOCAL TIME
#
# Manual steps in IIS Manager:
#   1. Set Regular Time Interval to 0
#   2. Add a specific time (e.g., 04:30:00)
#   No app restart needed - takes effect on next recycle
#
# Note: Specific Times is a TimeSpan[] Array - you can set multiple recycle times per day

Import-Module WebAdministration

# Set your desired recycle time here (24h format)
$recycleTime = "04:30:00"

Get-ChildItem IIS:\AppPools | ForEach-Object {
    $pool = $_.Name

    # Disable interval-based recycling (set to 0)
    Set-ItemProperty "IIS:\AppPools\$pool" -Name recycling.periodicRestart.time -Value "00:00:00"

    # Clear existing schedule
    Clear-ItemProperty "IIS:\AppPools\$pool" -Name recycling.periodicRestart.schedule

    # Set specific recycle time
    Set-ItemProperty "IIS:\AppPools\$pool" -Name recycling.periodicRestart.schedule -Value @{value=$recycleTime}

    Write-Host "Updated: $pool"
}

