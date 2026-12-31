#!/usr/bin/env bash
# Tous les tests, en parallèle et sans écran. --fixed-fps 60 : même calcul, sans attendre le temps réel.
cd "$(dirname "$0")/.." || exit 2
G="${GODOT:-$HOME/.local/opt/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64}"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pids=()
timeout 60 "$G" --headless --path jeu --script res://essais/tests.gd >"$T/0" 2>&1 & pids+=($!)
for p in cuisine bibliotheque chambre grenier; do for c in lente normale rapide; do
  ( timeout 60 "$G" --headless --fixed-fps 60 --path jeu -- --autotest --piece=$p --courant=$c >"$T/$p-$c" 2>&1
    k=$?; echo "$p $c : code $k" >>"$T/$p-$c"; grep -q "est traversé" "$T/$p-$c" && [ $k = 0 ] ) & pids+=($!)
done; done
for a in clavier manette; do
  timeout 60 "$G" --headless --fixed-fps 60 --path jeu --script res://essais/parcours.gd -- --appareil=$a --sauvegarde=user://parcours_$a.json >"$T/z-$a" 2>&1 & pids+=($!)
done
r=0; for p in "${pids[@]}"; do wait "$p" || r=1; done
cat "$T"/* | grep -v '^Godot Engine\|^$'
grep -q 'ERROR' "$T"/* && r=1
[ $r = 0 ] && echo "TOUT PASSE" || echo "IL Y A UN ÉCHEC"
exit $r
