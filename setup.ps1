#Requires -RunAsAdministrator
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoUrl = 'https://raw.githubusercontent.com/SamothRell/win11-config/main'
$repoTarget = Join-Path $HOME 'win11-config'
$assetPaths = @(
    'setup.ps1', 'bootstrap.ps1', 'apps.ps1', 'apps.txt', 'update.ps1',
    'ssh/config', 'ssh/id_rsa.pub'
)

function Test-RepoFiles {
    param([string]$Root)
    foreach ($relativePath in @('bootstrap.ps1', 'apps.ps1', 'apps.txt', 'update.ps1', 'ssh/config', 'ssh/id_rsa.pub')) {
        if (-not (Test-Path -LiteralPath (Join-Path $Root $relativePath) -PathType Leaf)) { return $false }
    }
    return $true
}

function Get-SetupRoot {
    if (Test-RepoFiles -Root $PSScriptRoot) { return $PSScriptRoot }
    if (Test-RepoFiles -Root $repoTarget) { return $repoTarget }
    return $null
}

function Get-RepoFiles {
    if (-not (Test-Path -LiteralPath $repoTarget -PathType Container)) {
        New-Item -ItemType Directory -Path $repoTarget -Force | Out-Null
    }
    foreach ($relativePath in $assetPaths) {
        $destination = Join-Path $repoTarget ($relativePath -replace '/', [IO.Path]::DirectorySeparatorChar)
        $parent = Split-Path -Parent $destination
        if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        $url = "$repoUrl/$relativePath"
        Write-Host "Téléchargement : $relativePath"
        Invoke-WebRequest -Uri $url -OutFile $destination -UseBasicParsing
    }
    if (-not (Test-RepoFiles -Root $repoTarget)) {
        throw "Les fichiers requis n'ont pas tous été téléchargés dans $repoTarget."
    }
    Write-Host "Fichiers téléchargés dans $repoTarget" -ForegroundColor Green
}

function Invoke-LocalScript {
    param([Parameter(Mandatory = $true)][string]$Name, [string[]]$Arguments = @())
    $path = Join-Path $script:setupRoot $Name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Fichier absent : $path" }
    Write-Host "`n--- Exécution de $Name ---" -ForegroundColor Cyan
    $global:LASTEXITCODE = 0
    & $path @Arguments
    if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) {
        throw "$Name s'est terminé avec le code $LASTEXITCODE."
    }
}

function Invoke-SshSetup {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) { $winget = Get-Command winget -ErrorAction SilentlyContinue }
    if (-not $winget) { throw "winget est introuvable. Installez ou mettez à jour « App Installer », puis relancez." }

    Write-Host 'Installation de Bitwarden (aucun identifiant ou secret ne sera demandé par ce script).'
    & $winget.Source install -e --id Bitwarden.Bitwarden --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { throw "L'installation de Bitwarden a échoué (code $LASTEXITCODE)." }

    Write-Host ''
    Write-Host 'Ouvrez Bitwarden, connectez-vous à votre coffre, puis appuyez sur Entrée.' -ForegroundColor Yellow
    Read-Host | Out-Null

    $agent = Get-Service -Name ssh-agent -ErrorAction SilentlyContinue
    if ($agent) {
        if ($agent.Status -ne 'Stopped') { Stop-Service -Name ssh-agent -Force -ErrorAction Stop }
        Set-Service -Name ssh-agent -StartupType Disabled
    } else {
        Write-Warning 'Service ssh-agent absent ; aucune modification du service effectuée.'
    }

    $sshSource = Join-Path $script:setupRoot 'ssh'
    foreach ($file in @('config', 'id_rsa.pub')) {
        if (-not (Test-Path -LiteralPath (Join-Path $sshSource $file) -PathType Leaf)) {
            throw "Fichier SSH public/configuration absent : $(Join-Path $sshSource $file)"
        }
    }
    $userHome = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
    $sshDirectory = Join-Path $userHome '.ssh'
    New-Item -ItemType Directory -Path $sshDirectory -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $sshSource 'config') -Destination $sshDirectory -Force
    Copy-Item -LiteralPath (Join-Path $sshSource 'id_rsa.pub') -Destination $sshDirectory -Force

    Write-Host "Configuration SSH copiée. Dans Bitwarden, activez manuellement l’agent SSH ; gardez Bitwarden ouvert et déverrouillé." -ForegroundColor Green
}

function Invoke-Updates {
    Write-Host 'Autoriser le redémarrage automatique si une mise à jour le demande ?'
    $answer = Read-Host '[o/N]'
    if ($answer -match '^(o|oui|y|yes)$') {
        Invoke-LocalScript -Name 'update.ps1' -Arguments @('-AutoReboot')
    } else {
        Invoke-LocalScript -Name 'update.ps1' -Arguments @('-NoAutoReboot')
    }
}

$script:setupRoot = Get-SetupRoot
if (-not $script:setupRoot) {
    Write-Warning "Dépôt local introuvable ou incomplet. Le téléchargement placera les scripts dans $repoTarget."
}

while ($true) {
    Write-Host ''
    Write-Host '=== Configuration Windows 11 ===' -ForegroundColor Cyan
    Write-Host '1. Installer / traiter les logiciels (apps.ps1)'
    Write-Host '2. Configurer SSH et Bitwarden'
    Write-Host '3. Installer les mises à jour Windows et pilotes'
    Write-Host '4. Tout faire'
    Write-Host '5. Télécharger / actualiser les fichiers depuis GitHub'
    Write-Host '0. Quitter'
    $choice = Read-Host 'Votre choix'

    try {
        switch ($choice) {
            '1' {
                if (-not $script:setupRoot) { throw "Dépôt absent : choisissez l’option 5." }
                Invoke-LocalScript -Name 'apps.ps1'
            }
            '2' {
                if (-not $script:setupRoot) { throw "Dépôt absent : choisissez l’option 5." }
                Invoke-SshSetup
            }
            '3' {
                if (-not $script:setupRoot) { throw "Dépôt absent : choisissez l’option 5." }
                Invoke-Updates
            }
            '4' {
                if (-not $script:setupRoot) { throw "Dépôt absent : choisissez l’option 5." }
                Invoke-LocalScript -Name 'apps.ps1'
                Invoke-SshSetup
                Invoke-Updates
            }
            '5' {
                Get-RepoFiles
                $script:setupRoot = $repoTarget
            }
            '0' { return }
            default { Write-Warning 'Choix non reconnu.' }
        }
    } catch {
        Write-Host "Erreur : $_" -ForegroundColor Red
    }
}
