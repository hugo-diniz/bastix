# shellcheck shell=bash
# shellcheck disable=SC2034  # variables utilisées par les scripts qui sourcent ce fichier
# Fonctions communes aux outils Bastix. À sourcer, pas à exécuter.

readonly BASTIX_EFI_GLOBAL="8be4df61-93ca-11d2-aa0d-00e098032b8c"
readonly BASTIX_SB_DIR="/etc/bastix/secureboot"

if [[ -t 1 ]]; then
    C_OK=$'\e[38;2;61;214;140m'; C_WARN=$'\e[38;2;255;107;107m'
    C_INFO=$'\e[38;2;96;170;255m'; C_RST=$'\e[0m'
else
    C_OK=""; C_WARN=""; C_INFO=""; C_RST=""
fi

die()  { printf '%sErreur :%s %s\n' "$C_WARN" "$C_RST" "$*" >&2; exit 1; }
info() { printf '%s==>%s %s\n' "$C_INFO" "$C_RST" "$*"; }
warn() { printf '%sAttention :%s %s\n' "$C_WARN" "$C_RST" "$*" >&2; }

require_root() {
    [[ ${EUID} -eq 0 ]] || die "à lancer en root (sudo $(basename "$0"))."
}

# Lit une variable EFI globale à un octet (SecureBoot, SetupMode).
# Affiche 1, 0, ou rien si la variable est absente (pas d'UEFI, BIOS ancien).
efi_byte() {
    local f="/sys/firmware/efi/efivars/$1-${BASTIX_EFI_GLOBAL}"
    [[ -r $f ]] || return 0
    # 4 octets d'attributs puis la valeur.
    od -An -t u1 -j 4 -N 1 "$f" 2>/dev/null | tr -d ' \n'
}

secure_boot_state() {
    local sb setup
    sb=$(efi_byte SecureBoot); setup=$(efi_byte SetupMode)
    if [[ -z $sb ]]; then echo "absent"
    elif [[ $setup == 1 ]]; then echo "setup"
    elif [[ $sb == 1 ]]; then echo "actif"
    else echo "inactif"
    fi
}

has_tpm2() {
    systemd-analyze has-tpm2 --quiet >/dev/null 2>&1
}

# Périphérique LUKS qui porte la racine, ou rien si la racine n'est pas chiffrée.
root_luks_device() {
    local src
    src=$(findmnt -no SOURCE / 2>/dev/null) || return 0
    lsblk -rnpso NAME,FSTYPE "$src" 2>/dev/null | awk '$2 == "crypto_LUKS" { print $1; exit }'
}
