#!/usr/bin/env bash
# Exporte Linux et Windows, puis prépare les deux archives à envoyer. Remplace celles d'avant.
set -e
cd "$(dirname "$0")/.."
G="${GODOT:-$HOME/.local/opt/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64}"
"$G" --headless --path jeu --export-release Linux ../livraison/linux/NIVEAU.x86_64
"$G" --headless --path jeu --export-release Windows ../livraison/windows/NIVEAU.exe
python3 - <<'P'
import tarfile, zipfile
def anonyme(i):          # pas de nom d'utilisateur dans l'archive
    i.uid = i.gid = 0
    i.uname = i.gname = ""
    return i
textes = [("livraison/LISEZ-MOI.txt", "LISEZ-MOI.txt"), ("CREDITS.md", "CREDITS.md")]
with tarfile.open("livraison/NIVEAU-linux.tar.gz", "w:gz", compresslevel=6) as t:   # garde le droit d'exécution
    for a, b in [("livraison/linux/NIVEAU.x86_64", "NIVEAU.x86_64")] + textes:
        t.add(a, "NIVEAU/" + b, filter=anonyme)
with zipfile.ZipFile("livraison/NIVEAU-windows.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for a, b in [("livraison/windows/NIVEAU.exe", "NIVEAU.exe")] + textes:
        z.write(a, "NIVEAU/" + b)
P
ls -lh livraison/*.zip livraison/*.gz
