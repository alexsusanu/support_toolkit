# Standalone Windows Update Script - Run as Administrator
# Add to Task Scheduler yourself with: powershell.exe -ExecutionPolicy Bypass -File "path\to\this\script.ps1"

if (!(Get-Module -ListAvailable -Name PSWindowsUpdate)) {
    Install-Module PSWindowsUpdate -Force -Confirm:$false
}

Import-Module PSWindowsUpdate
Get-WindowsUpdate -AcceptAll -Install -AutoReboot

