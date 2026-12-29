#!/usr/bin/env python3
"""Largeur réelle de l'eau des rivières : pour chaque point d'une rivière, on cherche de chaque côté
où le sol remonte au-dessus de l'eau (même relief bicubique que le jeu). Réécrit eaux.bin au format
EAU2 : chaque point = x, z, niveau, largeur du lit, demi-largeur à gauche, demi-largeur à droite.
usage : rives.py <assets/monde>"""
import json
import os
import struct
import sys

import numpy as np
from scipy import ndimage

monde = sys.argv[1]
rj = json.load(open(os.path.join(monde, "relief.json")))
N = 4097
HALF = 16384.0
rel = np.fromfile(os.path.join(monde, "relief.r16"), dtype="<u2").reshape(N, N).astype(np.float64)
rel = rj["hmin"] + rel * ((rj["hmax"] - rj["hmin"]) / 65535.0)


def cub(a, b, c, d, t):
    return b + 0.5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a)))


def hs(i, j):
    return rel[np.clip(j, 0, N - 1), np.clip(i, 0, N - 1)]


def sol(x, z):
    fx = (x + HALF) / 8.0
    fz = (z + HALF) / 8.0
    ix = np.floor(fx).astype(np.int64)
    iz = np.floor(fz).astype(np.int64)
    tx = fx - ix
    tz = fz - iz
    r = [cub(hs(ix - 1, iz + k), hs(ix, iz + k), hs(ix + 1, iz + k), hs(ix + 2, iz + k), tx) for k in (-1, 0, 1, 2)]
    return cub(r[0], r[1], r[2], r[3], tz)


b = open(os.path.join(monde, "eaux.bin"), "rb").read()
magic, nl, nr = struct.unpack("<4sII", b[:12])
assert magic in (b"EAU1", b"EAU2")
o = 12
lakes = []
for k in range(nl):
    lvl, cnt = struct.unpack("<fI", b[o:o + 8])
    lakes.append(b[o:o + 8 + cnt * 4])
    o += 8 + cnt * 4
stride = 16 if magic == b"EAU1" else 24
rivers = []
for k in range(nr):
    n = struct.unpack("<I", b[o:o + 4])[0]
    o += 4
    p = np.frombuffer(b[o:o + n * stride], dtype="<f4").reshape(n, stride // 4)[:, :4].astype(np.float64)
    o += n * stride
    rivers.append(p)

STEP = 0.5
out = []
tot_w = []
for p in rivers:
    n = len(p)
    ka = np.clip(np.arange(n) - 2, 0, n - 1)
    kb = np.clip(np.arange(n) + 2, 0, n - 1)
    d = p[kb, :2] - p[ka, :2]
    d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)
    side = np.stack([-d[:, 1], d[:, 0]], 1)
    smax = np.maximum(p[:, 3] * 1.6, p[:, 3] * 0.5 + 30.0)
    halves = []
    for sgn in (1.0, -1.0):
        found = smax.copy()
        steps = np.arange(0.0, smax.max() + STEP, STEP)
        for s in steps:
            x = p[:, 0] + side[:, 0] * s * sgn
            z = p[:, 1] + side[:, 1] * s * sgn
            g = sol(x, z)
            hit = (g > p[:, 2] + 0.12) & (found >= smax) & (s <= smax)
            found = np.where(hit, s, found)
        found = ndimage.median_filter(found, size=5, mode="nearest")
        halves.append(np.clip(found + 1.0, p[:, 3] * 0.5 + 1.0, smax + 1.0))
    q = np.concatenate([p, halves[0][:, None], halves[1][:, None]], 1).astype("<f4")
    out.append(q)
    tot_w.append(halves[0] + halves[1])

with open(os.path.join(monde, "eaux.bin"), "wb") as f:
    f.write(struct.pack("<4sII", b"EAU2", nl, nr))
    for l in lakes:
        f.write(l)
    for q in out:
        f.write(struct.pack("<I", len(q)))
        f.write(q.tobytes())
w = np.concatenate(tot_w)
lit = np.concatenate([p[:, 3] for p in rivers])
print("rivières : largeur d'eau médiane %.1f m (lit %.1f m), 95 %% : %.1f m" % (np.median(w), np.median(lit), np.percentile(w, 95)))
