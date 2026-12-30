[CmdletBinding()]
param()

# Applique les options renseignées dans settings.txt au profil utilisateur courant.
$ErrorActionPreference = 'Stop'
$settingsPath = Join-Path $PSScriptRoot 'settings.txt'
if (-not (Test-Path -LiteralPath $settingsPath -PathType Leaf)) { throw "Fichier requis absent : $settingsPath" }
$registryPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
if (-not (Test-Path -LiteralPath $registryPath)) { New-Item -Path $registryPath -Force | Out-Null }

foreach ($line in Get-Content -LiteralPath $settingsPath) {
    $text = $line.Trim()
    if (-not $text -or $text.StartsWith('#')) { continue }
    $parts = $text -split '=', 2
    if ($parts.Count -ne 2) { Write-Warning "Ligne ignorée : $text"; continue }
    $key = $parts[0].Trim()
    $value = $parts[1].Trim().ToLowerInvariant()
    if ($value -notin @('true', 'false')) { Write-Warning "Valeur attendue true/false : $text"; continue }
    $number = if ($value -eq 'true') { 1 } else { 0 }
    $registryName = switch ($key) {
        'ShowFileExtensions' { 'HideFileExt' }
        'ShowHiddenFiles' { 'Hidden' }
        default { $null }
    }
    if (-not $registryName) { Write-Warning "Clé de réglage inconnue : $key"; continue }
    $registryValue = if ($key -eq 'ShowFileExtensions') { 1 - $number } else { $number }
    if (Get-ItemProperty -Path $registryPath -Name $registryName -ErrorAction SilentlyContinue) {
        Set-ItemProperty -Path $registryPath -Name $registryName -Value $registryValue
    } else {
        New-ItemProperty -Path $registryPath -Name $registryName -PropertyType DWord -Value $registryValue -Force | Out-Null
    }
    if ($key -eq 'ShowFileExtensions') { Write-Host "Extensions de fichiers visibles : $value" }
    else { Write-Host "Fichiers masqués visibles : $value" }
}
Write-Host 'Les réglages utilisateur sont appliqués. Fermez/réouvrez l’Explorateur si l’affichage ne change pas immédiatement.' -ForegroundColor Green
