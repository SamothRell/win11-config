# win11-config

Configuration manuelle et modulaire pour Windows 11, compatible avec Windows PowerShell 5.1. Aucun mot de passe ni aucune clé privée n'est inclus. Les opérations ne s'exécutent qu'après lancement manuel du menu.

## Arborescence

- `bootstrap.ps1` : amorce ASCII compatible avec `irm ... | iex`; télécharge d'abord tous les fichiers dans un répertoire temporaire, puis ouvre le menu. Ne remplace pas le clone ou les fichiers de `$HOME\win11-config`.
- `setup.ps1` : menu interactif; « Tout exécuter » suit l'ordre logiciels, réglages, SSH, mises à jour.
- `apps.txt` / `apps.ps1` : `add:Identifiant` installe, `rem:Identifiant` désinstalle. Les codes winget d'application déjà présente, d'absence de mise à niveau et de désinstallation déjà absente sont des états sans changement. Un récapitulatif indique les résultats.
- `settings.txt` / `settings.ps1` : options `ShowFileExtensions=true/false` et `ShowHiddenFiles=true/false` pour le profil utilisateur courant.
- `update.ps1` : Windows Update / Microsoft Update via PSWindowsUpdate; l'UAC n'est sollicité qu'à cette étape, avec `-ExecutionPolicy Bypass` limité au processus enfant.
- `autounattend.xml` : installation Windows en français et lancement du bootstrap GitHub au premier logon, avec confirmation interactive.
- `ssh/config`, `ssh/id_rsa.pub` : configuration et clé publique uniquement.

## État de publication

Au moment de cette révision, le dépôt public `main` ne contient pas encore `settings.ps1` ni `settings.txt` et ses scripts diffèrent de cette version corrigée. Le bootstrap pointe vers les chemins prévus pour la version à publier; il ne peut pas servir cette version tant que les fichiers corrigés n'ont pas été publiés sur `main`.

## Lancement

Pour exécuter l'amorce publiée sur `main`, vérifiez le dépôt avant d'exécuter du code distant :

```powershell
irm https://raw.githubusercontent.com/SamothRell/win11-config/main/bootstrap.ps1 | iex
```

Pour un clone local, ouvrez une session PowerShell normale :

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

Avec `autounattend.xml`, Windows télécharge et lance le bootstrap publié sur `main` au premier logon. La commande est interactive et suspend la fin du premier logon jusqu'à la fermeture du menu. Elle utilise le contexte élevé de `FirstLogonCommands`; les scripts d'installation/suppression et les réglages utilisateur peuvent donc agir avec des privilèges administrateur. Pour respecter le modèle recommandé (menu non élevé, UAC réservé aux mises à jour), exécutez plutôt le menu manuellement depuis une session PowerShell normale.

L'option `-ExecutionPolicy Bypass` s'applique à ce processus enfant. N'exécutez pas l'ensemble du menu en administrateur : les désinstallations et réglages utilisateur doivent viser le compte courant. Le choix « Tout exécuter » lance logiciels, réglages et SSH avant de demander l'UAC pour les mises à jour.

## Winget et personnalisation

`winget` (Microsoft App Installer) doit être disponible. S'il manque sur une nouvelle installation, installez/mettez à jour App Installer et relancez. Les opérations précisent l'identifiant exact, la source `winget` et l'acceptation des accords. Les frameworks peuvent être des dépendances transitives; vérifiez la liste et évitez les composants système redondants. Les entrées applicatives existantes sont conservées dans ce livrable.

## SSH et sécurité

Avant de copier les fichiers SSH, le menu sauvegarde `.ssh\config` et `.ssh\id_rsa.pub` existants uniquement s’ils diffèrent des fichiers source. Les copies restent dans le contexte utilisateur. Le service OpenSSH `ssh-agent` absent ou déjà arrêté et désactivé est ignoré; sinon seule son opération d’arrêt/désactivation demande l’élévation UAC. Pour Bitwarden, activez son agent SSH séparément et gardez Bitwarden ouvert et déverrouillé.

Le fichier `ssh/config` actuel expose les hôtes et champs suivants : `docker-apps` → `192.168.1.8`, utilisateur `samothrell`, RemoteForward `11434` vers `127.0.0.1:11434`; `docker-media` → `192.168.1.6`, utilisateur `samothrell`, même RemoteForward; `pbs` → `192.168.1.19`, utilisateur `samothrell`; `pve` → `192.168.1.11`, utilisateur `samothrell`; `sobek` → `192.168.1.7`, utilisateur `Thomas`, port `1122` (les autres hôtes utilisent le port SSH par défaut). `Host *` impose `IdentityFile ~/.ssh/id_rsa.pub` et `IdentitiesOnly yes`. La clé publique et son commentaire d'identité sont aussi publiés. Ces mêmes informations figurent dans `main` actuellement, donc elles sont déjà publiques. Aucune clé privée ni secret ne doit être ajouté; retirez/remplacez ces métadonnées avant publication si leur exposition est indésirable.

Après installation, définissez manuellement Firefox comme navigateur par défaut et connectez-vous à Firefox Sync si souhaité. Pour NetBird, lancez `netbird up`, puis `netbird status -d` et ajoutez le PC aux groupes requis.
