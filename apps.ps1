$successes = New-Object System.Collections.Generic.List[string]
$failures = New-Object System.Collections.Generic.List[string]
$winget = Get-Command winget.exe -ErrorAction SilentlyContinue
if (-not $winget) { $winget = Get-Command winget -ErrorAction SilentlyContinue }
if (-not $winget) { Write-Error 'winget introuvable. Installez ou mettez à jour Microsoft App Installer, puis réessayez.'; $global:LASTEXITCODE = 1; return }
$wingetCommand = if ($winget.Source) { $winget.Source } elseif ($winget.CommandType -eq 'Application') { $winget.Path } else { $winget.Name }
$isAdministrator = $true
try {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    $isAdministrator = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
} catch { $isAdministrator = $true }
$listPath = Join-Path $PSScriptRoot 'apps.txt'
if (-not (Test-Path -LiteralPath $listPath -PathType Leaf)) { Write-Error "Liste d'applications introuvable : $listPath"; $global:LASTEXITCODE = 1; return }
foreach ($line in Get-Content -LiteralPath $listPath) {
    $line = $line.Trim()
    if (-not $line -or $line.StartsWith('#')) { continue }
    $parts = $line -split ':', 2
    if ($parts.Count -ne 2 -or -not $parts[1].Trim()) { Write-Warning "Ligne ignorée (format attendu action:identifiant) : $line"; continue }
    $action = $parts[0].Trim().ToLowerInvariant(); $id = $parts[1].Trim()
    if ($action -notin @('add', 'rem')) { Write-Warning "Ligne ignorée (action inconnue) : $line"; continue }
    if ($action -eq 'rem' -and $isAdministrator) {
        $failures.Add("${action}:${id} (reportée: session normale requise)")
        Write-Warning "Suppression de '$id' reportée : relancez depuis un PowerShell non élevé."; continue
    }
    try {
        if ($action -eq 'add') {
            $wingetArguments = @('install', '--exact', '--id', $id, '--source', 'winget', '--no-upgrade', '--accept-source-agreements', '--accept-package-agreements')
        } else {
            # winget uninstall does not support --accept-package-agreements.
            $wingetArguments = @('uninstall', '--exact', '--id', $id, '--source', 'winget', '--accept-source-agreements')
        }
        # Keep the executable path separate from the command-line arguments (not an argv item).
        $process = Start-Process -FilePath $wingetCommand -ArgumentList ($wingetArguments -join ' ') -Wait -PassThru -NoNewWindow -ErrorAction Stop
        $code = $process.ExitCode
    } catch { $code = 1; Write-Warning "winget n'a pas pu être lancé pour '$id' : $($_.Exception.Message)" }
    if ($code -eq 0) { $successes.Add("${action}:${id}") }
    elseif ($action -eq 'add' -and $code -in @(-1978335135, 2316632161, -1978335189, 2316632107)) { $successes.Add("${action}:${id} (déjà installé / aucune mise à niveau disponible)") }
    elseif ($action -eq 'rem' -and $code -in @(-1978335212, 2316632084)) { $successes.Add("${action}:${id} (déjà absent)") }
    else { $failures.Add("${action}:${id} (code $code)"); Write-Warning "Échec de '${action}:${id}' (code $code)." }
}
Write-Host "Résumé winget : $($successes.Count) succès/état sans changement ; $($failures.Count) échec(s)." -ForegroundColor Cyan
foreach ($item in $successes) { Write-Host "  OK  $item" -ForegroundColor Green }
foreach ($item in $failures) { Write-Host "  ECHEC  $item" -ForegroundColor Red }
$global:LASTEXITCODE = if ($failures.Count -gt 0) { 1 } else { 0 }
