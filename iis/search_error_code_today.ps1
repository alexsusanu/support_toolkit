param(
    [string]$ErrorCode = "500",
    [string]$Date = ""
)

# Default to today if no date provided
if ($Date -eq "") {
    $Date = (Get-Date).ToString("yyMMdd")
} else {
    # Convert user input like "2026-01-08" to "260108"
    try {
        $parsedDate = [DateTime]::ParseExact($Date, "yyyy-MM-dd", $null)
        $Date = $parsedDate.ToString("yyMMdd")
    } catch {
        Write-Host "Invalid date format. Use yyyy-MM-dd (e.g., 2026-01-08)" -ForegroundColor Red
        exit
    }
}

$LogFile = "u_ex$Date.log"

Write-Host "Searching for HTTP $ErrorCode in $LogFile across all W3SVC* folders..." -ForegroundColor Cyan

$Results = Get-ChildItem "C:\inetpub\logs\LogFiles\W3SVC*\$LogFile" -ErrorAction SilentlyContinue | 
    Select-String " $ErrorCode " | 
    Select-Object Filename, LineNumber, Line

$Results | Format-Table -AutoSize

Write-Host "`nSearch complete. Found $($Results.Count) matches." -ForegroundColor Green

if ($Results.Count -gt 0) {
    $Save = Read-Host "`nSave results to file? (y/n)"
    if ($Save -eq "y") {
        $OutputFile = "$env:USERPROFILE\Desktop\IIS_${ErrorCode}_${Date}.txt"
        $Results | Out-File -FilePath $OutputFile -Encoding UTF8
        Write-Host "Saved to: $OutputFile" -ForegroundColor Green
    }
}

