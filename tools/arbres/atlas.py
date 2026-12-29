#!/usr/bin/env python3
"""Planches des imposteurs : réduit les photos de la cuisson (8 x 8 vues de 256 px) à 128 px
par vue, étend la couleur sous les zones vides (pas de liseré sombre avec les mipmaps) et
empile toutes les variantes pour deux Texture2DArray :
  imposteurs_couleur.png : couleur + couverture
  imposteurs_normale.png : normale (codage octaédrique sur r, g) + occlusion (b)
usage : atlas.py [/tmp/imp]"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "arbres")
G = 8
FR = 128

IMPORT = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="res://assets/arbres/{name}"

[params]

compress/mode=2
compress/high_quality=true
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal=1
slices/vertical={n}
"""


def oct_dec(p):
    p = p * 2.0 - 1.0
    n = np.stack([p[..., 0], 1.0 - np.abs(p[..., 0]) - np.abs(p[..., 1]), p[..., 1]], -1)
    neg = n[..., 1] < 0
    fx = (1.0 - np.abs(n[..., 2])) * np.where(n[..., 0] >= 0, 1.0, -1.0)
    fz = (1.0 - np.abs(n[..., 0])) * np.where(n[..., 2] >= 0, 1.0, -1.0)
    n[..., 0] = np.where(neg, fx, n[..., 0])
    n[..., 2] = np.where(neg, fz, n[..., 2])
    return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)


def oct_enc(n):
    n = n / np.maximum(np.abs(n).sum(-1, keepdims=True), 1e-6)
    px, pz = n[..., 0].copy(), n[..., 2].copy()
    neg = n[..., 1] < 0
    fx = (1.0 - np.abs(pz)) * np.where(px >= 0, 1.0, -1.0)
    fz = (1.0 - np.abs(px)) * np.where(pz >= 0, 1.0, -1.0)
    px = np.where(neg, fx, px)
    pz = np.where(neg, fz, pz)
    return np.stack([px, pz], -1) * 0.5 + 0.5


def reduce(col, nrm):
    """col, nrm : (256, 256, 4) en 0..1 -> (128, 128, 4) pondéré par la couverture."""
    s = col.shape[0] // FR
    a = col[..., 3]
    # couverture un peu renforcée : les détails fins (palmes, rameaux) ne disparaissent pas au loin
    A = np.clip(a.reshape(FR, s, FR, s).mean((1, 3)) * 1.5, 0.0, 1.0)
    w = a[..., None]
    wsum = a.reshape(FR, s, FR, s).sum((1, 3))
    C = (col[..., :3] * w).reshape(FR, s, FR, s, 3).sum((1, 3)) / np.maximum(wsum[..., None], 1e-6)
    n = oct_dec(nrm[..., :2]) * w
    N = n.reshape(FR, s, FR, s, 3).sum((1, 3))
    N = N / np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-6)
    ao = (nrm[..., 2] * a).reshape(FR, s, FR, s).sum((1, 3)) / np.maximum(wsum, 1e-6)
    empty = A < 0.01
    if empty.all():
        return np.zeros((FR, FR, 4)), np.zeros((FR, FR, 4))
    _, (iy, ix) = ndimage.distance_transform_edt(empty, return_indices=True)
    C = C[iy, ix]
    N = N[iy, ix]
    ao = ao[iy, ix]
    oc = np.concatenate([C, A[..., None]], -1)
    on = np.concatenate([oct_enc(N), ao[..., None], np.ones((FR, FR, 1))], -1)
    return oc, on


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else "/tmp/imp"
    meta = json.load(open(os.path.join(OUT, "arbres.json")))
    names = [v["nom"] for v in meta["variantes"]]
    nv = len(names)
    col = np.zeros((nv * G * FR, G * FR, 4), np.float32)
    nrm = np.zeros((nv * G * FR, G * FR, 4), np.float32)
    have = [n for n in names if os.path.exists(os.path.join(src, n + "_0.png"))]
    if not have:
        sys.exit("aucune planche dans " + src)
    for vi, n in enumerate(names):
        use = n if n in have else have[0]
        if use != n:
            print("  (manque %s : remplacé par %s)" % (n, use))
        A = np.asarray(Image.open(os.path.join(src, use + "_0.png")).convert("RGBA")).astype(np.float32) / 255.0
        B = np.asarray(Image.open(os.path.join(src, use + "_1.png")).convert("RGBA")).astype(np.float32) / 255.0
        F = A.shape[0] // G
        for j in range(G):
            for i in range(G):
                fa = A[j * F:(j + 1) * F, i * F:(i + 1) * F]
                fb = B[j * F:(j + 1) * F, i * F:(i + 1) * F]
                oc, on = reduce(fa, fb)
                y0 = vi * G * FR + j * FR
                col[y0:y0 + FR, i * FR:(i + 1) * FR] = oc
                nrm[y0:y0 + FR, i * FR:(i + 1) * FR] = on
        print("planche", n)
    for name, arr in (("imposteurs_couleur.png", col), ("imposteurs_normale.png", nrm)):
        p = os.path.join(OUT, name)
        Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8)).save(p, optimize=False, compress_level=6)
        with open(p + ".import", "w") as f:
            f.write(IMPORT.format(name=name, n=nv))
        print("écrit", p)


if __name__ == "__main__":
    main()
