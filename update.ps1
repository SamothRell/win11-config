Install-PackageProvider -Name NuGet -Force
Install-Module PSWindowsUpdate -Force
Import-Module PSWindowsUpdate
Add-WUServiceManager -MicrosoftUpdate -Confirm:$false
Get-WindowsUpdate -MicrosoftUpdate -AcceptAll -Install -AutoReboot
