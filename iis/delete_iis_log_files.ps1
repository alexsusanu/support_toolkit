# there are three scripts here
# 1st lists only the files to be deleted - doesnt delete yet
# 2nd deletes the files - sends them to recycle bin, it doesnt delete them straigh away, just to recycle bin
# 3rd one combines the two above, lists files first, ask confirmation if to send to recycle bin y/n and performs the deletion

# use the one you are more comfortable with
# you need ADMIN rights in POWERSHELL to do it


# FIRST SCRIPT - LIST FILES TO BE DELETED ONLY

# RUN THIS FIRST
# this will LIST only (not delete) the FILES to be deleted + total size
# make sure you are happy with it and after run the second script

$Path = "C:\inetpub\logs\LogFiles"
$Days = 30
$CutoffDate = (Get-Date).AddDays(-$Days)

$Files = Get-ChildItem -Path $Path -Recurse -File |
Where-Object { $_.LastWriteTime -lt $CutoffDate }

$Files | Select-Object FullName, LastWriteTime,
@{Name="SizeMB";Expression={[math]::Round($_.Length/1MB,2)}} | Format-Table -AutoSize

$TotalSizeMB = [math]::Round(($Files | Measure-Object -Property Length -Sum).Sum / 1MB, 2)
Write-Host "Total Size: $TotalSizeMB MB" -ForegroundColor Green





# SECOND SCRIPT - THIS IS DOING THE DELETE !!!!

# delete log files from F drive older than 30 day
# it deletes FILES only
# saves an audit file on current user Desktop with the file deleted if needed
# this sends the files to RECYCLE BIN
# you need to empty recycle bin after in order to get the disk space back
# more of a precaution rather than deleting them straight away

# use it with ADMIN mode in PowerShell

# Load Microsoft.VisualBasic for Recycle Bin support
Add-Type -AssemblyName Microsoft.VisualBasic

$Path = "C:\inetpub\logs\LogFiles"
$Days = 30
$CutoffDate = (Get-Date).AddDays(-$Days)
$Desktop = [Environment]::GetFolderPath("Desktop")
$LogFile = Join-Path $Desktop "DeletedLogs_$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss').csv"

$DeletedFiles = @()

Get-ChildItem -Path $Path -Recurse -File |
Where-Object { $_.LastWriteTime -lt $CutoffDate } |
ForEach-Object {
    # Send file to Recycle Bin
    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile(
        $_.FullName,
        'OnlyErrorDialogs',
        'SendToRecycleBin'
    )

    # Add to log list
    $DeletedFiles += [PSCustomObject]@{
        FileName      = $_.FullName
        SizeMB        = [math]::Round($_.Length / 1MB, 2)
        LastWriteTime = $_.LastWriteTime
    }
}

# Export log to CSV
$DeletedFiles | Export-Csv -Path $LogFile -NoTypeInformation

Write-Host "Cleanup complete. Log saved to: $LogFile"

# THIRD SCRIPT
# combines both of the above
# first lists the files and after ask for confirmation if to send to recycle bin


$Path = "C:\inetpub\logs\LogFiles"
$Days = 30
$CutoffDate = (Get-Date).AddDays(-$Days)

# Get files older than 30 days
$FilesToDelete = Get-ChildItem -Path $Path -Recurse -File |
Where-Object { $_.LastWriteTime -lt $CutoffDate }

# Show the list of files
Write-Host "`nFiles older than $Days days:`n"
$FilesToDelete | Select-Object FullName, LastWriteTime, @{Name="SizeMB";Expression={[math]::Round($_.Length/1MB,2)}} | Format-Table -AutoSize


# Totals
$TotalBytes = ($FilesToDelete | Measure-Object -Property Length -Sum).Sum
$TotalMB = [math]::Round($TotalBytes / 1MB, 2)
$TotalGB = [math]::Round($TotalBytes / 1GB, 2)

Write-Host "`nTotal size to delete: $TotalMB MB ($TotalGB GB)`n"

# Ask for confirmation
$Confirm = Read-Host "`nDo you want to send these files to Recycle Bin? (Y/N)"
if ($Confirm -eq 'Y') {
    Add-Type -AssemblyName Microsoft.VisualBasic
    foreach ($file in $FilesToDelete) {
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($file.FullName,'OnlyErrorDialogs','SendToRecycleBin')
    }
    Write-Host "`nFiles sent to Recycle Bin."
} else {
    Write-Host "`nNo files were deleted."
}
