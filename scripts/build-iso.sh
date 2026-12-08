#!/bin/bash
# Construit l'ISO live/installation de Bastix à partir de l'image disque
# produite par « make image ». À lancer en root : sudo scripts/build-iso.sh
#
# Contenu de l'ISO (UEFI uniquement, hybride CD / clé USB) :
#   LiveOS/squashfs.img   le système, compressé (lu par dracut dmsquash-live)
#   partition EFI         EFI/BOOT/BOOTX64.EFI = image noyau unifiée live
set -euo pipefail

top=$(cd "$(dirname "$0")/.." && pwd)
version=$(cat "$top/VERSION")
label=BASTIX                       # doit correspondre à root=live:CDLABEL=…
raw=${1:-$top/build/image/bastix_${version}.raw}
iso=$top/build/image/bastix_${version}.iso
work=$top/build/iso-work

die() { echo "Erreur : $*" >&2; exit 1; }
[[ ${EUID} -eq 0 ]] || die "à lancer en root : sudo $0"
[[ -f $raw ]] || die "image introuvable : $raw (lancez d'abord « make image »)."
for cmd in losetup mksquashfs xorriso mkfs.vfat mmd mcopy lsblk; do
    command -v "$cmd" >/dev/null || die "commande manquante : $cmd (sudo apt install squashfs-tools xorriso dosfstools mtools)"
done

loop=""
cleanup() {
    set +e
    mountpoint -q "$work/root" && umount "$work/root"
    [[ -n $loop ]] && losetup -d "$loop"
    rm -rf "$work"
}
trap cleanup EXIT

rm -rf "$work"
mkdir -p "$work/root" "$work/iso/LiveOS"

# 1. Partition système de l'image, en lecture seule
loop=$(losetup --find --show --read-only --partscan "$raw")
udevadm settle 2>/dev/null || sleep 2
rootpart=$(lsblk -rnpo NAME,FSTYPE "$loop" | awk '$2 == "ext4" { print $1; exit }')
[[ -n $rootpart ]] || die "partition système (ext4) introuvable dans $raw."
mount -o ro "$rootpart" "$work/root"

uki=$work/root/usr/lib/bastix/live/bastix-live.efi
[[ -f $uki ]] || die "image noyau live absente : reconstruisez l'image avec Bastix ≥ 0.1.3 (make image)."

# 2. Système compressé
echo "==> Compression du système (5 à 15 minutes)"
mksquashfs "$work/root" "$work/iso/LiveOS/squashfs.img" \
    -noappend -comp zstd -Xcompression-level 15 -quiet -progress \
    -wildcards -e 'lost+found' 'usr/lib/bastix/live'

# 3. Partition EFI contenant l'image noyau unifiée
echo "==> Partition de démarrage EFI"
size_kb=$(( ( $(stat -c %s "$uki") / 1024 ) + 8192 ))
mkfs.vfat -C -n BASTIX_EFI "$work/efi.img" "$size_kb" >/dev/null
mmd -i "$work/efi.img" ::/EFI ::/EFI/BOOT
mcopy -i "$work/efi.img" "$uki" ::/EFI/BOOT/BOOTX64.EFI

# 4. ISO hybride : El Torito EFI pour les CD virtuels, GPT pour les clés USB
echo "==> Assemblage de l'ISO"
rm -f "$iso"
xorriso -as mkisofs -quiet \
    -iso-level 3 -full-iso9660-filenames -joliet -rational-rock \
    -volid "$label" \
    -appended_part_as_gpt \
    -append_partition 2 C12A7328-F81F-11D2-BA4B-00A0C93EC93B "$work/efi.img" \
    -e --interval:appended_partition_2:all:: -no-emul-boot \
    -output "$iso" \
    "$work/iso"
[[ -s $iso ]] || die "l'ISO n'a pas été créée."

if [[ -n ${SUDO_USER:-} ]]; then chown "$SUDO_USER:" "$iso"; fi
echo
echo "ISO prête : $iso ($(du -h "$iso" | cut -f1))"
