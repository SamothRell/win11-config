# Bootstrap for the public main branch. Safe to invoke with irm ... | iex.
$ErrorActionPreference = 'Stop'
$baseUrl = 'https://raw.githubusercontent.com/SamothRell/win11-config/main'
$stage = Join-Path ([IO.Path]::GetTempPath()) ('win11-config-' + [guid]::NewGuid().ToString('N'))
$files = @('setup.ps1', 'apps.ps1', 'apps.txt', 'settings.ps1', 'settings.txt', 'update.ps1', 'ssh/config', 'ssh/id_rsa.pub')
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    New-Item -ItemType Directory -Path $stage -Force -ErrorAction Stop | Out-Null
    foreach ($relative in $files) {
        $destination = Join-Path $stage ($relative -replace '/', [IO.Path]::DirectorySeparatorChar)
        $parent = Split-Path -Parent $destination
        if (-not (Test-Path -LiteralPath $parent -PathType Container)) { New-Item -ItemType Directory -Path $parent -Force -ErrorAction Stop | Out-Null }
        Write-Host "Downloading: $relative"
        Invoke-WebRequest -Uri "$baseUrl/$relative" -OutFile $destination -UseBasicParsing -ErrorAction Stop
        if (-not (Test-Path -LiteralPath $destination -PathType Leaf) -or (Get-Item -LiteralPath $destination).Length -eq 0) { throw "Download was empty or missing: $relative" }
    }
    Write-Host "All files staged in $stage. Existing files in `$HOME\win11-config are untouched."
    $setupPath = Join-Path $stage 'setup.ps1'
    $argumentList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $setupPath + '"'))
    $setupProcess = Start-Process -FilePath 'powershell.exe' -ArgumentList $argumentList -Wait -PassThru
    if (-not $setupProcess) { throw "Le processus PowerShell du menu n'a pas pu etre demarre." }
    if ($setupProcess.ExitCode -ne 0) { throw "Le menu de configuration s'est termine avec le code $($setupProcess.ExitCode)." }
} catch {
    Write-Error "Bootstrap failed: $($_.Exception.Message)"
    throw
} finally {
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
}
