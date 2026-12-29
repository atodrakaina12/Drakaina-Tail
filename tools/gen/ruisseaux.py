#!/usr/bin/env python3
"""Creuse le lit des ruisseaux que le relief recouvre : avec un point tous les 8 m, le relief lissé
passe parfois au-dessus de l'eau des petites rivières (on ne les voyait pas). On abaisse les points
du relief proches du fil de l'eau sous le niveau de la rivière, en forme de lit arrondi.
Ensuite : rives.py (largeurs d'eau réelles), puis routes.py.
usage : ruisseaux.py <relief.r16 d'entrée> <relief.r16 de sortie> <assets/monde>"""
import json, math, os, struct, sys
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

src, dst, monde = sys.argv[1], sys.argv[2], sys.argv[3]
rj = json.load(open(os.path.join(monde, "relief.json")))
N, HALF = 4097, 16384.0
HS = (rj["hmax"] - rj["hmin"]) / 65535.0
H = rj["hmin"] + np.fromfile(src, "<u2").reshape(N, N).astype(np.float64) * HS

b = open(os.path.join(monde, "eaux.bin"), "rb").read()
magic, nl, nr = struct.unpack("<4sII", b[:12]); o = 12
for k in range(nl):
    lvl, cnt = struct.unpack("<fI", b[o:o + 8]); o += 8 + cnt * 4
stride = 16 if magic == b"EAU1" else 24
pts, lv, wd = [], [], []
for k in range(nr):
    n, = struct.unpack("<I", b[o:o + 4]); o += 4
    p = np.frombuffer(b[o:o + n * stride], "<f4").reshape(n, stride // 4).astype(np.float64); o += n * stride
    for i in range(n - 1):
        a, c = p[i], p[i + 1]
        L = math.hypot(c[0] - a[0], c[1] - a[1])
        m = max(1, int(L / 2.0))
        t = (np.arange(m) + 0.5) / m
        pts.append(np.stack([a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t], 1))
        lv.append(a[2] + (c[2] - a[2]) * t); wd.append(a[3] + (c[3] - a[3]) * t)
P = np.concatenate(pts); LV = np.concatenate(lv); W = np.concatenate(wd)
tree = cKDTree(P)

# hauteur du relief lissé (bicubique, comme le jeu) au fil de l'eau : combien de ruisseaux sont recouverts ?
spl = ndimage.spline_filter(H, order=3, mode="nearest")
def sol(x, z):
    return ndimage.map_coordinates(spl, [(z + HALF) / 8.0, (x + HALF) / 8.0], order=3, mode="nearest", prefilter=False)
g0 = sol(P[:, 0], P[:, 1])
print("points de rivière sous le sol (eau invisible) : %.1f %%" % (100.0 * np.mean(g0 > LV - 0.15)))

c = np.arange(N) * 8.0 - HALF
X, Z = np.meshgrid(c, c)
q = np.stack([X.ravel(), Z.ravel()], 1)
d, k = tree.query(q, distance_upper_bound=40.0, workers=-1)
ok = np.isfinite(d)
k = np.where(ok, k, 0)
hw = W[k] * 0.5
prof = np.clip(0.2 * W[k], 0.6, 1.8)                          # profondeur au milieu du lit
band = hw + 2.5
cible = LV[k] - prof * (1.0 - np.clip(d / band, 0.0, 1.0) ** 2) - 0.08
m = ok & (d < band)
Hf = H.ravel().copy()
avant = Hf.copy()
Hf[m] = np.maximum(np.minimum(Hf[m], cible[m]), Hf[m] - 3.0)     # au plus 3 m (pas de puits)
Hn = Hf.reshape(N, N)
dz = avant - Hf
print("points du relief abaissés : %d, de %.2f m en moyenne (au plus %.2f m)" % ((dz > 0.01).sum(), dz[dz > 0.01].mean(), dz.max()))
g1 = ndimage.map_coordinates(ndimage.spline_filter(Hn, order=3, mode="nearest"), [(P[:, 1] + HALF) / 8.0, (P[:, 0] + HALF) / 8.0], order=3, mode="nearest", prefilter=False)
print("après : points de rivière sous le sol : %.1f %%" % (100.0 * np.mean(g1 > LV - 0.15)))
raw = np.clip(np.round((Hn - rj["hmin"]) / HS), 0, 65535).astype("<u2")
raw.tofile(dst)
