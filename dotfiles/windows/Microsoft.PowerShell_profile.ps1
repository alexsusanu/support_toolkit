function sqlconn($client, $ip) {
    $creds = wsl cat ~/.oracle_clients | Where-Object { $_ -match "^$client\|" }
    $parts = $creds -split '\|'
    
    # Create dated output folder
    $day = (Get-Date).Day
    $suffix = switch ($day % 10) {
        1 { if ($day -eq 11) { "th" } else { "st" } }
        2 { if ($day -eq 12) { "th" } else { "nd" } }
        3 { if ($day -eq 13) { "th" } else { "rd" } }
        default { "th" }
    }
    $dateFolder = (Get-Date).ToString("dd'$suffix'_MMM_yyyy")
    $workDir = "C:\Users\$env:USERNAME\OneDrive\workspace\troubleshooting\$dateFolder"
    
    if (-not (Test-Path $workDir)) {
        New-Item -ItemType Directory -Path $workDir -Force | Out-Null
    }
    
    # Set SQLPATH for login.sql
    $env:SQLPATH = "C:\Users\$env:USERNAME"
    
    Push-Location $workDir
    & C:\sqlcl\bin\sql.exe "$($parts[1])/$($parts[2])@//${ip}:$($parts[3])/$($parts[4])"
    Pop-Location
}