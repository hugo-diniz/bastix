#!/bin/bash
# Construit les paquets .deb de Bastix dans build/debs (ou le dossier donné).
# Dépendances : dpkg-deb, rsvg-convert (librsvg2-bin), python3, gzip.
set -euo pipefail

top=$(cd "$(dirname "$0")/.." && pwd)
version=$(cat "$top/VERSION")
out=${1:-$top/build/debs}
stage=$top/build/stage
date_rfc=$(date -R -d "@${SOURCE_DATE_EPOCH:-$(git -C "$top" log -1 --format=%ct 2>/dev/null || date +%s)}")

for cmd in dpkg-deb rsvg-convert python3 gzip md5sum; do
    command -v "$cmd" >/dev/null || { echo "commande manquante : $cmd" >&2; exit 1; }
done
rm -rf "$stage"; mkdir -p "$stage" "$out"
rm -f "$out"/bastix-*.deb

theme_assets() { # theme_assets <racine du paquet>
    local d=$1 lnf=$1/usr/share/plasma/look-and-feel/fr.bastix.desktop/contents
    local wp=$1/usr/share/wallpapers/Bastix/contents
    local tmp; tmp=$(mktemp -d)

    install -Dm644 "$top/assets/logo.svg" "$d/usr/share/icons/hicolor/scalable/apps/bastix-logo.svg"
    for s in 16 22 24 32 48 64 128 256; do
        mkdir -p "$d/usr/share/icons/hicolor/${s}x${s}/apps"
        rsvg-convert -w "$s" -h "$s" "$top/assets/logo.svg" -o "$d/usr/share/icons/hicolor/${s}x${s}/apps/bastix-logo.png"
    done

    mkdir -p "$wp/images"
    for size in 3840x2160 2560x1440 1920x1080 1366x768 1920x1200 1280x1024; do
        python3 "$top/scripts/gen-wallpaper.py" "${size%x*}" "${size#*x}" >"$tmp/wp.svg"
        rsvg-convert "$tmp/wp.svg" -o "$wp/images/$size.png"
    done
    python3 "$top/scripts/gen-wallpaper.py" 1920 1080 >"$tmp/wp.svg"
    rsvg-convert -w 400 -h 225 "$tmp/wp.svg" -o "$wp/screenshot.png"

    mkdir -p "$lnf/splash/images" "$lnf/previews"
    rsvg-convert -w 320 -h 320 "$top/assets/logo.svg" -o "$lnf/splash/images/logo.png"
    rsvg-convert -w 600 -h 338 "$tmp/wp.svg" -o "$lnf/previews/preview.png"

    rsvg-convert -w 192 -h 192 "$top/assets/logo.svg" -o "$d/usr/share/plymouth/themes/bastix/logo.png"
    rm -rf "$tmp"
}

for src in "$top"/packages/*/; do
    name=$(basename "$src")
    d=$stage/$name
    mkdir -p "$d"
    if [[ -d $src/root ]]; then cp -a "$src/root/." "$d/"; fi
    cp -a "$src/DEBIAN" "$d/DEBIAN"
    [[ $name == bastix-theme ]] && theme_assets "$d"

    # Version
    grep -rlZ '@VERSION@' "$d" | xargs -0 -r sed -i "s/@VERSION@/$version/g"

    # Documentation Debian minimale
    doc=$d/usr/share/doc/$name
    mkdir -p "$doc"
    install -m644 "$top/packaging/copyright" "$doc/copyright"
    printf '%s (%s) trixie; urgency=medium\n\n  * Version %s.\n\n -- Bastix <bastix@example.invalid>  %s\n' \
        "$name" "$version" "$version" "$date_rfc" | gzip -9n >"$doc/changelog.gz"

    # Droits : 644/755 partout, exécutables et sudoers à part
    find "$d" -type d -exec chmod 0755 {} +
    find "$d" -type f -exec chmod 0644 {} +
    for x in "$d"/usr/bin/* "$d"/usr/sbin/* "$d"/DEBIAN/{preinst,postinst,prerm,postrm}; do
        [[ -e $x ]] && chmod 0755 "$x"
    done
    if [[ -d $d/etc/sudoers.d ]]; then chmod 0440 "$d"/etc/sudoers.d/*; fi

    # Fichiers de configuration et sommes de contrôle
    if [[ -d $d/etc ]]; then
        (cd "$d" && find etc -type f | sort | sed 's|^|/|') >"$d/DEBIAN/conffiles"
    fi
    (cd "$d" && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort \
        | xargs -r md5sum) >"$d/DEBIAN/md5sums"
    size=$(du -sk --exclude=DEBIAN "$d" | cut -f1)
    sed -i "/^Architecture:/a Installed-Size: $size" "$d/DEBIAN/control"

    dpkg-deb --root-owner-group -Zxz --build "$d" "$out/${name}_${version}_all.deb" >/dev/null
    echo "construit : $out/${name}_${version}_all.deb"
done
