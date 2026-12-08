#!/bin/bash
# Tests statiques de Bastix. Ne construit pas l'image (voir « make image »).
set -euo pipefail
top=$(cd "$(dirname "$0")/.." && pwd)
cd "$top"
fail=0
step() { printf '\n== %s\n' "$*"; }

step "shellcheck"
mapfile -t scripts < <(grep -rlE '^#!/bin/(ba)?sh' packages mkosi scripts tests | sort)
scripts+=(packages/bastix-base/root/usr/lib/bastix/lib.sh)
if command -v shellcheck >/dev/null; then
    shellcheck -x -P packages/bastix-base/root "${scripts[@]}" && echo "OK (${#scripts[@]} scripts)" || fail=1
else echo "shellcheck absent : ignoré (sudo apt install shellcheck)"; fi

step "fichiers"
python3 tests/check_files.py || fail=1

step "pare-feu"
if command -v nft >/dev/null; then
    nft -c -f packages/bastix-hardening/root/usr/lib/bastix/nftables.conf && echo OK || fail=1
else echo "nft absent : ignoré"; fi

step "layout Plasma"
if command -v node >/dev/null; then
    node --check packages/bastix-theme/root/usr/share/plasma/look-and-feel/fr.bastix.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
        && echo OK || fail=1
else echo "node absent : ignoré"; fi

step "paquets"
./scripts/build-debs.sh >/dev/null && echo "construits dans build/debs" || fail=1
if command -v lintian >/dev/null; then
    # os-release est fourni par base-files : lintian ne le connaît pas hors Debian.
    errs=$(lintian build/debs/*.deb 2>/dev/null | grep '^E:' | grep -v 'diversion-for-unknown-file usr/lib/os-release' || true)
    if [[ -n $errs ]]; then echo "$errs"; fail=1; else echo "lintian : aucune erreur"; fi
else echo "lintian absent : ignoré"; fi

step "mkosi"
if command -v mkosi >/dev/null; then
    mkosi -C mkosi summary >/dev/null && echo "configuration lisible" || fail=1
else echo "mkosi absent : ignoré"; fi

echo
if (( fail )); then echo "ÉCHEC"; exit 1; fi
echo "TOUT EST OK"
