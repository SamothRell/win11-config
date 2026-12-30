[CmdletBinding()]
param(
    [switch]$NoAutoReboot,
    [switch]$AutoReboot
)

if ($NoAutoReboot -and $AutoReboot) {
    throw 'Choisissez -NoAutoReboot ou -AutoReboot, pas les deux.'
}

$isAdministrator = $false
try {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    $isAdministrator = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
} catch { $isAdministrator = $false }
if (-not $isAdministrator) {
    $argumentList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $PSCommandPath + '"'))
    if ($AutoReboot) { $argumentList += '-AutoReboot' } else { $argumentList += '-NoAutoReboot' }
    Write-Host 'Une élévation UAC est requise uniquement pour cette étape de mise à jour.' -ForegroundColor Yellow
    try {
        $child = Start-Process -FilePath 'powershell.exe' -ArgumentList $argumentList -Verb RunAs -Wait -PassThru -ErrorAction Stop
    } catch {
        Write-Warning "Élévation UAC annulée ou impossible : $($_.Exception.Message)"
        $global:LASTEXITCODE = 1
        return
    }
    if ($child.ExitCode -ne 0) { throw "Le processus de mise à jour élevé a échoué (code $($child.ExitCode))." }
    return
}

Write-Host 'Préparation du fournisseur NuGet et du module PSWindowsUpdate...' -ForegroundColor Cyan
Install-PackageProvider -Name NuGet -Force -ErrorAction Stop
Install-Module PSWindowsUpdate -Force -ErrorAction Stop
Import-Module PSWindowsUpdate -ErrorAction Stop
Add-WUServiceManager -MicrosoftUpdate -Confirm:$false -ErrorAction Stop | Out-Null

$updateParameters = @{
    MicrosoftUpdate = $true
    AcceptAll = $true
    Install = $true
}
if ($AutoReboot) {
    Write-Host 'Le redémarrage automatique est autorisé si une mise à jour l’exige.' -ForegroundColor Yellow
    $updateParameters.AutoReboot = $true
} else {
    Write-Host 'Le redémarrage automatique n’est pas autorisé.' -ForegroundColor Cyan
}
Write-Host 'Recherche et installation des mises à jour Windows et Microsoft...' -ForegroundColor Cyan
Get-WindowsUpdate @updateParameters
Write-Host 'Traitement des mises à jour terminé.' -ForegroundColor Green
