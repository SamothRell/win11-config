#Requires -RunAsAdministrator
winget install -e --id Bitwarden.Bitwarden --accept-package-agreements --accept-source-agreements
winget import -i "$PSScriptRoot\packages.json" --ignore-unavailable --accept-package-agreements --accept-source-agreements

# L'agent SSH de Windows entre en conflit avec celui de Bitwarden
Stop-Service ssh-agent -ErrorAction SilentlyContinue
Set-Service ssh-agent -StartupType Disabled

New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
Copy-Item "$PSScriptRoot\ssh\*" "$HOME\.ssh\" -Force
winget install -e --id Microsoft.VisualStudioCode
winget install -e --id Notepad++.Notepad++
winget install -e --id Google.AndroidStudio

winget install -e --id Netbird.Netbird

winget uninstall -e --id Microsoft.OneDrive
