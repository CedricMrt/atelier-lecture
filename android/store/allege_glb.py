"""Réécrit un .glb en réduisant la taille de ses images embarquées (256 px par défaut).

Le buggy est affiché sur environ 235 pixels de large : ses 28 textures de 2048 px et ses 68 de
1024 px ne servaient à rien et pesaient 37 Mo dans l'AAB (40 Mo bruts) pour 16 700 triangles.
Réécrit, le modèle passe de 18,4 à 3,9 Mo, et ses ressources importées de 33 à 6 Mo.

À relancer (depuis android/) si le modèle d'origine est retéléchargé :
    python3 store/allege_glb.py assets/buggy/Mini_Dune_Buggy.glb
Puis rouvrir le projet dans Godot, qui réimporte le modèle (les PNG extraits à côté sont
regénérés par l'import). Vérifier le rendu en jeu : le buggy doit rester net à l'écran.
"""
import io
import json
import struct
import sys
import pathlib
from PIL import Image

MAX = 256
CHEMIN = pathlib.Path(sys.argv[1])
raw = CHEMIN.read_bytes()

magic, version, length = struct.unpack("<III", raw[:12])
assert magic == 0x46546C67, "ce n'est pas un GLB"
pos = 12
chunks = []
while pos < len(raw):
    taille, type_chunk = struct.unpack("<II", raw[pos:pos + 8])
    chunks.append((type_chunk, raw[pos + 8:pos + 8 + taille]))
    pos += 8 + taille

json_chunk = next(c for t, c in chunks if t == 0x4E4F534A)
bin_chunk = next((c for t, c in chunks if t == 0x004E4942), b"")
gltf = json.loads(json_chunk)
base = 20 + len(json_chunk) + 8   # debut reel des donnees du BIN

vues = gltf.get("bufferViews", [])
images_par_vue = {img["bufferView"]: img for img in gltf.get("images", []) if "bufferView" in img}

sortie = bytearray()
nouvelles = {}
for index, vue in enumerate(vues):
    debut = base + vue.get("byteOffset", 0)
    donnees = raw[debut:debut + vue["byteLength"]]

    if index in images_par_vue:
        try:
            with Image.open(io.BytesIO(donnees)) as im:
                if max(im.size) > MAX:
                    ratio = MAX / max(im.size)
                    im = im.resize((max(1, round(im.width * ratio)), max(1, round(im.height * ratio))),
                                   Image.Resampling.LANCZOS)
                tampon = io.BytesIO()
                im.save(tampon, "PNG", optimize=True)
                donnees = tampon.getvalue()
                images_par_vue[index]["mimeType"] = "image/png"
        except Exception as erreur:
            print("image %d gardee telle quelle (%s)" % (index, erreur))

    while len(sortie) % 4:
        sortie.append(0)
    vue["byteOffset"] = len(sortie)
    vue["byteLength"] = len(donnees)
    sortie.extend(donnees)

while len(sortie) % 4:
    sortie.append(0)

gltf["buffers"][0]["byteLength"] = len(sortie)
gltf["buffers"][0].pop("uri", None)

texte = json.dumps(gltf, separators=(",", ":")).encode("utf8")
while len(texte) % 4:
    texte += b" "

total = 12 + 8 + len(texte) + 8 + len(sortie)
entete = struct.pack("<III", 0x46546C67, 2, total)
bloc_json = struct.pack("<II", len(texte), 0x4E4F534A) + texte
bloc_bin = struct.pack("<II", len(sortie), 0x004E4942) + bytes(sortie)

CHEMIN.write_bytes(entete + bloc_json + bloc_bin)
print("%s : %.1f Mo -> %.1f Mo" % (CHEMIN.name, len(raw) / 1e6, (entete.__len__() + len(bloc_json) + len(bloc_bin)) / 1e6))