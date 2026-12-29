#!/usr/bin/env python3
"""Texture des nuages (1024², répétable) : R = masses rondes (bruit « Perlin-Worley », comme les
cumulus), G = détail moyen, B = détail fin (pour ronger les bords), A = grandes zones (où le ciel se
couvre). Écrit assets/tex/nuages.png."""
import os
import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(7)


def worley(cells, seed):
    r = np.random.default_rng(seed)
    pts = (np.arange(cells)[:, None, None] * 0 + r.random((cells, cells, 2)))   # un point par case
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N * cells
    cx = np.floor(xx).astype(int)
    cy = np.floor(yy).astype(int)
    best = np.full((N, N), 9.0, np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            nx = (cx + dx) % cells
            ny = (cy + dy) % cells
            px = cx + dx + pts[ny, nx, 0]
            py = cy + dy + pts[ny, nx, 1]
            d = np.hypot(xx - px, yy - py)
            best = np.minimum(best, d)
    return 1.0 - np.clip(best, 0, 1)       # inversé : boules claires


def value_fbm(base, octaves, seed):
    r = np.random.default_rng(seed)
    acc = np.zeros((N, N), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = base * (2 ** o)
        g = r.random((c, c)).astype(np.float32)
        yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N * c
        x0 = np.floor(xx).astype(int); y0 = np.floor(yy).astype(int)
        fx = xx - x0; fy = yy - y0
        ux = fx * fx * (3 - 2 * fx); uy = fy * fy * (3 - 2 * fy)
        a = g[y0 % c, x0 % c]; b = g[y0 % c, (x0 + 1) % c]
        cc = g[(y0 + 1) % c, x0 % c]; d = g[(y0 + 1) % c, (x0 + 1) % c]
        acc += amp * ((a + (b - a) * ux) * (1 - uy) + (cc + (d - cc) * ux) * uy)
        tot += amp
        amp *= 0.5
    return acc / tot


def norm(a):
    return (a - a.min()) / (a.max() - a.min() + 1e-9)


P = norm(value_fbm(4, 5, 1))
W1 = norm(worley(8, 2) * 0.625 + worley(16, 3) * 0.25 + worley(32, 4) * 0.125)
R = norm(np.clip(P * 0.55 + W1 * 0.65 - 0.25, 0, 1))
G = norm(worley(24, 5) * 0.6 + worley(48, 6) * 0.3 + worley(96, 7) * 0.1)
B = norm(worley(64, 8) * 0.6 + worley(128, 9) * 0.4)
A = norm(value_fbm(2, 3, 10))
img = np.stack([R, G, B, A], -1)
out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "tex", "nuages.png")
Image.fromarray((img * 255).astype(np.uint8), "RGBA").save(out)
print("écrit", os.path.abspath(out))
