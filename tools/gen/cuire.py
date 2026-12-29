#!/usr/bin/env python3
"""Prépare les données du monde pour le jeu (projet Refonte), à partir de gen_monde + carte.py.

    python3 cuire.py <dossier gen_monde> <dossier assets/monde du jeu>

Repère du jeu : x vers l'est, z vers le sud, en mètres, centre de la carte en (0, 0).
  x = u * 32768 - 16384     z = v * 32768 - 16384
Sorties :
  relief.r16       4097 × 4097 entiers 16 bits (petit-boutiste), h = HMIN + v / 65535 * (HMAX - HMIN)
  relief.json      dimensions et échelle
  ctl1.png         foret, neige, desert, canyon            (2049², 16 m)
  ctl2.png         cultures, plage, marais, humidite
  ctl3.png         resineux, jungle, erg, temperature
  macro.png        couleur du sol vue de loin (2048²)
  eaux.bin         lacs (cases de 16 m sous l'eau, niveau) et rivières (points x, z, niveau, largeur)
  lieux.json       villes, villages, donjons (positions corrigées), régions, mers
"""
import sys, os, json, struct, shutil
import numpy as np
import cv2

src = sys.argv[1] if len(sys.argv) > 1 else '/tmp/monde'
dst = sys.argv[2] if len(sys.argv) > 2 else '/home/claude/dtrefonte/assets/monde'
HERE = os.path.dirname(os.path.abspath(__file__))
os.makedirs(dst, exist_ok=True)
N = 4097; WORLD = 32768.0; DX = WORLD / (N - 1); HALF = WORLD / 2
HMIN, HMAX = -180.0, 2600.0

h = np.fromfile(os.path.join(src, 'hauteur.f32'), np.float32).reshape(N, N)
print('hauteurs %.1f .. %.1f m' % (h.min(), h.max()))
q = np.clip(np.round((h - HMIN) / (HMAX - HMIN) * 65535.0), 0, 65535).astype('<u2')
q.tofile(os.path.join(dst, 'relief.r16'))
json.dump({'n': N, 'pas': DX, 'monde': WORLD, 'hmin': HMIN, 'hmax': HMAX, 'origine': [-HALF, -HALF]},
          open(os.path.join(dst, 'relief.json'), 'w'), indent=1)

c = np.load(os.path.join(src, 'climat.npz'))


def pack(names, fn):
    img = np.stack([c[n] for n in names], -1)            # RGBA
    cv2.imwrite(os.path.join(dst, fn), img[:, :, [2, 1, 0, 3]])
    print(fn, img.shape)


pack(['foret', 'neige', 'desert', 'canyon'], 'ctl1.png')
pack(['cultures', 'plage', 'marais', 'humidite'], 'ctl2.png')
pack(['resineux', 'jungle', 'erg', 'temperature'], 'ctl3.png')
shutil.copy(os.path.join(src, 'macro.png'), os.path.join(dst, 'macro.png'))

# rugosité (16 m) : amplitude du relief rocheux ajouté par le jeu sur les pentes raides (0..1 → 0..3 m)
gy, gx = np.gradient(h, DX)
sl = np.sqrt(gx * gx + gy * gy)
sl16 = cv2.resize(sl, (2049, 2049), interpolation=cv2.INTER_AREA)
h16 = cv2.resize(h, (2049, 2049), interpolation=cv2.INTER_AREA)
def sm(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)
rug = np.maximum(sm(0.22, 0.6, sl16), 0.18 * sm(0.08, 0.2, sl16) * sm(400, 700, h16))
rug *= sm(1.0, 4.0, h16)                                   # rien au bord de l'eau
rug = cv2.GaussianBlur(rug.astype(np.float32), (0, 0), 1.2)
(np.clip(rug, 0, 1) * 255 + 0.5).astype(np.uint8).tofile(os.path.join(dst, 'rugosite.u8'))
print('rugosite.u8 : %.1f %% du pays rocheux' % (100.0 * (rug > 0.3).mean()))

# ctl4 (16 m) : R = eau (lacs et rivières, part de la case), G = rive (bord de l'eau, 0..1 sur ~30 m), B, A : réservés
watm = (np.fromfile(os.path.join(src, 'eau.f32'), np.float32).reshape(N, N) > -999).astype(np.uint8)
seam = (h <= 0.0).astype(np.uint8)
dist = cv2.distanceTransform((1 - np.maximum(watm, seam)).astype(np.uint8), cv2.DIST_L2, 5) * DX
w16 = cv2.resize(watm.astype(np.float32), (2049, 2049), interpolation=cv2.INTER_AREA)
r16 = cv2.resize(np.clip(1.0 - dist / 30.0, 0, 1).astype(np.float32), (2049, 2049), interpolation=cv2.INTER_AREA)
c4 = np.zeros((2049, 2049, 4), np.uint8)
c4[..., 0] = np.clip(w16 * 255, 0, 255); c4[..., 1] = np.clip(r16 * 255, 0, 255); c4[..., 3] = 255
cv2.imwrite(os.path.join(dst, 'ctl4.png'), c4[:, :, [2, 1, 0, 3]])
print('ctl4.png (eau, rives)')

# eaux : lacs (cases de 16 m dont le centre est dans le lac, avec une marge) et rivières
lak = np.fromfile(os.path.join(src, 'lacs.u8'), np.uint8).reshape(N, N)
wat = np.fromfile(os.path.join(src, 'eau.f32'), np.float32).reshape(N, N)
lab_n, lab = cv2.connectedComponents((lak > 0).astype(np.uint8), connectivity=8)
lakes = []
for k in range(1, lab_n):
    m = lab == k
    cnt = int(m.sum())
    if cnt < 40:
        continue
    lvl = float(np.median(wat[m]))
    # cases de 16 m couvrant le lac, élargies de 2 cases (l'eau doit dépasser le rivage)
    m16 = cv2.resize(m.astype(np.uint8), (2048, 2048), interpolation=cv2.INTER_AREA) > 0
    m16 = cv2.dilate(m16.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
    ys, xs = np.nonzero(m16)
    lakes.append((lvl, xs.astype('<u2'), ys.astype('<u2'), cnt))
rivers = []
for line in open(os.path.join(src, 'rivieres.txt')):
    a = np.array(line.split()[1:], np.float32).reshape(-1, 5)
    if len(a) < 3:
        continue
    pts = np.stack([a[:, 0] - HALF, a[:, 1] - HALF, a[:, 2], a[:, 3]], 1).astype('<f4')
    rivers.append(pts)
with open(os.path.join(dst, 'eaux.bin'), 'wb') as f:
    f.write(struct.pack('<4sII', b'EAU1', len(lakes), len(rivers)))
    for lvl, xs, ys, cnt in lakes:
        f.write(struct.pack('<fI', lvl, len(xs)))
        f.write(xs.tobytes()); f.write(ys.tobytes())
    for pts in rivers:
        f.write(struct.pack('<I', len(pts)))
        f.write(pts.tobytes())
print('eaux : %d lacs (%s), %d rivières, %d points' % (len(lakes), ', '.join('%.0f m' % l[0] for l in lakes[:8]), len(rivers), sum(len(r) for r in rivers)))

# lieux
L = json.load(open(os.path.join(src, 'lieux.json')))['lieux']
R = json.load(open(os.path.join(HERE, 'royaume.json')))
out = {'lieux': [{'id': l['id'], 'n': l['n'], 't': l['t'], 'x': round(l['x'] - HALF, 1), 'z': round(l['z'] - HALF, 1), 'y': l['y']} for l in L],
       'regions': [{'n': r['n'], 'lv': r['lv'], 'x': round(r['u'] * WORLD - HALF, 1), 'z': round(r['v'] * WORLD - HALF, 1)} for r in R['regions']],
       'eaux': [{'n': e['n'], 'x': round(e['u'] * WORLD - HALF, 1), 'z': round(e['v'] * WORLD - HALF, 1)} for e in R['eaux']]}
json.dump(out, open(os.path.join(dst, 'lieux.json'), 'w'), ensure_ascii=False, indent=1)
print('lieux : %d, régions : %d' % (len(out['lieux']), len(out['regions'])))
for f in sorted(os.listdir(dst)):
    print('  %-14s %6.1f Mo' % (f, os.path.getsize(os.path.join(dst, f)) / 1e6))
