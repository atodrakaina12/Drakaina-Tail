#!/usr/bin/env python3
"""Caustiques (lumière dansante au fond de l'eau) : motif de Voronoï répété sans couture,
lignes claires là où deux cellules se touchent (F2 - F1 petit). Écrit assets/tex/caustiques.png."""
import os
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(42)
pts = rng.random((60, 2)) * N
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
d = []
for ox in (-N, 0, N):
    for oy in (-N, 0, N):
        for p in pts:
            d.append(np.hypot(xx - (p[0] + ox), yy - (p[1] + oy)))
d = np.sort(np.stack(d, 0), axis=0)
f = d[1] - d[0]
c = np.clip(1.0 - f / 9.0, 0, 1) ** 3.5
c = c / c.max()
out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "tex", "caustiques.png")
Image.fromarray((c * 255).astype(np.uint8), "L").save(out)
print("écrit", os.path.abspath(out))
