# Bastix

Distribution basée sur **Debian 13 « trixie »**, durcie selon le guide
ANSSI-BP-028, avec l'apparence de [SécurixOS](https://github.com/cloud-gouv/securix).

> **Version 0.1.0, prototype.** Les paquets et la configuration passent les
> tests statiques (`make test`), mais l'image complète n'a pas encore été
> construite ni démarrée sur un vrai poste. Testez d'abord en machine
> virtuelle (`make qemu`) ou sur un PC sans données.

**Aucune clé de sécurité n'est nécessaire.** Le disque se déverrouille avec le
TPM2 et un code PIN, ou avec une phrase de passe si le poste n'a pas de TPM2.
Une clé de secours est toujours créée. Une clé FIDO2 peut être ajoutée plus
tard, en option (`bastix-fido2-enroll`).

La présentation des choix et de la charte graphique est dans
[`docs/presentation/`](docs/presentation/).

## Ce que contient Bastix

| Paquet | Rôle |
|---|---|
| `bastix-base` | Identité du système, images noyau unifiées (UKI) avec dracut et ukify, mises à jour de sécurité automatiques, outils `bastix-status`, `bastix-tpm-enroll`, `bastix-fido2-enroll`, `bastix-sb-resign` |
| `bastix-hardening` | sysctl et ligne de commande noyau ANSSI, modules désactivés, pare-feu nftables fermé en entrée, règles auditd, pas de vidage mémoire, sudo encadré |
| `bastix-theme` | Charte graphique : thème Plasma, couleurs, fond d'écran, écran d'accueil, SDDM, Plymouth, polices Roboto / Roboto Slab / Hack |
| `bastix-installer` | Installeur `bastix-install` : disque chiffré LUKS2, TPM2 + PIN ou phrase de passe, clé de secours, Secure Boot avec clés propres en option |
| `bastix-desktop` | Méta-paquet : KDE Plasma 6, Firefox ESR avec politiques, LibreOffice, en français |

L'image USB est produite par [mkosi](https://github.com/systemd/mkosi) : c'est
une session live Plasma qui contient aussi l'installeur.

## Construire

Sur une machine **Debian 13** (ou une autre distribution avec mkosi ≥ 25) :

```sh
sudo apt install mkosi dpkg-dev librsvg2-bin python3 git
make test          # vérifications statiques, construit les .deb
make image         # construit build/image/bastix_X.raw (~13 Go, sparse)
make qemu          # démarre l'image dans une VM UEFI (qemu + ovmf)
sudo make usb DEV=/dev/sdX   # copie l'image sur une clé USB de 16 Go ou plus
```

Pour une **ISO** (CD virtuel ou clé USB), après `make image` :

```sh
sudo apt install squashfs-tools xorriso dosfstools mtools
make iso           # build/image/bastix_X.iso, ~3 Go
```

Tutoriel complet, avec les réglages VirtualBox, Hyper-V et VMware :
[`docs/iso.md`](docs/iso.md).

`make image` télécharge les paquets Debian et un arbre d'outils de
construction (`ToolsTree=default`) : prévoyez une connexion Internet et
environ 20 Go d'espace libre.

## Installer sur un poste

1. Dans le micrologiciel (UEFI) : désactivez Secure Boot pour démarrer la clé
   live (elle n'est pas signée), vérifiez que le TPM 2.0 est activé.
2. Démarrez sur la clé USB. La session live s'ouvre toute seule.
3. Double-cliquez sur **Installer Bastix** et suivez les questions : disque,
   nom du poste, utilisateur, mot de passe, code PIN ou phrase de passe.
4. **Recopiez la clé de secours** affichée. Sans elle, un oubli de PIN ou une
   panne du TPM rend les données illisibles.
5. Retirez la clé USB et redémarrez. Saisissez le code PIN (ou la phrase de
   passe), puis ouvrez la session.
6. Vérifiez l'état du poste : `sudo bastix-status`.

### Secure Boot avec les clés du poste (facultatif)

Comme Sécurix, Bastix peut remplacer les clés Secure Boot du fabricant par des
clés propres au poste :

1. Dans le micrologiciel, effacez les clés Secure Boot (« Setup Mode »).
2. Lancez `sudo bastix-install --secure-boot bastix`.
3. Au premier démarrage, choisissez **Enroll Secure Boot keys: bastix** dans le
   menu de démarrage.
4. Une fois connecté : `sudo bastix-tpm-enroll --supprimer-phrase`.

⚠️ Sur certains portables, les pilotes intégrés (carte graphique, Thunderbolt)
sont signés par Microsoft : sans la clé Microsoft dans la base `db`, l'écran
peut rester noir au démarrage. Vérifiez la documentation du modèle et gardez
une solution de repli (effacer les clés dans le micrologiciel) avant
d'utiliser ce mode.

## Après l'installation

| Commande | Usage |
|---|---|
| `bastix-status` | État de Secure Boot, TPM2, chiffrement, lockdown, AppArmor, pare-feu, audit, mises à jour |
| `sudo bastix-tpm-enroll` | (Ré)enrôle le TPM2 avec un code PIN, par exemple après un changement de Secure Boot |
| `sudo bastix-fido2-enroll` | Ajoute une clé de sécurité FIDO2, en option |

Règles de pare-feu locales : fichiers `*.nft` dans `/etc/bastix/nftables.d/`.

## Points de vigilance

- **`lockdown=integrity`** interdit les modules noyau non signés : les pilotes
  DKMS (NVIDIA propriétaire, VirtualBox) ne se chargeront pas.
- **`iommu=force`** peut gêner quelques matériels anciens. Retirez l'option
  de `/etc/kernel/cmdline` puis lancez `sudo kernel-install add $(uname -r) /boot/vmlinuz-$(uname -r)`.
- Les règles d'audit sont figées au démarrage (`-e 2`) : toute modification
  demande un redémarrage.
- L'utilisateur créé par l'installeur est dans le groupe `sudo`. Le guide
  ANSSI recommande un compte d'administration séparé : prévu pour une version
  ultérieure.

## Arborescence

```
packages/      sources des paquets .deb (DEBIAN/ + root/)
mkosi/         configuration de l'image USB live / installation
assets/        logo et fond d'écran (SVG)
docs/          page du projet (GitHub Pages) et présentation (PDF, HTML)
scripts/       construction des paquets, génération du fond, écriture USB
tests/         tests statiques (make test)
```

## Crédits

Inspiré de [SécurixOS](https://github.com/cloud-gouv/securix) (DINUM, licence
MIT). Bastix n'est pas un produit de l'État et n'utilise aucun de ses signes
(Marianne, bloc-marque, police Marianne, DSFR).

Licence : MIT.
