Remove-Item 'C:\Users\$env:USERNAME\OneDrive\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1' -Force -ErrorAction SilentlyContinue
New-Item -ItemType SymbolicLink -Path 'C:\Users\$env:USERNAME\OneDrive\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1' -Target 'C:\Users\$env:USERNAME\OneDrive\workspace\support_tools_utilities\Support Tools and Utilities\dotfiles-public\windows\Microsoft.PowerShell_profile.ps1'
Write-Host "Symlink created successfully!"
