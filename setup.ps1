[CmdletBinding()]
param()

# Menu interactif local, compatible Windows PowerShell 5.1.
$ErrorActionPreference = 'Stop'
$script:Root = $PSScriptRoot

function Invoke-Action {
    param([string]$Name, [scriptblock]$Action)
    Write-Host "`n=== $Name ===" -ForegroundColor Cyan
    try {
        & $Action
        Write-Host "Action terminée : $Name" -ForegroundColor Green
    }
    catch {
        Write-Host "Erreur pendant « $Name » : $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Invoke-LocalScript {
    param([Parameter(Mandatory = $true)][string]$Name, [hashtable]$Parameters = @{})
    $path = Join-Path $script:Root $Name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Script introuvable : $path" }
    $global:LASTEXITCODE = 0
    & $path @Parameters
    if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) { throw "$Name s'est terminé avec le code $LASTEXITCODE." }
}

function Invoke-Apps {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) { $winget = Get-Command winget -ErrorAction SilentlyContinue }
    if (-not $winget) { throw 'winget est introuvable. Installez ou mettez à jour App Installer, puis réessayez.' }
    Invoke-LocalScript -Name 'apps.ps1'
}

function Invoke-SshSetup {
    $sshDir = Join-Path $env:USERPROFILE '.ssh'
    New-Item -ItemType Directory -Path $sshDir -Force | Out-Null
    foreach ($name in @('config', 'id_rsa.pub')) {
        $source = Join-Path (Join-Path $script:Root 'ssh') $name
        if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Fichier absent : $source" }
        $destination = Join-Path $sshDir $name
        $identical = $false
        if (Test-Path -LiteralPath $destination -PathType Leaf) {
            $identical = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
            if (-not $identical) {
                $backup = "$destination.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')-$([guid]::NewGuid().ToString('N').Substring(0,8))"
                Copy-Item -LiteralPath $destination -Destination $backup -ErrorAction Stop
                Write-Host "Sauvegarde du fichier existant : $backup" -ForegroundColor Yellow
            }
        }
        if (-not $identical) { Copy-Item -LiteralPath $source -Destination $destination -Force -ErrorAction Stop }
    }

    # Keep the file-copy work in the current user's context. Only the service change may elevate.
    $agent = Get-Service -Name 'ssh-agent' -ErrorAction SilentlyContinue
    if ($agent) {
        $serviceInfo = Get-CimInstance -ClassName Win32_Service -Filter "Name='ssh-agent'" -ErrorAction SilentlyContinue
        $alreadyDisabled = $agent.Status -eq 'Stopped' -and $serviceInfo -and $serviceInfo.StartMode -eq 'Disabled'
        if (-not $alreadyDisabled) {
            $serviceScript = @'
$ErrorActionPreference = 'Stop'
$agent = Get-Service -Name 'ssh-agent' -ErrorAction SilentlyContinue
if (-not $agent) { exit 0 }
if ($agent.Status -ne 'Stopped') { Stop-Service -Name 'ssh-agent' -Force -ErrorAction Stop }
$info = Get-CimInstance -ClassName Win32_Service -Filter "Name='ssh-agent'" -ErrorAction Stop
if ($info.StartMode -ne 'Disabled') { Set-Service -Name 'ssh-agent' -StartupType Disabled -ErrorAction Stop }
exit 0
'@
            $encodedCommand = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($serviceScript))
            $isAdministrator = $false
            try {
                $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
                $principal = New-Object Security.Principal.WindowsPrincipal($identity)
                $isAdministrator = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
            } catch { $isAdministrator = $false }
            if ($isAdministrator) {
                & "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -EncodedCommand $encodedCommand
                if ($LASTEXITCODE -ne 0) { throw "La désactivation de ssh-agent a échoué (code $LASTEXITCODE)." }
            } else {
                try {
                    $child = Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-EncodedCommand', $encodedCommand) -Verb RunAs -Wait -PassThru -ErrorAction Stop
                } catch {
                    $nativeError = $_.Exception.NativeErrorCode
                    if ($nativeError -eq 1223 -or $_.Exception.HResult -eq -2147023673) {
                        Write-Warning "Élévation UAC refusée pour désactiver ssh-agent : $($_.Exception.Message)"
                        $child = $null
                    } else { throw }
                }
                if ($child -and $child.ExitCode -ne 0) { throw "La désactivation élevée de ssh-agent a échoué (code $($child.ExitCode))." }
            }
        }
    }
    Write-Host "Configuration SSH copiée vers $sshDir. Les fichiers précédents non identiques sont sauvegardés; aucune clé privée n'est copiée." -ForegroundColor Green
}

function Invoke-Updates {
    $answer = (Read-Host 'Autoriser le redémarrage automatique si requis ? (o/N)').Trim().ToLowerInvariant()
    if ($answer -in @('o', 'oui')) { Invoke-LocalScript -Name 'update.ps1' -Parameters @{ AutoReboot = $true } }
    else { Invoke-LocalScript -Name 'update.ps1' -Parameters @{ NoAutoReboot = $true } }
}

function Show-Menu {
    Write-Host ''
    Write-Host '=== Configuration de Windows 11 ===' -ForegroundColor Cyan
    Write-Host '1) Installer / supprimer les logiciels (apps.txt)'
    Write-Host '2) Appliquer les réglages Windows (settings.txt)'
    Write-Host '3) Copier la configuration SSH et désactiver ssh-agent'
    Write-Host '4) Installer les mises à jour Windows'
    Write-Host '5) Tout exécuter'
    Write-Host '0) Quitter'
}

while ($true) {
    Show-Menu
    $choice = (Read-Host 'Votre choix').Trim()
    switch ($choice) {
        '1' { Invoke-Action 'Logiciels' { Invoke-Apps } }
        '2' { Invoke-Action 'Réglages Windows' { Invoke-LocalScript -Name 'settings.ps1' } }
        '3' { Invoke-Action 'Configuration SSH' { Invoke-SshSetup } }
        '4' { Invoke-Action 'Mises à jour Windows' { Invoke-Updates } }
        '5' {
            Invoke-Action 'Logiciels' { Invoke-Apps }
            Invoke-Action 'Réglages Windows' { Invoke-LocalScript -Name 'settings.ps1' }
            Invoke-Action 'Configuration SSH' { Invoke-SshSetup }
            Invoke-Action 'Mises à jour Windows' { Invoke-Updates }
        }
        '0' { Write-Host 'Au revoir.'; break }
        default { Write-Host 'Choix invalide. Entrez 0, 1, 2, 3, 4 ou 5.' -ForegroundColor Yellow }
    }
    if ($choice -eq '0') { break }
    [void](Read-Host 'Appuyez sur Entrée pour revenir au menu')
}
