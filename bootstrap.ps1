#Requires -RunAsAdministrator
# Bootstrap : à lancer dans PowerShell en administrateur

# 1. Bitwarden d'abord : il donne accès à tes identifiants (GitHub, Vaultwarden)
winget install -e --id Bitwarden.Bitwarden --accept-source-agreements --accept-package-agreements
Write-Host ""
Write-Host "Ouvre Bitwarden, connecte-toi à ton Vaultwarden, puis appuie sur Entrée." -ForegroundColor Yellow
Read-Host | Out-Null

# 2. SSH : l'agent Windows entre en conflit avec celui de Bitwarden
Stop-Service ssh-agent -ErrorAction SilentlyContinue
Set-Service ssh-agent -StartupType Disabled
New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
Copy-Item "$PSScriptRoot\ssh\*" "$HOME\.ssh\" -Force

# 3. Logiciels (add: / rem:) depuis apps.txt
& "$PSScriptRoot\apps.ps1"

# 4. Firefox : installé par apps.txt (Mozilla.Firefox)
# Le définir par défaut reste manuel : Paramètres > Applications > Applications par défaut
Write-Host ""
Write-Host "Terminé. Reste à faire à la main :" -ForegroundColor Green
Write-Host " - activer l'agent SSH dans Bitwarden"
Write-Host " - définir Firefox comme navigateur par défaut"
Write-Host " - se connecter à Firefox Sync (mot de passe + e-mail, non automatisable)"