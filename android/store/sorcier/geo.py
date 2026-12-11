"""Petite boîte à outils de géométrie low-poly (ombrage à facettes) pour fabriquer un personnage rigué."""
import numpy as np

class Part:
    """Liste de triangles : pos (n,3,3), joints (n,3,2) int, poids du 2e os (n,3)."""
    def __init__(self, material):
        self.material = material
        self.pos = []; self.j = []; self.w = []

    def tri(self, p, j, w):
        j = [(x, x) if np.isscalar(x) else tuple(x) for x in j]
        self.pos.append(np.array(p, float)); self.j.append(np.array(j, int)); self.w.append(np.array(w, float))

def _perp(axis, hint):
    axis = axis / np.linalg.norm(axis)
    u = np.cross(hint, axis)
    if np.linalg.norm(u) < 1e-6:
        u = np.cross(np.array([1., 0, 0]), axis)
    u /= np.linalg.norm(u)
    v = np.cross(axis, u)
    return u, v

def ring_points(c, u, v, ru, rv, n, a0=0.0, arc=None):
    if arc is None:
        angs = a0 + np.arange(n) * 2 * np.pi / n
    else:
        angs = np.linspace(arc[0], arc[1], n)
    return [np.array(c) + u * ru * np.sin(a) + v * rv * np.cos(a) for a in angs]
# convention : angle 0 = direction v (ici +Z, vers l'avant), sin -> u (ici +X)

def _orient(part, start, ref):
    """Retourne les triangles ajoutés depuis `start` dont la normale regarde vers `ref`."""
    for k in range(start, len(part.pos)):
        p = part.pos[k]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        if np.dot(n, p.mean(0) - ref) < 0:
            part.pos[k] = p[[0, 2, 1]]; part.j[k] = part.j[k][[0, 2, 1]]; part.w[k] = part.w[k][[0, 2, 1]]

def loft(part, rings, n=8, closed=True, caps=(True, True), ref=None, a0=0.0, arc=None, ref_mode='centroid'):
    """rings : liste de dict(c, u, v, ru, rv, j=(j0,j1), w). Anneaux successifs reliés par des facettes."""
    start = len(part.pos)
    pts = []
    for r in rings:
        P = ring_points(r['c'], r['u'], r['v'], r['ru'], r['rv'], n, a0, arc)
        pts.append(P)
    m = n if closed else n - 1
    def vert(ri, k):
        r = rings[ri]; return pts[ri][k % n], r['j'], r['w']
    for ri in range(len(rings) - 1):
        for k in range(m):
            a, b, c2, d = vert(ri, k), vert(ri, k + 1), vert(ri + 1, k + 1), vert(ri + 1, k)
            for t in ((a, b, c2), (a, c2, d)):
                part.tri([x[0] for x in t], [x[1] for x in t], [x[2] for x in t])
    if closed:
        for side, ri in ((0, 0), (1, len(rings) - 1)):
            if not caps[side]: continue
            r = rings[ri]
            for k in range(n):
                a, b = vert(ri, k), vert(ri, k + 1)
                ctr = (np.array(r['c']), r['j'], r['w'])
                part.tri([ctr[0], a[0], b[0]], [ctr[1], a[1], b[1]], [ctr[2], a[2], b[2]])
    if ref is None:
        allp = np.concatenate([p for p in part.pos[start:]])
        ref = allp.mean(0)
    _orient(part, start, np.array(ref, float))

def box(part, center, size, j, w=0.0, rot=None):
    cx, cy, cz = center; sx, sy, sz = size
    start = len(part.pos)
    corners = np.array([[sx, sy, sz] if False else [x * sx / 2, y * sy / 2, z * sz / 2] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])
    if rot is not None:
        corners = corners @ np.array(rot).T
    corners = corners + np.array(center)
    faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    for f in faces:
        for t in ((f[0], f[1], f[2]), (f[0], f[2], f[3])):
            part.tri([corners[i] for i in t], [j] * 3, [w] * 3)
    _orient(part, start, np.array(center, float))

def rotz(deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])

def rotx(deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])

def roty(deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
