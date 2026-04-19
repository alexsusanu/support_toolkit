<#
.SYNOPSIS
    IIS Event Log Collector - Exports IIS-related events to EVTX with date range 
#>

# ============================================
# CONFIGURATION
# ============================================
$IISEventSources = @(
    "IIS AspNetCore Module V2",
    "W3SVC-WP",
    "W3SVC",
    "WAS",
    "ASP.NET",
    "ASP.NET 4.0.30319.0",
    ".NET Runtime",
    ".NET Runtime Optimization Service",
    "Application Error",
    "Windows Error Reporting",
    "Microsoft-Windows-IIS-W3SVC-WP",
    "Microsoft-Windows-IIS-W3SVC",
    "Microsoft-Windows-IIS-WMSVC",
    "Microsoft-Windows-IIS-Configuration",
    "Microsoft-Windows-WAS",
    "MSDTC",
    "ASP.NET 2.0.50727.0"
)

# Date options - set ONE to $true
$CollectToday = $false
$CollectLast2Days = $false
$CollectLast7Days = $false
$CollectDateRange = $true

# Date range (only used if $CollectDateRange = $true)
$StartDateStr = "01-FEB-26"
$EndDateStr = "11-FEB-26"

# ============================================
# SCRIPT
# ============================================
$Today = Get-Date

# Determine dates and filename suffix
if ($CollectToday) {
    $StartDate = $Today.Date
    $EndDate = $Today.Date.AddDays(1)
    $FileSuffix = $Today.ToString("yyyy-MM-dd")
    $Description = "Today ($FileSuffix)"
}
elseif ($CollectLast2Days) {
    $StartDate = $Today.Date.AddDays(-1)
    $EndDate = $Today.Date.AddDays(1)
    $FileSuffix = "$($StartDate.ToString('yyyy-MM-dd'))_to_$($Today.ToString('yyyy-MM-dd'))"
    $Description = "Last 2 days"
}
elseif ($CollectLast7Days) {
    $StartDate = $Today.Date.AddDays(-6)
    $EndDate = $Today.Date.AddDays(1)
    $FileSuffix = "$($StartDate.ToString('yyyy-MM-dd'))_to_$($Today.ToString('yyyy-MM-dd'))"
    $Description = "Last 7 days"
}
elseif ($CollectDateRange) {
    $StartDate = [DateTime]::ParseExact($StartDateStr, "dd-MMM-yy", $null)
    $EndDate = ([DateTime]::ParseExact($EndDateStr, "dd-MMM-yy", $null)).AddDays(1)
    $FileSuffix = "$($StartDate.ToString('yyyy-MM-dd'))_to_$($EndDate.AddDays(-1).ToString('yyyy-MM-dd'))"
    $Description = "$StartDateStr to $EndDateStr"
}

$EvtxPath = Join-Path $env:USERPROFILE "Desktop\IIS_Events_$FileSuffix.evtx"
$ZipPath = Join-Path $env:USERPROFILE "Desktop\IIS_Events_$FileSuffix.zip"

Write-Host "`n=== IIS Event Log Collector ===" -ForegroundColor Cyan
Write-Host "Collecting: $Description" -ForegroundColor Green

# Build XPath query
$SourceXPath = ($IISEventSources | ForEach-Object { "Provider[@Name='$_']" }) -join " or "
$StartUtc = $StartDate.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.000Z")
$EndUtc = $EndDate.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.000Z")

$Query = "*[System[($SourceXPath) and TimeCreated[@SystemTime>='$StartUtc' and @SystemTime<='$EndUtc']]]"

Write-Host "Exporting Application log..." -ForegroundColor Gray

# Export to EVTX
wevtutil epl Application $EvtxPath "/q:$Query" /ow:true

if (Test-Path $EvtxPath) {
    Compress-Archive -Path $EvtxPath -DestinationPath $ZipPath -Force
    Remove-Item $EvtxPath -Force

    Write-Host "`nSUCCESS!" -ForegroundColor Green
    Write-Host "Archive: $ZipPath" -ForegroundColor Green
    Write-Host "Size: $([math]::Round((Get-Item $ZipPath).Length / 1KB, 2)) KB" -ForegroundColor Gray
}
else {
    Write-Host "`nNo events found or export failed" -ForegroundColor Red
}

Write-Host "`n=== COMPLETE ===" -ForegroundColor Cyan
