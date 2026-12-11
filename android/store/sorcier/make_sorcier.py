"""Fabrique assets/personnages/Sorcier.glb (à lancer depuis le dossier android/ : python3 store/sorcier/make_sorcier.py).
Un mage low-poly rigué sur le squelette Rig_Medium de KayKit (CC0).
Les os et leurs noms sont copiés de Mage.glb : les animations du jeu (Rig_Medium/Skeleton3D) s'appliquent telles quelles.
Les couleurs sont dans COLOR_0 (aucune texture : rien à extraire à l'import Godot)."""
import sys, json, struct, copy
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glbio import load, world
from geo import *

SRC = 'assets/KayKit_Adventurers_2.0_FREE/Characters/gltf/Mage.glb'
OUT = sys.argv[1] if len(sys.argv) > 1 else 'assets/personnages/Sorcier.glb'

src, _ = load(SRC)
nodes = copy.deepcopy(src['nodes'])
skin_joints = src['skins'][0]['joints']
J = {nodes[i]['name']: k for k, i in enumerate(skin_joints)}     # nom d'os -> indice dans le skin
W = world(src)

def lin(h):
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)

PAL = dict(
    skin='#C58A5F', skin_dark='#A86F4A', hair='#8E3E1F', tunic='#6DBBA6', coral='#D8705A', scarf='#93D5C6',
    belt='#5E3B26', metal='#34322F', leather='#7A4C33', trousers='#8A8379', wrap='#E4DCB6', boot='#B07B76',
    sole='#3F2B20', eye='#1E1A18', mouth='#8E4638', potion='#7BE0A4', cream='#EFE6C8', hemcol='#EE8D6B',
)
parts = []   # (Part, couleur)
gem_part = Part('gem')

def P(color):
    p = Part('main'); p.color = lin(PAL[color]); parts.append(p); return p

X = np.array([1., 0, 0]); Y = np.array([0, 1., 0]); Z = np.array([0, 0, 1.])
def ring(y, rx, rz, j0, j1=None, w=0.0, cx=0.0, cz=0.0):
    return dict(c=(cx, y, cz), u=X, v=Z, ru=rx, rv=rz, j=(J[j0], J[j1 or j0]), w=w)

# ---------------------------------------------------------------- torse (tunique turquoise)
tunic = P('tunic')
loft(tunic, [ring(.40, .172, .12, 'hips'), ring(.55, .165, .115, 'hips', 'spine', .6), ring(.68, .165, .115, 'spine'),
             ring(.85, .175, .118, 'spine', 'chest', .5), ring(1.00, .20, .125, 'chest'), ring(1.14, .215, .13, 'chest'),
             ring(1.20, .15, .105, 'chest')], n=10, caps=(True, True), ref=(0, .8, 0))
# V du col (peau) et lacets
vneck = P('skin')
for sgn in (1,):
    vneck.tri([(-.075, 1.205, .128), (0, .93, .136), (.075, 1.205, .128)], [J['chest']] * 3, [0] * 3)
for y, hw in ((1.11, .052), (1.045, .042), (.985, .03)):
    box(P('cream'), (0, y, .139), (hw * 2, .009, .006), J['chest'])
# fausses fesses : tabliers avant/arrière
for z in (.138, -.138):
    box(tunic, (0, .49, z), (.27, .27, .022), J['hips'])
    box(P('hemcol'), (0, .375, z), (.27, .035, .03), J['hips'])
# pagne corail + ceinture
sash = P('coral')
loft(sash, [ring(.56, .172, .122, 'hips', 'spine', .6), ring(.665, .172, .122, 'spine')], n=10, caps=(False, False), ref=(0, .6, 0))
beltp = P('belt')
loft(beltp, [ring(.615, .178, .128, 'spine'), ring(.65, .178, .128, 'spine')], n=10, caps=(False, False), ref=(0, .63, 0))
box(P('metal'), (0, .633, .132), (.065, .052, .022), J['spine'])
box(P('leather'), (-.165, .595, .045), (.065, .095, .075), J['hips'])          # sacoche
box(P('belt'), (-.165, .632, .045), (.07, .03, .08), J['hips'])
pot = P('potion')
loft(pot, [dict(c=(-.19, .655, .105), u=X, v=Z, ru=.022, rv=.022, j=(J['spine'],) * 2, w=0),
           dict(c=(-.19, .715, .105), u=X, v=Z, ru=.022, rv=.022, j=(J['spine'],) * 2, w=0)], n=7)
box(P('leather'), (-.19, .725, .105), (.024, .02, .024), J['spine'])            # bouchon
# mantelet corail (ouvert devant)
mant = P('coral')
loft(mant, [ring(1.225, .235, .155, 'chest'), ring(1.125, .29, .182, 'chest'), ring(1.02, .285, .178, 'chest')],
     n=15, closed=False, a0=0, arc=(0.55, 2 * np.pi - 0.55), ref=(0, 1.1, 0))
loft(P('hemcol'), [ring(1.035, .288, .181, 'chest'), ring(1.02, .288, .181, 'chest')],
     n=15, closed=False, arc=(0.55, 2 * np.pi - 0.55), ref=(0, 1.1, 0))
# écharpe
sc = P('scarf')
loft(sc, [ring(1.185, .1, .095, 'chest'), ring(1.23, .096, .092, 'chest', 'head', .5), ring(1.27, .088, .085, 'head')], n=10)
box(sc, (.05, 1.10, .165), (.07, .22, .02), J['chest'], rot=rotz(-7))
box(sc, (.035, 1.19, .115), (.06, .05, .04), J['chest'])
# cou
loft(P('skin'), [ring(1.17, .058, .058, 'chest'), ring(1.24, .056, .056, 'chest', 'head', .5), ring(1.31, .052, .052, 'head')], n=8)

# ---------------------------------------------------------------- tête (proportions « jeu pour enfants » : grosse tête)
S = 1.3                                              # échelle de la tête par rapport à un personnage réaliste
BASE_C = np.array([0, 1.405, .005])
HC = np.array([0, 1.405 + .155 * (S - 1), .005]); HR = np.array([.13, .155, .14]) * S
def H(x, y, z): return (HC[0] + x * S, HC[1] + (y - BASE_C[1]) * S, HC[2] + (z - BASE_C[2]) * S)
def Hs(sx, sy, sz): return (sx * S, sy * S, sz * S)
def sphere_rings(c, r, t0, t1, k, j='head'):
    out = []
    for t in np.linspace(t0, t1, k):
        out.append(dict(c=(c[0], c[1] + r[1] * np.cos(t), c[2]), u=X, v=Z, ru=max(r[0] * np.sin(t), 1e-4),
                        rv=max(r[2] * np.sin(t), 1e-4), j=(J[j], J[j]), w=0))
    return out
loft(P('skin'), sphere_rings(HC, HR, 0, np.pi, 8), n=10, caps=(False, False))
hr = HR * 1.07; hc = HC + np.array([0, .012 * S, -.012 * S])
loft(P('hair'), sphere_rings(hc, hr, 0, .95, 4), n=10, caps=(True, False), ref=tuple(HC))
loft(P('hair'), sphere_rings(hc, hr, .95, 1.85, 5), n=11, closed=False, arc=(1.2, 2 * np.pi - 1.2), ref=tuple(HC))
for x, y, rt in ((-.058, 1.51, 8), (0, 1.517, 0), (.058, 1.51, -8)):
    box(P('hair'), H(x, y, .108), Hs(.058, .036, .036), J['head'], rot=rotz(rt))
box(P('hair'), H(.015, 1.565, .06), Hs(.08, .04, .09), J['head'], rot=rotx(-20))
for sx in (-1, 1):
    box(P('skin'), H(sx * .133, 1.405, -.005), Hs(.024, .055, .04), J['head'])            # oreilles
    box(P('eye'), H(sx * .052, 1.425, .128), Hs(.02, .028, .014), J['head'])             # yeux
    box(P('hair'), H(sx * .052, 1.466, .13), Hs(.044, .01, .012), J['head'], rot=rotz(-sx * 6))  # sourcils
box(P('skin_dark'), H(0, 1.39, .145), Hs(.034, .046, .038), J['head'])                    # nez
box(P('mouth'), H(0, 1.343, .126), Hs(.05, .009, .012), J['head'])

# ---------------------------------------------------------------- bras
def arm_ring(s, x, ru, rv, j0, j1=None, w=0.0, cy=1.107, cz=0.0):
    return dict(c=(s * x, cy, cz), u=Y, v=Z, ru=ru, rv=rv, j=(J[j0], J[j1 or j0]), w=w)
for s, sd in ((1, 'l'), (-1, 'r')):
    ua, la, wr, hd = 'upperarm.' + sd, 'lowerarm.' + sd, 'wrist.' + sd, 'hand.' + sd
    skin = P('skin')
    loft(skin, [arm_ring(s, .17, .062, .062, ua), arm_ring(s, .30, .06, .06, ua), arm_ring(s, .40, .055, .055, ua),
                arm_ring(s, .454, .053, .053, ua, la, .5, cz=-.007), arm_ring(s, .52, .05, .05, la, cz=-.01),
                arm_ring(s, .64, .045, .045, la), arm_ring(s, .713, .04, .04, la, wr, .5)], n=8, caps=(False, False),
         ref=(s * .4, 1.107, 0))
    loft(skin, [arm_ring(s, .713, .032, .042, wr, hd, .5), arm_ring(s, .79, .03, .046, hd),
                arm_ring(s, .85, .022, .036, hd), arm_ring(s, .875, .012, .02, hd)], n=8, caps=(True, True), ref=(s * .8, 1.107, 0))
    box(skin, (s * .80, 1.083, .045), (.045, .018, .05), J[hd], rot=rotz(0))       # pouce
    br = P('leather')
    loft(br, [arm_ring(s, .53, .063, .063, la), arm_ring(s, .70, .053, .053, la)], n=8, caps=(True, True), ref=(s * .6, 1.107, 0))
    for x in (.575, .615, .655):
        box(gem_part, (s * x, 1.107 + .062, -.005), (.022, .012, .026), J[la])

# ---------------------------------------------------------------- jambes
def leg_ring(s, y, r, j0, j1=None, w=0.0, rz=None):
    z = np.interp(y, [.145, .292, .6], [-.019, .008, 0.0])
    return dict(c=(s * .171, y, z), u=X, v=Z, ru=r, rv=rz or r, j=(J[j0], J[j1 or j0]), w=w)
for s, sd in ((1, 'l'), (-1, 'r')):
    ul, ll, ft = 'upperleg.' + sd, 'lowerleg.' + sd, 'foot.' + sd
    loft(P('trousers'), [leg_ring(s, .57, .112, 'hips'), leg_ring(s, .519, .114, 'hips', ul, .5), leg_ring(s, .45, .108, ul),
                         leg_ring(s, .36, .1, ul), leg_ring(s, .292, .097, ul, ll, .5), leg_ring(s, .26, .1, ll),
                         leg_ring(s, .235, .088, ll)], n=9, caps=(True, True), ref=(s * .171, .4, 0))
    loft(P('wrap'), [leg_ring(s, .245, .076, ll), leg_ring(s, .165, .074, ll)], n=8, caps=(False, False), ref=(s * .171, .2, 0))
    loft(P('boot'), [leg_ring(s, .185, .082, ll), leg_ring(s, .11, .087, ll, ft, .6), leg_ring(s, .04, .092, ft, rz=.1)],
         n=9, caps=(True, False), ref=(s * .171, .1, 0))
    box(P('boot'), (s * .171, .047, .075), (.145, .085, .25), J[ft])
    box(P('boot'), (s * .171, .045, .195), (.12, .065, .06), J[ft])
    box(P('sole'), (s * .171, .011, .07), (.152, .022, .29), J[ft])

# ---------------------------------------------------------------- export GLB
def gather(items):
    pos, nor, col, jts, wts = [], [], [], [], []
    for part, color in items:
        for p, j, w in zip(part.pos, part.j, part.w):
            n = np.cross(p[1] - p[0], p[2] - p[0]); ln = np.linalg.norm(n)
            if ln < 1e-12: continue
            n = n / ln
            for k in range(3):
                pos.append(p[k]); nor.append(n); col.append([*color, 1.0])
                jts.append([j[k][0], j[k][1], 0, 0]); wts.append([1 - w[k], w[k], 0, 0])
    return [np.array(a, np.float32) for a in (pos, nor, col)] + [np.array(jts, np.uint8), np.array(wts, np.float32)]

prims = [gather([(p, p.color) for p in parts]), gather([(gem_part, lin('#D42A2A'))])]
blob = bytearray(); views = []; accs = []
def add(arr, target=None):
    while len(blob) % 4: blob.append(0)
    views.append(dict(buffer=0, byteOffset=len(blob), byteLength=arr.nbytes, **({'target': target} if target else {})))
    blob.extend(arr.tobytes()); return len(views) - 1
def acc(arr, ctype, typ, target=None, minmax=False, normalized=False):
    a = dict(bufferView=add(arr, target), componentType=ctype, count=len(arr), type=typ)
    if minmax: a['min'] = [float(x) for x in arr.min(0)]; a['max'] = [float(x) for x in arr.max(0)]
    if normalized: a['normalized'] = True
    accs.append(a); return len(accs) - 1

ibm = np.array([np.linalg.inv(W[i]).T for i in skin_joints], np.float32)     # glTF : colonnes
ibm_acc = acc(ibm.reshape(-1, 16), 5126, 'MAT4')
primitives = []
for mi, (pos, nor, col, jts, wts) in enumerate(prims):
    idx = np.arange(len(pos), dtype=np.uint32 if len(pos) > 65535 else np.uint16)
    primitives.append(dict(attributes=dict(
        POSITION=acc(pos, 5126, 'VEC3', 34962, True), NORMAL=acc(nor, 5126, 'VEC3', 34962),
        COLOR_0=acc(col, 5126, 'VEC4', 34962), JOINTS_0=acc(jts, 5121, 'VEC4', 34962),
        WEIGHTS_0=acc(wts, 5126, 'VEC4', 34962)),
        indices=acc(idx, 5125 if idx.dtype == np.uint32 else 5123, 'SCALAR', 34963), material=mi, mode=4))
    print('primitive', mi, 'sommets', len(pos), 'triangles', len(pos) // 3)

body_node = len(nodes); nodes.append(dict(name='Sorcier_Body', mesh=0, skin=0))
rig = next(n for n in nodes if n.get('name') == 'Rig_Medium'); rig['children'] = [body_node] + rig['children']
# on retire les anciens noeuds-mesh de KayKit (indices >= nombre d'os) et on garde les os dans l'ordre
keep = [i for i, n in enumerate(nodes) if 'mesh' not in n or n['name'] == 'Sorcier_Body']
remap = {old: new for new, old in enumerate(keep)}
new_nodes = []
for i in keep:
    n = copy.deepcopy(nodes[i])
    if 'children' in n: n['children'] = [remap[c] for c in n['children'] if c in remap]
    new_nodes.append(n)
skin = dict(inverseBindMatrices=ibm_acc, joints=[remap[i] for i in skin_joints], name='Rig_Medium')
rig_i = next(i for i, n in enumerate(new_nodes) if n.get('name') == 'Rig_Medium')
gltf = dict(asset=dict(version='2.0', generator='Atelier_lecture - Sorcier (genere par code, CC0)'),
            scene=0, scenes=[dict(nodes=[rig_i])], nodes=new_nodes, skins=[skin],
            meshes=[dict(name='Sorcier_Body', primitives=primitives)],
            materials=[dict(name='sorcier', doubleSided=True, pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0.0, roughnessFactor=0.85)),
                       dict(name='gemme', pbrMetallicRoughness=dict(baseColorFactor=[*lin('#D42A2A'), 1], metallicFactor=0.0, roughnessFactor=0.3), emissiveFactor=[0.55, 0.03, 0.03])],
            accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(blob))])
js = json.dumps(gltf, separators=(',', ':')).encode()
js += b' ' * (-len(js) % 4)
while len(blob) % 4: blob.append(0)
out = b'glTF' + struct.pack('<II', 2, 12 + 8 + len(js) + 8 + len(blob)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob)
open(OUT, 'wb').write(out)
print('écrit', OUT, len(out) // 1024, 'Ko')
