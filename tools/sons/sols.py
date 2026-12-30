#!/usr/bin/env python3
"""Carte des sols pour les bruits de pas : assets/monde/sols.u8 (2049 × 2049, une case tous les 16 m).

Reprend, en plus simple, le choix des couches du shader du sol (shaders/sol.gdshader) : mêmes cartes
de contrôle (ctl1 à ctl4), même relief, mêmes seuils ; sans le bruit qui découpe les bords des zones.
Chaque case reçoit le sol qui y domine :
  0 herbe   1 terre   2 feuilles (sous-bois, aiguilles)   3 pierre (roche nue)   4 sable
  5 neige   6 gravier (éboulis, galets)   7 boue
Les routes, les rues pavées, les ponts et l'eau sont ajoutés au moment de jouer (route_at, eaux).
"""
import numpy as np, json, os, sys
from PIL import Image

P = sys.argv[1] if len(sys.argv) > 1 else "."
M = os.path.join(P, "assets", "monde")
N8 = 4097
j = json.load(open(os.path.join(M, "relief.json")))
rel = np.fromfile(os.path.join(M, "relief.r16"), dtype="<u2").reshape(N8, N8).astype(np.float32)
H8 = j["hmin"] + rel * ((j["hmax"] - j["hmin"]) / 65535.0)
H = H8[::2, ::2]                     # 2049 × 2049, 16 m
def ctl(n):
    return np.asarray(Image.open(os.path.join(M, n + ".png")).convert("RGBA"), np.float32) / 255.0
c1, c2, c3, c4 = ctl("ctl1"), ctl("ctl2"), ctl("ctl3"), ctl("ctl4")
assert c1.shape[:2] == H.shape, (c1.shape, H.shape)
gz, gx = np.gradient(H8, 8.0)
nrm_y = 1.0 / np.sqrt(1.0 + gx ** 2 + gz ** 2)
slope = (1.0 - nrm_y)[::2, ::2]
def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)
n = H.shape[0]
zz = (np.arange(n, dtype=np.float32) * 16.0)[:, None] * np.ones((1, n), np.float32)   # z + HALF
xx = (np.arange(n, dtype=np.float32) * 16.0)[None, :] * np.ones((n, 1), np.float32)
v = zz / 32768.0
tl = np.interp(v, [0, 0.12, 0.2, 0.3, 0.5, 0.7, 0.85, 1.0], [0.05, 0.12, 0.26, 0.42, 0.6, 0.76, 0.92, 1.0])
alt = H
forest = c1[..., 0]; snow = ss(0.32, 0.62, c1[..., 1]); desert = c1[..., 2]; canyon = c1[..., 3]
farm = c2[..., 0]; beach = c2[..., 1]; marsh = c2[..., 2]; moist = c2[..., 3]
conif = c3[..., 0]; erg = c3[..., 2]; temp = c3[..., 3]
W = np.zeros((16,) + H.shape, np.float32)
def OVER(k, a):
    a = np.clip(a, 0.0, 1.0)
    W[:] *= (1.0 - a)[None]
    W[k] += a
dry = ss(0.50, 0.26, moist); lush = ss(0.66, 0.9, moist) * 0.55
W[0] = (1 - dry) * (1 - lush); W[1] = lush * (1 - dry); W[2] = dry
cold = ss(0.30, 0.17, temp); OVER(14, cold)
treeline = 200.0 + (tl - 0.12) * 3000.0
alpine = ss(treeline - 60.0, treeline + 220.0, alt)
OVER(14, alpine * 0.55)
OVER(11, alpine * ss(0.08, 0.2, slope) * 0.6)
fo = ss(0.3, 0.62, forest) * (1.0 - alpine)
OVER(4, fo * (1.0 - conif)); OVER(5, fo * conif)
OVER(0, farm * 0.7 * (1.0 - fo))
sand = ss(0.2, 0.7, desert)
OVER(8, sand * (0.7 + 0.3 * erg))
OVER(11, sand * (1.0 - erg) * 0.3 * 0.5)
OVER(7, canyon * 0.55 * ss(0.08, 0.2, slope))
OVER(8, canyon * 0.6 * ss(0.2, 0.08, slope))
OVER(9, beach * 1.15); OVER(12, marsh * 0.5); OVER(9, ss(0.3, -1.5, alt) * 0.9)
rive = ss(0.6, 0.92, c4[..., 1]); fondeau = ss(0.2, 0.7, c4[..., 0])
caillou = np.clip(ss(0.03, 0.12, slope) + alpine + ss(0.3, 0.15, temp) * 0.5, 0, 1)
bas = ss(140.0, 40.0, alt) * (1.0 - caillou)
OVER(11, (rive * 0.7 + fondeau) * caillou * (1 - snow) * (1 - beach))
OVER(12, (rive * bas * 0.5 + marsh * rive * 0.4) * (1 - snow))
OVER(9, fondeau * (1 - caillou) * 0.85)
volc = ss(980.0, 700.0, np.hypot(xx - 16384.0 - (-14025.0), zz - 16384.0 - (-4850.0)))
rock = ss(0.30, 0.42, slope)
scree = ss(0.16, 0.28, slope) * (1 - rock)
OVER(11, scree * 0.65 * (1 - canyon))
kr = np.where(volc > 0.5, 13, np.where(canyon > 0.35, 7, 6))
for k in (6, 7, 13):
    OVER(k, rock * (kr == k))
OVER(13, volc)
OVER(10, snow * (1 - ss(0.42, 0.62, slope)) * (1 - fondeau * 0.9))
couche = W.argmax(0)
SON = np.array([0, 0, 0, 1, 2, 2, 3, 3, 4, 4, 5, 6, 7, 3, 0, 5], np.uint8)   # couche du shader -> sol des pas
sol = SON[couche]
sol.astype(np.uint8).tofile(os.path.join(M, "sols.u8"))
noms = ["herbe", "terre", "feuilles", "pierre", "sable", "neige", "gravier", "boue"]
terre_ferme = H > 0.5
print({noms[k]: round(float(((sol == k) & terre_ferme).mean() / terre_ferme.mean() * 100), 1) for k in range(8)})
