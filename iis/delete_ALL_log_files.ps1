<#
    .SYNOPSIS
        Application + IIS Log Analyzer - Lists old logs and optionally moves to Recycle Bin
    #>
    # - Files go to Recycle Bin instead of permanent deletion
    # - Updated all messaging to say "Recycle Bin" instead of "Delete"
    # - Files can be restored from Recycle Bin if needed
    # ============================================
    # CONFIGURATION SECTION
    # ============================================
    $Days = 30  # Files older than this many days
    $IISLogRoot = "C:\inetpub\logs\LogFiles"

    # ============================================
    # SCRIPT START
    # ============================================

    Import-Module WebAdministration -ErrorAction Stop

    $CutoffDate = (Get-Date).AddDays(-$Days)
    $DateSuffix = (Get-Date).ToString("yyyy-MM-dd")
    Write-Host "`n=== Searching for logs older than $Days days (before $($CutoffDate.ToString('yyyy-MM-dd'))) ===" -ForegroundColor Cyan

    $Sites = Get-Website
    $AllOldLogs = @()

    # ============================================
    # 1. CHECK APPLICATION LOGS
    # ============================================
    Write-Host "`n=== Checking Application Logs ===" -ForegroundColor Cyan

    foreach ($Site in $Sites) {
        $SiteName = $Site.Name
        $SitePath = $Site.physicalPath

        Write-Host "`nProcessing: $SiteName" -ForegroundColor Yellow
        Write-Host "  Site Path: $SitePath" -ForegroundColor Gray

        # Search for logs folder under site's physical path (first level only)
        if (Test-Path $SitePath) {
            $LogFolder = Get-ChildItem -Path $SitePath -Directory -Filter "logs" -Depth 0 -ErrorAction SilentlyContinue | Select-Object -First 1

            if ($LogFolder) {
                Write-Host "  Found logs folder: $($LogFolder.FullName)" -ForegroundColor Gray

                # Get old files recursively from logs folder
                $OldFiles = Get-ChildItem -Path $LogFolder.FullName -Recurse -File -ErrorAction SilentlyContinue |
                    Where-Object { $_.LastWriteTime -lt $CutoffDate }

                if ($OldFiles) {
                    Write-Host "  Old log files: $($OldFiles.Count)" -ForegroundColor Green

                    # Add site name and type to each file object for tracking
                    $OldFiles | ForEach-Object {
                        Add-Member -InputObject $_ -NotePropertyName "SiteName" -NotePropertyValue $SiteName -Force
                        Add-Member -InputObject $_ -NotePropertyName "LogType" -NotePropertyValue "Application" -Force
                    }

                    $AllOldLogs += $OldFiles
                }
                else {
                    Write-Host "  No old log files found" -ForegroundColor Gray
                }
            }
            else {
                Write-Host "  No logs folder found at first level" -ForegroundColor Gray
            }
        }
    }

    # ============================================
    # 2. CHECK IIS LOGS
    # ============================================
    Write-Host "`n=== Checking IIS Logs ===" -ForegroundColor Cyan

    if (Test-Path $IISLogRoot) {
        Write-Host "IIS Log Root: $IISLogRoot" -ForegroundColor Gray

        $IISLogs = Get-ChildItem -Path $IISLogRoot -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $CutoffDate }

        if ($IISLogs) {
            Write-Host "  Old IIS log files: $($IISLogs.Count)" -ForegroundColor Green

            # Add tracking info to IIS logs
            $IISLogs | ForEach-Object {
                Add-Member -InputObject $_ -NotePropertyName "SiteName" -NotePropertyValue "IIS" -Force
                Add-Member -InputObject $_ -NotePropertyName "LogType" -NotePropertyValue "IIS" -Force
            }

            $AllOldLogs += $IISLogs
        }
        else {
            Write-Host "  No old IIS log files found" -ForegroundColor Gray
        }
    }
    else {
        Write-Host "  IIS log path not found: $IISLogRoot" -ForegroundColor Red
    }

    # ============================================
    # DISPLAY RESULTS
    # ============================================
    Write-Host "`n=== RESULTS ===" -ForegroundColor Cyan

    if ($AllOldLogs.Count -gt 0) {
        # Display files grouped by type
        $AllOldLogs |
            Select-Object LogType, SiteName, FullName, LastWriteTime, @{Name="SizeMB";Expression={[math]::Round($_.Length/1MB,2)}} |
            Sort-Object LogType, SiteName, FullName |
            Format-Table -AutoSize |
            Out-Host

        # Calculate totals
        $TotalSizeMB = [math]::Round(($AllOldLogs | Measure-Object -Property Length -Sum).Sum / 1MB, 2)
        $TotalSizeGB = [math]::Round($TotalSizeMB / 1024, 2)

        Write-Host "`n=== SUMMARY ===" -ForegroundColor Green
        Write-Host "Total Files: $($AllOldLogs.Count)" -ForegroundColor Yellow
        Write-Host "Total Size: $TotalSizeMB MB ($TotalSizeGB GB)" -ForegroundColor Yellow

        # Summary by log type
        Write-Host "`nBreakdown by Log Type:" -ForegroundColor Cyan
        $AllOldLogs | Group-Object LogType | ForEach-Object {
            $TypeSize = [math]::Round(($_.Group | Measure-Object -Property Length -Sum).Sum / 1MB, 2)
            Write-Host "  $($_.Name): $($_.Count) files, $TypeSize MB" -ForegroundColor Gray
        }

        # Summary by site
        Write-Host "`nBreakdown by Site:" -ForegroundColor Cyan
        $AllOldLogs | Group-Object SiteName | ForEach-Object {
            $SiteSize = [math]::Round(($_.Group | Measure-Object -Property Length -Sum).Sum / 1MB, 2)
            Write-Host "  $($_.Name): $($_.Count) files, $SiteSize MB" -ForegroundColor Gray
        }

        # Ask for confirmation
        Write-Host "`n=== RECYCLE BIN CONFIRMATION ===" -ForegroundColor Yellow
        $Confirmation = Read-Host "Do you want to move these $($AllOldLogs.Count) files to Recycle Bin? (Y/N)"

        if ($Confirmation -eq 'Y' -or $Confirmation -eq 'y') {
            Write-Host "`nMoving files to Recycle Bin..." -ForegroundColor Yellow

            # Load COM object for Recycle Bin
            Add-Type -AssemblyName Microsoft.VisualBasic

            $RecycledFiles = @()
            $FailedFiles = @()

            foreach ($File in $AllOldLogs) {
                try {
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($File.FullName, 'OnlyErrorDialogs', 'SendToRecycleBin')
                    $RecycledFiles += $File.FullName
                    Write-Host "  Recycled: $($File.FullName)" -ForegroundColor Gray
                }
                catch {
                    $FailedFiles += "$($File.FullName) - Error: $($_.Exception.Message)"
                    Write-Host "  FAILED: $($File.FullName)" -ForegroundColor Red
                }
            }

            # Save recycled files list to desktop
            $OutputFile = Join-Path $env:USERPROFILE "Desktop\${DateSuffix}_logs_file_deleted.txt"

            "=== LOG FILES MOVED TO RECYCLE BIN ON $DateSuffix ===" | Out-File -FilePath $OutputFile -Encoding UTF8
            "" | Out-File -FilePath $OutputFile -Append
            "Total Files Recycled: $($RecycledFiles.Count)" | Out-File -FilePath $OutputFile -Append
            "Total Size: $TotalSizeMB MB ($TotalSizeGB GB)" | Out-File -FilePath $OutputFile -Append
            "" | Out-File -FilePath $OutputFile -Append
            "=== RECYCLED FILES ===" | Out-File -FilePath $OutputFile -Append
            $RecycledFiles | Out-File -FilePath $OutputFile -Append

            if ($FailedFiles.Count -gt 0) {
                "" | Out-File -FilePath $OutputFile -Append
                "=== FAILED TO RECYCLE ===" | Out-File -FilePath $OutputFile -Append
                $FailedFiles | Out-File -FilePath $OutputFile -Append
            }

            Write-Host "`n=== RECYCLE COMPLETE ===" -ForegroundColor Green
            Write-Host "Successfully moved to Recycle Bin: $($RecycledFiles.Count) files" -ForegroundColor Green
            if ($FailedFiles.Count -gt 0) {
                Write-Host "Failed to recycle: $($FailedFiles.Count) files" -ForegroundColor Red
            }
            Write-Host "Log saved to: $OutputFile" -ForegroundColor Cyan
        }
        else {
            Write-Host "`nRecycle cancelled by user" -ForegroundColor Yellow
        }
    }
    else {
        Write-Host "No old log files found" -ForegroundColor Red
    }

    Write-Host "`n=== COMPLETE ===" -ForegroundColor Cyan
