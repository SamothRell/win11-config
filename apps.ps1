foreach ($line in Get-Content "$PSScriptRoot\apps.txt") {
    $line = $line.Trim()
    if (-not $line -or $line.StartsWith("#")) { continue }
    $action, $id = $line -split ":", 2
    $id = "$id".Trim()
    if ($action -eq "add" -and $id) {
        winget install -e --id $id --no-upgrade --accept-source-agreements --accept-package-agreements
    } elseif ($action -eq "rem" -and $id) {
        winget uninstall -e --id $id --accept-source-agreements
    } else {
        Write-Warning "Ligne ignoree : $line"
    }
}
