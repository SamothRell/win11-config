#Requires -RunAsAdministrator

# L'agent SSH de Windows entre en conflit avec celui de Bitwarden
Stop-Service ssh-agent -ErrorAction SilentlyContinue
Set-Service ssh-agent -StartupType Disabled

New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
Copy-Item "$PSScriptRoot\ssh\*" "$HOME\.ssh\" -Force


& "$PSScriptRoot\apps.ps1"
