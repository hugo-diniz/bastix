#!/bin/bash
# Copie l'image Bastix sur une clé USB. La clé est entièrement effacée.
# Usage : sudo scripts/write-usb.sh /dev/sdX [image .raw ou .iso]
set -euo pipefail
top=$(cd "$(dirname "$0")/.." && pwd)
dev=${1:?Usage : sudo scripts/write-usb.sh /dev/sdX}

[[ ${EUID} -eq 0 ]] || { echo "à lancer en root." >&2; exit 1; }
[[ -b $dev ]] || { echo "$dev n'est pas un périphérique bloc." >&2; exit 1; }
[[ $(lsblk -dno TYPE "$dev") == disk ]] || { echo "$dev n'est pas un disque entier." >&2; exit 1; }
if [[ $(lsblk -dno TRAN "$dev") != usb && $(lsblk -dno RM "$dev" | tr -d ' ') != 1 ]]; then
    echo "$dev n'est ni USB ni amovible : refusé par précaution." >&2; exit 1
fi
if lsblk -nro MOUNTPOINTS "$dev" | grep -q .; then
    echo "une partition de $dev est montée : démontez-la d'abord." >&2; exit 1
fi
img=${2:-}
if [[ -z $img ]]; then
    img=$(find "$top/build/image" -maxdepth 1 -name 'bastix*.raw' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -n1 | cut -d' ' -f2-)
fi
[[ -n $img && -f $img ]] || { echo "aucune image : lancez d'abord « make image » (ou « make iso »)." >&2; exit 1; }

echo "Image : $img"
echo "Clé   : $dev ($(lsblk -dno SIZE,MODEL "$dev" | tr -s ' '))"
read -r -p "Tout le contenu de $dev sera effacé. Retapez $dev pour confirmer : " c
[[ $c == "$dev" ]] || { echo "annulé." >&2; exit 1; }
dd if="$img" of="$dev" bs=4M conv=fsync status=progress
sync
echo "Clé prête."
