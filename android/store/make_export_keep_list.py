#!/usr/bin/env python3
"""Fabrique addons/slim_export/keep_assets.txt : la liste des fichiers 3D des packs d'assets réellement utilisés.

À relancer (depuis le dossier android/) chaque fois qu'on ajoute un modèle 3D venant d'un pack :
    python3 store/make_export_keep_list.py

Principe : un modèle (.gltf / .glb) est « utilisé » si son nom (avec ou sans extension) apparaît entre guillemets dans
un script de scripts/. On y ajoute les fichiers qu'un .gltf réclame (.bin, textures). Tout le reste des packs est
ignoré à l'export par addons/slim_export (le projet garde tous les fichiers, seul l'AAB est allégé).
Un nom trouvé « en trop » ne gêne pas (on garde un peu trop) ; un nom construit à la volée (« tree_%d ») ne serait
pas vu : le test tests/export_tests.gd et l'aperçu de la taille de l'AAB servent de garde-fou.
"""
import json
import os
import re
import struct

PACKS = [
    "KayKit_Adventurers_2.0_FREE",
    "KayKit_Character_Animations_1.1",
    "KayKit_Dungeon_Pack_1.1_FREE",
    "KayKit_Medieval_Hexagon_Pack_1.0_FREE",
    "KayKit_Skeletons_1.1_FREE",
    "Pirate Kit - Nov 2023",
    "Ultimate Monsters",
    "Ultimate Space Kit - March 2023",
    "stylized_Nature_kit",
    "buggy",
]
OUT = "addons/slim_export/keep_assets.txt"


def script_names():
    names = set()
    for root, _, files in os.walk("scripts"):
        for f in files:
            if f.endswith(".gd"):
                text = open(os.path.join(root, f), encoding="utf8").read()
                for tok in re.findall(r'"([^"\n]+)"', text):
                    base = tok.split("/")[-1]
                    names.add(base)
                    names.add(os.path.splitext(base)[0])
    return names


def external_uris(path):
    if path.endswith(".gltf"):
        data = json.load(open(path, encoding="utf8"))
    else:
        with open(path, "rb") as f:
            f.read(12)
            length, _ = struct.unpack("<II", f.read(8))
            data = json.loads(f.read(length))
    for key in ("buffers", "images"):
        for entry in data.get(key, []):
            uri = entry.get("uri")
            if uri and not uri.startswith("data:"):
                yield os.path.normpath(os.path.join(os.path.dirname(path), uri.replace("%20", " "))).replace("\\", "/")


def main():
    names = script_names()
    keep = set()
    for pack in PACKS:
        for root, _, files in os.walk("assets/" + pack):
            for f in files:
                if f.endswith((".gltf", ".glb", ".fbx")) and (f in names or os.path.splitext(f)[0] in names):
                    path = os.path.join(root, f).replace("\\", "/")
                    keep.add(path)

                    if f.endswith((".gltf", ".glb")):
                        for dep in external_uris(path):
                            keep.add(dep)

                        # Godot extrait les textures embarquées du modèle en fichiers
                        # « <Modele>_<texture>.png » posés à côté du .glb/.gltf. Ce sont eux que
                        # la scène importée recharge à l'exécution : sans eux, le personnage est
                        # introuvable dans l'appli publiée (l'éditeur, lui, les a sous la main).
                        stem = os.path.splitext(f)[0]
                        for sibling in os.listdir(root):
                            if sibling.startswith(stem + "_") and sibling.lower().endswith((".png", ".jpg", ".jpeg")):
                                keep.add(os.path.join(root, sibling).replace("\\", "/"))

    missing = [k for k in keep if not os.path.exists(k)]
    if missing:
        raise SystemExit("Dépendances introuvables : %s" % missing)

    with open(OUT, "w", encoding="utf8", newline="\n") as out:
        out.write("# Généré par store/make_export_keep_list.py : ne pas modifier à la main.\n")
        for path in sorted(keep):
            out.write("res://%s\n" % path)

    total = sum(os.path.getsize(k) for k in keep)
    print("%d fichiers gardés (%.1f Mo) -> %s" % (len(keep), total / 1e6, OUT))


if __name__ == "__main__":
    main()
