#!/usr/bin/env python3
"""Vérifications statiques des fichiers Bastix (sans construire l'image)."""
import configparser
import json
import pathlib
import re
import sys
import xml.dom.minidom

TOP = pathlib.Path(__file__).resolve().parent.parent
PKG = TOP / "packages"
errors = []


def check(cond, msg):
    if not cond:
        errors.append(msg)


# JSON
for f in list(PKG.rglob("*.json")):
    try:
        json.loads(f.read_text())
    except ValueError as e:
        errors.append(f"JSON invalide : {f.relative_to(TOP)} ({e})")

# XML (fontconfig)
for f in PKG.rglob("*.conf"):
    if f.read_text().lstrip().startswith("<?xml"):
        try:
            xml.dom.minidom.parse(str(f))
        except Exception as e:  # noqa: BLE001
            errors.append(f"XML invalide : {f.relative_to(TOP)} ({e})")

# Fichiers INI de KDE, SDDM, Plymouth, repart
ini = [*PKG.rglob("*.colors"), *PKG.rglob("*.plymouth"),
       *(PKG / "bastix-theme/root/etc/xdg").iterdir(),
       *(PKG / "bastix-theme/root/etc/sddm.conf.d").iterdir(),
       *(PKG / "bastix-installer/root/usr/share/bastix/repart.d").iterdir(),
       *(TOP / "mkosi/mkosi.repart").iterdir()]
for f in ini:
    # strict=False : systemd accepte les clés répétées (CopyFiles=…).
    cp = configparser.ConfigParser(interpolation=None, strict=False)
    cp.optionxform = str
    try:
        cp.read_string(f.read_text())
    except configparser.Error as e:
        errors.append(f"INI invalide : {f.relative_to(TOP)} ({e})")
for f in [*(PKG / "bastix-installer/root/usr/share/bastix/repart.d").iterdir(),
          *(TOP / "mkosi/mkosi.repart").iterdir()]:
    check("[Partition]" in f.read_text(), f"repart sans [Partition] : {f.relative_to(TOP)}")

# sysctl : « clé = valeur » uniquement
for f in PKG.rglob("sysctl.d/*.conf"):
    for n, line in enumerate(f.read_text().splitlines(), 1):
        s = line.strip()
        if s and not s.startswith("#"):
            check(re.fullmatch(r"[a-z0-9_.]+ = \S+", s) is not None,
                  f"ligne sysctl invalide {f.relative_to(TOP)}:{n} : {s}")

# Le durcissement du noyau est identique sur la clé live et le poste installé
hard = (PKG / "bastix-hardening/root/usr/lib/bastix/cmdline-hardening").read_text().split()
mk = re.search(r"^KernelCommandLine=(.*)$", (TOP / "mkosi/mkosi.conf").read_text(), re.M)
check(mk is not None, "KernelCommandLine absent de mkosi.conf")
if mk:
    missing = [o for o in hard if o not in mk.group(1).split()]
    check(not missing, f"options absentes de mkosi.conf : {' '.join(missing)}")

# Script Plymouth : accolades et parenthèses équilibrées
ps = (PKG / "bastix-theme/root/usr/share/plymouth/themes/bastix/bastix.script").read_text()
code = re.sub(r'"[^"]*"', '""', re.sub(r"#.*", "", ps))
check(code.count("{") == code.count("}"), "bastix.script : accolades déséquilibrées")
check(code.count("(") == code.count(")"), "bastix.script : parenthèses déséquilibrées")

# Contrôle des paquets
for ctl in PKG.glob("*/DEBIAN/control"):
    text = ctl.read_text()
    name = ctl.parent.parent.name
    check(f"Package: {name}\n" in text, f"{name} : champ Package incorrect")
    check("Version: @VERSION@\n" in text, f"{name} : la version doit être @VERSION@")
    for dep in re.findall(r"(bastix-[a-z]+)( \([^)]*\))?", text.split("Depends:", 1)[-1].split("\n")[0]):
        check(dep[1] == " (= @VERSION@)", f"{name} : dépendance {dep[0]} non figée à @VERSION@")
    deps_line = [l for l in text.splitlines() if l.startswith("Depends:")]
    check(len(deps_line) <= 1 and "\n " not in text.split("Description:")[0],
          f"{name} : Depends doit tenir sur une ligne")

# Le marqueur live ne doit jamais partir dans un paquet
for f in PKG.rglob("*"):
    check(not (f.is_file() and "etc/bastix/live" in str(f)), f"marqueur live dans un paquet : {f}")

if errors:
    print("\n".join(f"ÉCHEC  {e}" for e in errors))
    sys.exit(1)
print("check_files : OK")
