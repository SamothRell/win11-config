#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [switch]$NoAutoReboot,
    [switch]$AutoReboot
)

if ($NoAutoReboot -and $AutoReboot) {
    throw 'Choisissez -NoAutoReboot ou -AutoReboot, pas les deux.'
}

Install-PackageProvider -Name NuGet -Force
Install-Module PSWindowsUpdate -Force
Import-Module PSWindowsUpdate
Add-WUServiceManager -MicrosoftUpdate -Confirm:$false

$updateParameters = @{
    MicrosoftUpdate = $true
    AcceptAll = $true
    Install = $true
}
if ($AutoReboot) {
    $updateParameters.AutoReboot = $true
}
Get-WindowsUpdate @updateParameters
