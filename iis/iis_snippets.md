# IIS Log Collection - Test Snippets

## Step 1: Get all IIS sites
```powershell
Import-Module WebAdministration
$Sites = Get-Website
foreach ($Site in $Sites) {
    Write-Host "ID: $($Site.Id) | Name: $($Site.Name) | Path: $($Site.physicalPath)"
}
```

## Step 2: Get site path and ID from IIS for ALL sites
```powershell
$Sites = Get-Website | Sort-Object Id
     foreach ($Site in $Sites) {
         $SiteName = $Site.Name
         $SiteId = $Site.Id
         $SitePath = $Site.physicalPath
         Write-Host "Site: $SiteName"
         Write-Host "ID: $SiteId"
         Write-Host "Path: $SitePath"
         Write-Host "---"
}
```

## Step 3: Build paths to check
```powershell
$SitePath = $Site.physicalPath
$SiteId = $Site.Id
$AdditionalLogRoots = @("C:\inetpub")
$PathsToCheck = @()

if (Test-Path $SitePath) {
    $SiteLogsPath = Join-Path $SitePath "logs"
    $PathsToCheck += $SiteLogsPath
}

foreach ($Root in $AdditionalLogRoots) {
    if (Test-Path $Root) {
        $PathsToCheck += Join-Path $Root "logs"
        $PathsToCheck += Join-Path $Root "logs\LogFiles\W3SVC$SiteId"
    }
}

Write-Host "Paths to check:"
$PathsToCheck
```

## Step 3B - ALL SITES
```powershell
$Sites = Get-Website
$AdditionalLogRoots = @("C:\inetpub")

foreach ($Site in $Sites) {
    $SiteName = $Site.Name
    $SiteId = $Site.Id
    $SitePath = $Site.physicalPath
    
    Write-Host "Site: $SiteName (ID: $SiteId)"
    
    $PathsToCheck = @()
    
    if (Test-Path $SitePath) {
        $SiteLogsPath = Join-Path $SitePath "logs"
        $PathsToCheck += $SiteLogsPath
    }
    
    foreach ($Root in $AdditionalLogRoots) {
        if (Test-Path $Root) {
            $PathsToCheck += Join-Path $Root "logs"
            $PathsToCheck += Join-Path $Root "logs\LogFiles\W3SVC$SiteId"
        }
    }
    
    Write-Host "Paths to check:"
    $PathsToCheck
    Write-Host "---"
}
```

## Step 4: Check each path and list log files
```powershell
$Today = Get-Date
$DatesToCollect = -6..0 | ForEach-Object { $Today.AddDays($_) }
$DatePatterns = $DatesToCollect | ForEach-Object { $_.ToString("yyMMdd") }

foreach ($Path in $PathsToCheck) {
    if (Test-Path $Path) {
        Write-Host "Checking: $Path"
        $LogFiles = Get-ChildItem -Path $Path -Filter "*.log" -ErrorAction SilentlyContinue | 
            Where-Object { 
                $FileName = $_.BaseName
                $DatePatterns | ForEach-Object { $FileName -match $_ } | Where-Object { $_ -eq $true }
            }
        Write-Host "Found $($LogFiles.Count) logs"
        $LogFiles | ForEach-Object { Write-Host "  $($_.FullName)" }
    }
}
```

## Step 5: Copy and rename
```powershell
$TempFolder = "C:\Temp\test_logs"
New-Item -ItemType Directory -Path $TempFolder -Force

foreach ($Log in $LogFiles) {
    $NewName = "$($SiteName)_$($Log.Name)"
    $DestPath = Join-Path $TempFolder $NewName
    Copy-Item -Path $Log.FullName -Destination $DestPath -Force
    Write-Host "Copied: $NewName"
}
```

search for errors in inetpub
search error code for today or new date
see associated full on script in search_error_code_today.ps1
the full script saves the output to file
```
Get-ChildItem "C:\inetpub\logs\LogFiles\W3SVC*\u_ex260108.log" |
         Select-String "15:(4[8-9]|5[0-9]|6[0-8])|16:0[0-8]" |
         Where-Object { $_.Line -match " 500 " }
```