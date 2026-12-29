# win11-config

Scripts de configuration pour reconstruire un PC Windows 11. Exécutez `setup.ps1` dans Windows PowerShell **en tant qu’administrateur** pour choisir les opérations depuis un menu.

## Contenu

- `setup.ps1` : menu interactif (logiciels, SSH/Bitwarden, mises à jour/pilotes, ou tout faire) et téléchargement des fichiers manquants depuis GitHub.
- `bootstrap.ps1` : ancien flux complet de configuration.
- `apps.txt` et `apps.ps1` : logiciels à installer (`add:Identifiant`) ou à supprimer (`rem:Identifiant`) ; les identifiants `add:` existants servent aussi aux mises à niveau (`winget install`).
- `update.ps1` : mises à jour Windows et pilotes via PSWindowsUpdate.
- `ssh/config` et `ssh/id_rsa.pub` : configuration SSH et clé publique uniquement.

## Installation / lancement

Dans Windows PowerShell en administrateur :

```powershell
winget install -e --id Git.Git --accept-source-agreements --accept-package-agreements
$env:Path += ";$env:ProgramFiles\Git\cmd"
git clone https://github.com/SamothRell/win11-config.git "$HOME\win11-config"
Set-Location "$HOME\win11-config"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

Dans le menu, choisissez une opération ou « Tout faire ». Pour les mises à jour, le script demande si le redémarrage automatique est autorisé. Si le dépôt cloné est absent, récupérez le script de menu puis lancez-le :

```powershell
New-Item -ItemType Directory -Force "$HOME\win11-config" | Out-Null
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/SamothRell/win11-config/main/setup.ps1" -OutFile "$HOME\win11-config\setup.ps1"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$HOME\win11-config\setup.ps1"
```

Choisissez ensuite « Télécharger / actualiser les fichiers depuis GitHub » ; les scripts requis seront enregistrés dans `$HOME\win11-config` et les opérations apparaîtront lors du menu suivant.

Vous pouvez également exécuter chaque script séparément. `update.ps1` prend `-AutoReboot` ou `-NoAutoReboot` ; sans option, il n’autorise pas le redémarrage automatique.

## Après configuration

- Déverrouillez Bitwarden et activez manuellement son agent SSH. L’agent Windows `ssh-agent` est arrêté puis désactivé pour éviter un conflit. Bitwarden doit rester ouvert et déverrouillé pour l’agent SSH.
- Définissez Firefox comme navigateur par défaut si souhaité et connectez-vous à Firefox Sync manuellement.
- Pour NetBird, lancez `netbird up`, puis `netbird status -d` et ajoutez le PC aux groupes appropriés sur app.netbird.io.

## Modifier la sélection des logiciels

Modifiez `apps.txt` avec `add:Identifiant` ou `rem:Identifiant` (identifiant consultable avec `winget search nom`), puis lancez `apps.ps1` ou l’option correspondante de `setup.ps1`.

## Clé USB d’installation

Copiez `autounattend.xml` à la racine de la clé Windows 11. **Attention : le disque 0 est effacé sans confirmation.** Débranchez les autres disques et retirez la clé après l’installation.

## Sécurité

Ne placez jamais de clé privée, mot de passe, jeton ou autre secret dans le dépôt. `ssh/id_rsa.pub` est une clé publique, pas une clé privée.
