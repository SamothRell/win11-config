\# win11-config

Reconstruire mon PC Windows 11.



\## Contenu

\- `bootstrap.ps1` : installation et réglages

\- `packages.json` : liste des logiciels winget

\- `update.ps1` : mises à jour Windows et pilotes

\- `ssh/config` et `ssh/id\_rsa.pub` : configuration SSH (jamais de clé privée ici)



\## Installer un nouveau PC

\### 1. Windows

Démarrer sur la clé USB (avec `autounattend.xml` à la racine), choisir le disque,

puis se connecter avec le compte Microsoft. Sans réseau, installer d'abord le pilote du fabricant.



\### 2. Dépôt (PowerShell en administrateur)

```powershell

winget install -e --id Git.Git --accept-source-agreements --accept-package-agreements

$env:Path += ";$env:ProgramFiles\\Git\\cmd"

git clone https://github.com/SamothRell/win11-config.git "$HOME\\win11-config"

cd "$HOME\\win11-config"

powershell -ExecutionPolicy Bypass -File .\\bootstrap.ps1

powershell -ExecutionPolicy Bypass -File .\\update.ps1

```

Après un redémarrage, relancer `update.ps1` jusqu'à ce qu'il ne propose plus rien.



\### 3. NetBird (cloud)

Rouvrir PowerShell, puis :

```powershell

netbird up

netbird status -d

```

Sur app.netbird.io, ajouter le PC aux mêmes groupes que l'ancien.



\### 4. Bitwarden

```powershell

winget install -e --id Bitwarden.Bitwarden

```

Choisir le serveur auto-hébergé (adresse de Vaultwarden), se connecter,

activer l'agent SSH. Bitwarden doit rester ouvert et déverrouillé.



\### 5. SSH (PowerShell en administrateur)

```powershell

cd "$HOME\\win11-config"

Stop-Service ssh-agent -ErrorAction SilentlyContinue

Set-Service ssh-agent -StartupType Disabled

New-Item -ItemType Directory -Force "$HOME\\.ssh" | Out-Null

Copy-Item .\\ssh\\config, .\\ssh\\id\_rsa.pub "$HOME\\.ssh\\"

ssh-add -l

foreach ($h in "pve","pbs","docker-apps","docker-media") {

&#x20;   ssh -o ClearAllForwardings=yes $h hostname

}

```



\## Ajouter ou supprimer un logiciel

Installer ou désinstaller d'abord sur le PC, puis :

```powershell

cd "$HOME\\win11-config"

git pull

winget export -o packages.json

git diff

git add packages.json

git commit -m "Met a jour les logiciels"

git push

```

\- Pour un logiciel cité dans `bootstrap.ps1`, modifier aussi ce fichier.

\- Retirer un logiciel de la liste ne le désinstalle pas des autres PC.



\## Retirer OneDrive (préinstallé)

1\. Désactiver la sauvegarde des dossiers, récupérer les fichiers en ligne, dissocier le PC.

2\. `winget uninstall -e --id Microsoft.OneDrive`

3\. Garder cette même ligne dans `bootstrap.ps1`.



\## À retirer d'un ancien PC

Le supprimer des Peers sur app.netbird.io.

