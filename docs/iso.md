# Tutoriel : construire et utiliser l'ISO Bastix

L'ISO est la façon la plus simple de tester Bastix : on l'attache comme lecteur
CD dans une machine virtuelle, ou on la copie sur une clé USB. Elle contient la
session live Plasma et l'installeur.

> **Prototype.** L'installation efface entièrement le disque choisi. Testez
> d'abord dans une VM ou sur un PC sans données.

## Ce qu'il faut

| | |
|---|---|
| Machine de construction | Debian 13, 60 Go de disque, 4 Go de RAM ou plus, Internet |
| Bastix | version 0.1.3 ou plus récente (`cat VERSION`) |
| Pour tester | VirtualBox, VMware ou Hyper-V, ou un PC en UEFI avec une clé USB de 8 Go |

## 1. Mettre le dépôt à jour

```sh
cd ~/bastix
git pull
cat VERSION        # doit afficher 0.1.3 ou plus
```

Si vous n'avez pas encore le dépôt :

```sh
git clone https://github.com/hugo-diniz/bastix.git ~/bastix
cd ~/bastix
```

## 2. Installer les outils

```sh
sudo apt install mkosi dpkg-dev librsvg2-bin python3 git \
                 squashfs-tools xorriso dosfstools mtools
```

## 3. Construire l'image, puis l'ISO

```sh
make image     # 20 à 60 minutes la première fois
make iso       # 5 à 15 minutes, demande le mot de passe sudo
```

`make image` doit être relancé même si vous aviez déjà une image : depuis la
version 0.1.3, elle contient l'image noyau qui sert au démarrage de l'ISO.

À la fin, `make iso` affiche :

```
ISO prête : /home/<vous>/bastix/build/image/bastix_0.1.3.iso (2,8G)
```

## 4. Copier l'ISO sur Windows

Depuis PowerShell (remplacez l'utilisateur et l'adresse de la VM) :

```powershell
scp diniz@192.168.68.58:~/bastix/build/image/bastix_0.1.3.iso C:\Users\hugod\Downloads\
```

## 5. Créer la VM de test

Réglages communs, quel que soit le logiciel :

| Réglage | Valeur |
|---|---|
| Système | Linux, Debian 64 bits |
| Mémoire | **4 Go minimum** (la session live travaille en mémoire) |
| Processeurs | 2 |
| Micrologiciel | **UEFI / EFI** |
| Secure Boot | **désactivé** (l'ISO n'est pas signée) |
| Disque | un disque vide de **32 Go** (20 Go minimum pour l'installeur) |
| Lecteur CD | `bastix_0.1.3.iso` |
| TPM 2.0 | à activer si possible ; sinon l'installeur demandera une phrase de passe au lieu d'un code PIN |

### VirtualBox 7

1. **Nouvelle** → nom `Bastix`, image ISO `bastix_0.1.3.iso`, type *Linux*,
   version *Debian (64-bit)*. Cochez l'option qui désactive l'installation
   automatique (*Skip Unattended Installation*).
2. Mémoire 4096 Mo, 2 processeurs, cochez **Activer EFI**.
3. Disque dur virtuel : 32 Go.
4. Après création : **Configuration → Système** → TPM : **v2.0**.
   Vérifiez que **Secure Boot** n'est pas coché.

### Hyper-V

1. **Nouvelle machine virtuelle** → **Génération 2**.
2. Mémoire de démarrage 4096 Mo, décochez la mémoire dynamique.
3. Disque dur virtuel : 32 Go. Option d'installation : **Installer un système
   d'exploitation à partir d'un fichier image** → `bastix_0.1.3.iso`.
4. Avant de démarrer : **Paramètres → Sécurité** → décochez **Activer le
   démarrage sécurisé**, cochez **Activer le module de plateforme sécurisée**.
5. **Paramètres → Microprogramme** : placez le lecteur DVD en premier.

### VMware Workstation

1. **Nouvelle machine virtuelle** → *Typique* → image ISO
   `bastix_0.1.3.iso` → *Linux*, *Debian 12.x 64-bit* (le plus proche).
2. Disque : 32 Go.
3. **Personnaliser le matériel** : mémoire 4 Go, 2 processeurs.
4. **Options → Avancé** : micrologiciel **UEFI**, Secure Boot **décoché**.

VMware ne propose un TPM virtuel que pour les VM chiffrées : sans TPM,
l'installeur choisira la phrase de passe.

## 6. Démarrer et installer

1. Démarrez la VM. Vous voyez le logo Bastix pendant le chargement (une à
   deux minutes : le système se décompresse depuis l'ISO).
2. La session live Plasma s'ouvre toute seule.
3. Double-cliquez sur **Installer Bastix** sur le bureau. Un terminal s'ouvre.
4. Répondez aux questions :
   - disque : le disque de 32 Go (le lecteur CD n'est jamais proposé) ;
   - nom du poste, identifiant et mot de passe de session (12 caractères mini) ;
   - code PIN (avec TPM) ou phrase de passe (sans TPM).
5. Retapez le chemin du disque pour confirmer l'effacement.
6. **Recopiez la clé de secours** affichée, puis tapez `noté`.
7. À la fin, éteignez la VM, **retirez l'ISO du lecteur CD**, puis redémarrez.
8. Saisissez le code PIN ou la phrase de passe, ouvrez la session, puis dans
   Konsole :

   ```sh
   sudo bastix-status
   ```

## 7. Sur une clé USB (PC réel)

Depuis Linux :

```sh
sudo make usb DEV=/dev/sdX IMG=build/image/bastix_0.1.3.iso
```

Depuis Windows : [Rufus](https://rufus.ie), en choisissant le mode **DD**
quand il le demande (le mode ISO ne marche pas avec cette image).

Sur le PC : désactivez Secure Boot, activez le TPM 2.0, puis démarrez sur la
clé (touche F12, F11 ou Échap selon le fabricant).

## Dépannage

| Symptôme | Cause probable | Solution |
|---|---|---|
| La VM revient au micrologiciel ou dit « No bootable device » | UEFI désactivé, ou Secure Boot actif | Activez l'EFI, désactivez Secure Boot |
| Écran noir puis invite `dracut:/#` | Le support étiqueté `BASTIX` n'a pas été trouvé | Vérifiez que l'ISO est bien attachée ; envoyez une photo de l'écran |
| Démarrage très lent, puis gel | Moins de 4 Go de RAM | Passez la VM à 4 Go ou plus |
| `make iso` : « image noyau live absente » | Image construite avant la 0.1.3 | `git pull`, puis `make image` et `make iso` |
| `make iso` : « commande manquante » | Outils non installés | Étape 2 |
| L'installeur ne propose aucun disque | La VM n'a pas de second disque | Ajoutez un disque de 32 Go |

## Comment l'ISO est faite

`make iso` lance `scripts/build-iso.sh`, qui part de l'image disque :

1. il ouvre la partition système de `bastix_X.raw` en lecture seule ;
2. il la compresse en `LiveOS/squashfs.img` (zstd) ;
3. il place l'image noyau unifiée live (`/usr/lib/bastix/live/bastix-live.efi`,
   construite par mkosi avec dracut `dmsquash-live`) dans une partition EFI ;
4. xorriso assemble une ISO hybride, démarrable en UEFI comme CD ou comme
   clé USB, étiquetée `BASTIX`.

Au démarrage, dracut trouve le support `BASTIX`, monte le système compressé
et ajoute par-dessus une couche en mémoire pour les écritures de la session.
