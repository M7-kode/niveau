"""Résume le journal des essais : où les joueurs coulent, et combien d'essais il leur faut.
Lancer : python3 outils/bilan.py [journal.csv ...]   (sans argument : le journal de cet ordinateur)"""
import csv
import sys
from collections import Counter, defaultdict
from pathlib import Path

ICI = Path.home() / ".local/share/godot/app_userdata/NIVEAU/niveau_journal.csv"
ORDRE = ["cuisine", "bibliotheque", "chambre", "grenier"]


def resumer(chemins):
    essais = defaultdict(list)
    premiers = defaultdict(list)          # pièce -> essais avant la première réussite, un par fichier
    for c in chemins:
        vus = Counter()
        reussis = set()
        with open(c, encoding="utf-8") as f:
            for ligne in csv.DictReader(f, delimiter=";"):
                p = ligne["piece"]
                essais[p].append(ligne)
                if p not in reussis:
                    vus[p] += 1
                    if ligne["resultat"] == "réussite":
                        reussis.add(p)
                        premiers[p].append(vus[p])
    for p in sorted(essais, key=lambda q: ORDRE.index(q) if q in ORDRE else 9):
        e = essais[p]
        ok = sum(x["resultat"] == "réussite" for x in e)
        print(f"\n{p} : {len(e)} essais, {ok} réussites ({100 * ok // len(e)} %)")
        if premiers[p]:
            print("  essais avant la première réussite :", ", ".join(map(str, premiers[p])))
        for cause, n in Counter(x["resultat"] for x in e if x["resultat"] != "réussite").most_common(4):
            print(f"  {n:3d} x {cause}")


if __name__ == "__main__":
    fichiers = [Path(a) for a in sys.argv[1:]] or [ICI]
    manquants = [str(f) for f in fichiers if not f.exists()]
    if manquants:
        sys.exit("Introuvable : " + ", ".join(manquants))
    resumer(fichiers)
