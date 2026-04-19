Import-Module WebAdministration

   $recycleTime = "03:00:00"

   Get-ChildItem IIS:\AppPools | ForEach-Object {
       $poolName = $_.Name

       # Clear existing scheduled recycle times
       Clear-ItemProperty "IIS:\AppPools\$poolName" -Name Recycling.periodicRestart.schedule

       # Set recycle at 3 AM
       New-ItemProperty "IIS:\AppPools\$poolName" -Name Recycling.periodicRestart.schedule -Value @{value =
  $recycleTime}

       # Disable the default 29-hour periodic restart since we're using a fixed time
       Set-ItemProperty "IIS:\AppPools\$poolName" -Name Recycling.periodicRestart.time -Value "00:00:00"

       Write-Host "Set '$poolName' to recycle at $recycleTime" -ForegroundColor Green
   }
