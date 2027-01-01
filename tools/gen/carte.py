#!/usr/bin/env python3
"""Climat, milieux naturels et carte du royaume de Fiora, à partir des sorties de gen_monde.

    python3 carte.py <dossier gen_monde> <dossier de sortie>

Sorties :
  carte.png        relief et milieux, sans noms (2048 px)
  carte_noms.png   la même avec les villes, les régions et les mers
  carte_coeur.png  zoom sur le cœur du royaume
  climat.npz       champs pour la suite (forêt, neige, désert, jungle, cultures…), 2049²
  lieux.json       positions des lieux corrigées sur le relief (mètres)
"""
import sys, os, json, math
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont

src = sys.argv[1] if len(sys.argv) > 1 else '/tmp/monde'
out = sys.argv[2] if len(sys.argv) > 2 else src
HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = '/home/claude/dtgodot/assets/fonts'
N = 4097; WORLD = 32768.0; DX = WORLD / (N - 1)

h = np.fromfile(os.path.join(src, 'hauteur.f32'), np.float32).reshape(N, N)
wat = np.fromfile(os.path.join(src, 'eau.f32'), np.float32).reshape(N, N)
lak = np.fromfile(os.path.join(src, 'lacs.u8'), np.uint8).reshape(N, N)
zon = np.fromfile(os.path.join(src, 'zones_a.f32'), np.float32).reshape(1024, 1024, 3)
royaume = json.load(open(os.path.join(HERE, 'royaume.json')))

rivers = []
for line in open(os.path.join(src, 'rivieres.txt')):
    p = line.split()[1:]
    rivers.append(np.array(p, np.float32).reshape(-1, 5))      # x, z, niveau, largeur, aire


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def noise(cells, seed):
    r = np.random.default_rng(seed).standard_normal((cells, cells)).astype(np.float32)
    return cv2.resize(r, (N, N), interpolation=cv2.INTER_CUBIC)


def const(c, like):
    return np.broadcast_to(np.asarray(c, np.float32), like.shape + (3,)).copy()


# ----------------------------------------------------------------- champs à 8 m
print('champs…', flush=True)
vv = (np.arange(N, dtype=np.float32) / (N - 1))[:, None] * np.ones((1, N), np.float32)
uu = np.ones((N, 1), np.float32) * (np.arange(N, dtype=np.float32) / (N - 1))[None, :]
lake = lak > 0
river_w = (wat > -999) & ~lake
sea = (h <= 0.0) & ~lake & ~river_w
land = ~sea & ~lake
gy, gx = np.gradient(h, DX)
slope = np.sqrt(gx * gx + gy * gy)
zd = cv2.resize(zon[..., 0], (N, N), interpolation=cv2.INTER_LINEAR)
ze = cv2.resize(zon[..., 1], (N, N), interpolation=cv2.INTER_LINEAR)
zc = cv2.resize(zon[..., 2], (N, N), interpolation=cv2.INTER_LINEAR)
nB = noise(100, 1)      # ~330 m
nM = noise(330, 2)      # ~100 m
nF = noise(1300, 3)     # ~25 m
nT = noise(4097, 4)     # 8 m (houppiers)
nXL = noise(12, 5)      # ~3 km (orientation des champs)
hp = np.maximum(h, 0)

tl = np.interp(vv, [0, 0.12, 0.2, 0.3, 0.5, 0.7, 0.85, 1], [0.05, 0.12, 0.26, 0.42, 0.6, 0.76, 0.92, 1.0]).astype(np.float32)
temp = tl - hp / 2600.0 + nB * 0.025
wet = (lake | river_w).astype(np.uint8)
dwat = cv2.distanceTransform(1 - wet, cv2.DIST_L2, 5) * DX
dsea = cv2.distanceTransform((~sea).astype(np.uint8), cv2.DIST_L2, 5) * DX
moist = np.interp(vv, [0, 0.3, 0.5, 0.65, 0.74, 0.82, 1], [0.70, 0.66, 0.62, 0.58, 0.70, 0.30, 0.15]).astype(np.float32)
moist = np.clip(moist + 0.18 * np.exp(-dwat / 500.0) + 0.06 * np.exp(-dsea / 1500.0) + nB * 0.08 + nM * 0.03 - 0.7 * zd, 0, 1)
snow = smooth(0.29, 0.16, temp + nB * 0.04 + nM * 0.015) * smooth(1.5, 0.95, slope)
tree_alt = 200.0 + (tl - 0.12) * 3000.0 + nB * 60
alpine = smooth(tree_alt - 60, tree_alt + 200, hp)
rock = np.maximum(smooth(0.62, 1.05, slope + nM * 0.05), 0.7 * alpine * smooth(0.25, 0.6, slope))
jungle = smooth(0.680, 0.715, vv + nB * 0.012) * smooth(0.800, 0.765, vv + nB * 0.012) * np.clip(1 - 3.0 * zd, 0, 1) * smooth(0.62, 0.7, temp)
places = royaume['lieux']
farm = np.zeros((N, N), np.float32)
for p in places:
    if p['t'] not in ('ville', 'capitale', 'port', 'village'):
        continue
    r = {'capitale': 2600, 'ville': 1700, 'port': 1200, 'village': 900}[p['t']]
    cx, cz = p['u'] * WORLD, p['v'] * WORLD
    i0, i1 = int(max(0, (cz - r * 1.5) / DX)), int(min(N, (cz + r * 1.5) / DX))
    j0, j1 = int(max(0, (cx - r * 1.5) / DX)), int(min(N, (cx + r * 1.5) / DX))
    yy, xx = np.mgrid[i0:i1, j0:j1]
    d = np.sqrt((xx * DX - cx) ** 2 + (yy * DX - cz) ** 2)
    farm[i0:i1, j0:j1] = np.maximum(farm[i0:i1, j0:j1], smooth(r, r * 0.45, d + nM[i0:i1, j0:j1] * 300))
farm *= smooth(0.16, 0.06, slope) * (1 - snow) * np.clip(1 - 1.5 * zd, 0, 1) * (1 - alpine) * land
FORETS = [(0.440, 0.476, 0.038, 0.030, 0.2, 0.75), (0.386, 0.548, 0.026, 0.020, 0.0, 0.75), (0.452, 0.416, 0.030, 0.022, 0.0, 0.7),
          (0.492, 0.386, 0.022, 0.018, 0.0, 0.65), (0.450, 0.240, 0.220, 0.050, 0.0, 0.45), (0.910, 0.560, 0.040, 0.080, 0.0, 0.45),
          (0.750, 0.520, 0.040, 0.050, 0.0, 0.45), (0.650, 0.300, 0.035, 0.030, 0.0, 0.5), (0.226, 0.494, 0.030, 0.020, 0.35, 0.6),
          (0.262, 0.622, 0.016, 0.010, -0.5, 0.5), (0.600, 0.380, 0.030, 0.040, 0.0, 0.35), (0.345, 0.420, 0.020, 0.018, 0.0, 0.3)]
fd = np.zeros((N, N), np.float32)
for (cu, cv_, ru, rv, ang, s) in FORETS:
    c, sn = math.cos(ang), math.sin(ang)
    x = (uu - cu) * c + (vv - cv_) * sn
    y = -(uu - cu) * sn + (vv - cv_) * c
    e = np.sqrt((x / ru) ** 2 + (y / rv) ** 2) + nM * 0.25
    fd = np.maximum(fd, s * smooth(1.1, 0.7, e))
blob = smooth(0.15, 0.55, nB * 0.8 + nM * 0.45)
forest = np.clip(0.75 * blob + fd + 0.35 * smooth(0.06, 0.25, slope) * (1 - zd) + jungle * 0.9, 0, 1)
forest *= (1 - 0.92 * farm) * (1 - alpine) * smooth(0.95, 0.6, slope) * np.clip(1 - 2.6 * zd, 0, 1) * land
forest *= smooth(0.0, 0.25, forest + nF * 0.12)          # lisières irrégulières
forest *= smooth(15, 80, dsea + 40 * nM)
forest *= 1 - 0.5 * smooth(0.17, 0.06, temp)
# savane : quelques arbres entre la jungle et le désert
forest = np.maximum(forest, 0.22 * smooth(0.02, 0.15, zd) * smooth(0.5, 0.25, zd) * smooth(0.5, 0.65, nM * 0.5 + nF * 0.5 + 0.5) * land)
forest *= 1 - 0.8 * smooth(30, 6, dwat)
conif = smooth(0.46, 0.33, temp)
beach = smooth(70, 20, dsea + nM * 25) * smooth(5, 1.5, hp) * smooth(0.12, 0.05, slope) * land
marsh = smooth(0.82, 0.92, moist) * smooth(0.03, 0.01, slope) * smooth(250, 80, dwat) * (1 - zd) * land * smooth(0.4, 0.5, temp)

LUSH = (88, 128, 54); DRYG = (150, 152, 86); STEP = (176, 160, 104); SAND = (224, 196, 140); DUNE = (234, 206, 150)
RED = (186, 98, 58); REDD = (142, 70, 44); ROCK = (132, 126, 118); ROCKN = (112, 112, 116); SNOW = (240, 244, 250)
DECI = (50, 86, 38); CONI = (34, 64, 44); JUNG = (26, 84, 36); BEACH = (228, 214, 172); MARSH = (92, 112, 74); TUND = (148, 148, 120)


def colours(sl):
    m = moist[sl]; t = temp[sl]
    col = lerp(const(DRYG, m), np.asarray(LUSH, np.float32), smooth(0.35, 0.75, m))
    col = lerp(col, np.asarray(STEP, np.float32), np.maximum(smooth(0.42, 0.22, m) * (1 - zd[sl]), smooth(0.0, 0.3, zd[sl]) * smooth(0.6, 0.3, zd[sl])))
    col = lerp(col, np.asarray(TUND, np.float32), smooth(0.30, 0.2, t))
    sand = lerp(const(SAND, m), np.asarray(DUNE, np.float32), ze[sl])
    col = lerp(col, sand, smooth(0.15, 0.7, zd[sl] + nB[sl] * 0.06))
    redrock = lerp(const(RED, m), np.asarray(REDD, np.float32), smooth(0.4, 1.2, slope[sl]))
    col = lerp(col, redrock, np.clip(zc[sl] * smooth(0.12, 0.5, slope[sl] + nM[sl] * 0.08) + zc[sl] * 0.35, 0, 1))
    fx = uu[sl] * WORLD; fz = vv[sl] * WORLD
    a = 0.35 + 0.55 * np.round(nXL[sl] * 2.2)          # chaque terroir a son orientation
    pu = np.floor((fx * np.cos(a) + fz * np.sin(a)) / 140.0 + a * 7.0); pv = np.floor((-fx * np.sin(a) + fz * np.cos(a)) / 95.0 + a * 3.0)
    hsh = np.sin(pu * 12.9898 + pv * 78.233) * 43758.5453
    hsh = (hsh - np.floor(hsh))[..., None]
    fields = np.where(hsh < 0.33, np.float32([196, 178, 98]), np.where(hsh < 0.62, np.float32([112, 140, 62]),
                      np.where(hsh < 0.82, np.float32([150, 120, 80]), np.float32([132, 158, 76]))))
    col = lerp(col, fields, farm[sl] * 0.85)
    col = lerp(col, np.asarray(MARSH, np.float32), marsh[sl] * 0.7)
    tex = (0.78 + 0.32 * np.clip(nT[sl] * 0.7 + 0.5, 0, 1))[..., None]
    fcol = lerp(const(DECI, m), np.asarray(CONI, np.float32), conif[sl])
    fcol = lerp(fcol, np.asarray(JUNG, np.float32), jungle[sl]) * tex
    col = lerp(col, fcol, forest[sl])
    col = lerp(col, np.asarray(BEACH, np.float32), beach[sl])
    rk = lerp(const(ROCK, m), np.asarray(ROCKN, np.float32), smooth(0.4, 0.2, t))
    col = lerp(col, rk, rock[sl] * (1 - zc[sl] * 0.8))
    col = lerp(col, np.asarray(SNOW, np.float32), snow[sl] * (1 - 0.72 * forest[sl] * smooth(-0.2, 0.3, nT[sl])))
    vd = np.sqrt((uu[sl] - 0.072) ** 2 + (vv[sl] - 0.352) ** 2) * WORLD
    volc = smooth(900, 600, vd) * land[sl]
    col = lerp(col, np.float32([58, 52, 50]), volc * 0.9)
    col = lerp(col, np.float32([200, 70, 30]), smooth(170, 90, vd) * smooth(560, 600, h[sl]) * 0.9)
    return col


def render(u0, v0, u1, v1, W):
    j0, j1 = int(u0 * (N - 1)), int(u1 * (N - 1)) + 1
    i0, i1 = int(v0 * (N - 1)), int(v1 * (N - 1)) + 1
    sl = (slice(i0, i1), slice(j0, j1))
    Hh = int(round(W * (i1 - i0) / (j1 - j0)))
    col = colours(sl)
    hh = h[sl]
    ex = 1.6
    nx = -gx[sl] * ex; ny = -gy[sl] * ex
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + 1)
    L = np.array([-0.55, -0.62, 0.56]); L /= np.linalg.norm(L)
    dif = np.clip((nx * L[0] + ny * L[1] + L[2]) * inv, 0, 1)
    blur = cv2.GaussianBlur(hh, (0, 0), 25)
    ao = np.clip(1.0 + (hh - blur) / 160.0, 0.72, 1.12)
    col = col * ((0.38 + 0.78 * dif) * ao)[..., None]
    sm = sea[sl]; dep = np.clip(-hh, 0, None)
    warm = smooth(0.35, 0.8, vv[sl])
    shallow = lerp(const((70, 140, 160), hh), np.float32([64, 170, 176]), warm)
    sc = lerp(shallow, np.float32([38, 98, 146]), smooth(0, 14, dep))
    sc = lerp(sc, np.float32([20, 52, 96]), smooth(14, 140, dep))
    sc = sc * (0.97 + 0.06 * nM[sl][..., None])
    ice = smooth(0.17, 0.11, vv[sl] + nB[sl] * 0.01) * smooth(0.15, 0.05, uu[sl]) + smooth(0.07, 0.035, vv[sl])
    ice = np.clip(ice * smooth(-0.1, 0.4, nM[sl] * 0.8 + nF[sl] * 0.5), 0, 1) * smooth(80, 10, dep)
    sc = lerp(sc, np.float32([226, 236, 244]), ice * 0.9)
    col = np.where(sm[..., None], sc, col)
    frozen = smooth(0.22, 0.16, temp[sl])
    lc = lerp(const((46, 104, 146), hh), np.float32([206, 224, 236]), frozen)
    col = np.where(lake[sl][..., None], lc, col)
    img = cv2.resize(np.clip(col, 0, 255).astype(np.float32), (W, Hh), interpolation=cv2.INTER_AREA)
    sx = 2 * W / ((j1 - j0) * DX); S2 = (2 * W, 2 * Hh)
    mask = np.zeros((S2[1], S2[0]), np.uint8)
    full = (u1 - u0) > 0.9
    for a in rivers:
        X = (a[:, 0] - j0 * DX) * sx; Z = (a[:, 1] - i0 * DX) * sx
        if X.max() < 0 or Z.max() < 0 or X.min() > S2[0] or Z.min() > S2[1]:
            continue
        wpx = np.maximum(1.3, a[:, 3] * sx * 1.5) if full else np.maximum(1.2, a[:, 3] * sx)
        k = 0
        while k < len(a) - 1:
            e = min(len(a), k + 24)
            pts = np.stack([X[k:e], Z[k:e]], 1).astype(np.int32).reshape(-1, 1, 2)
            cv2.polylines(mask, [pts], False, 255, int(max(1, round(float(np.median(wpx[k:e]))))), cv2.LINE_AA)
            k = e - 1
    rm = cv2.resize(mask, (W, Hh), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
    rm *= cv2.resize((~sea[sl]).astype(np.float32), (W, Hh), interpolation=cv2.INTER_AREA)
    img = img * (1 - rm[..., None]) + np.float32([52, 110, 156]) * rm[..., None]
    sea_r = cv2.resize(sea[sl].astype(np.float32), (W, Hh), interpolation=cv2.INTER_AREA)
    edge = np.clip(np.abs(cv2.Laplacian(cv2.GaussianBlur(sea_r, (0, 0), 0.8), cv2.CV_32F)) * 2.2, 0, 1)
    img = img * (1 - 0.45 * edge[..., None]) + np.float32([40, 52, 58]) * 0.45 * edge[..., None]
    return np.clip(img, 0, 255).astype(np.uint8), (j0 / (N - 1), i0 / (N - 1), j1 / (N - 1), i1 / (N - 1))


# ----------------------------------------------------------------- lieux : corrigés sur le relief
print('lieux…', flush=True)
big_river = np.zeros((N, N), np.uint8)
for a in rivers:
    sel = a[a[:, 3] > 16]
    if len(sel) < 2:
        continue
    pts = np.stack([sel[:, 0] / DX, sel[:, 1] / DX], 1).astype(np.int32).reshape(-1, 1, 2)
    cv2.polylines(big_river, [pts], False, 1, 3)
d_bigriver = cv2.distanceTransform(1 - big_river, cv2.DIST_L2, 5) * DX
ok_town = land & ~river_w & (slope < 0.14) & (h > 2.0)
ok_site = land & ~river_w & (slope < 0.35) & (h > 1.0)
lieux = []
for p in places:
    cx, cz = p['u'] * WORLD, p['v'] * WORLD
    ci, cj = int(cz / DX), int(cx / DX)
    R = 110
    i0, i1, j0, j1 = max(0, ci - R), min(N, ci + R + 1), max(0, cj - R), min(N, cj + R + 1)
    yy, xx = np.mgrid[i0:i1, j0:j1]
    d = np.sqrt((yy - ci) ** 2 + (xx - cj) ** 2) * DX
    okm = (ok_town if p['t'] in ('ville', 'capitale', 'port', 'village') else ok_site)[i0:i1, j0:j1].copy()
    cost = d.astype(np.float32)
    if p.get('cote'):
        ds = dsea[i0:i1, j0:j1]
        okm &= ds < 260
        cost += np.abs(ds - 90) * 1.2
    if p.get('riviere'):
        dr_ = d_bigriver[i0:i1, j0:j1]
        okm &= dr_ < 140
        cost += dr_ * 2.0
    cost = np.where(okm, cost, 1e9)
    k = int(np.argmin(cost))
    moved = cost.flat[k] < 1e8
    if moved:
        ii, jj = np.unravel_index(k, cost.shape)
        x, z = (jj + j0) * DX, (ii + i0) * DX
    else:
        x, z = cx, cz
    lieux.append({**p, 'x': round(float(x), 1), 'z': round(float(z), 1), 'y': round(float(h[int(z / DX), int(x / DX)]), 1),
                  'ok': bool(moved), 'deplace_m': round(float(math.hypot(x - cx, z - cz)), 0)})
print('  lieux sans place valable :', [l['n'] for l in lieux if not l['ok']])
print('  lieux déplacés de plus de 400 m :', [(l['n'], l['deplace_m']) for l in lieux if l['ok'] and l['deplace_m'] > 400])
json.dump({'lieux': lieux}, open(os.path.join(out, 'lieux.json'), 'w'), ensure_ascii=False, indent=1)


def half(a):
    return cv2.resize(a.astype(np.float32), (2049, 2049), interpolation=cv2.INTER_AREA)


np.savez_compressed(os.path.join(out, 'climat.npz'), **{k: (np.clip(half(v), 0, 1) * 255).astype(np.uint8) for k, v in
                    dict(foret=forest, resineux=conif, neige=snow, desert=zd, erg=ze, canyon=zc, jungle=jungle, cultures=farm,
                         roche=rock, plage=beach, marais=marsh, humidite=moist, temperature=np.clip(temp, 0, 1)).items()})

# ----------------------------------------------------------------- noms
print('cartes…', flush=True)
F_REG = ImageFont.truetype(os.path.join(FONTS, 'Cinzel.ttf'), 15)
F_REG_S = ImageFont.truetype(os.path.join(FONTS, 'Cinzel.ttf'), 12)
F_MER = ImageFont.truetype(os.path.join(FONTS, 'Cinzel.ttf'), 22)
F_CAP = ImageFont.truetype(os.path.join(FONTS, 'CinzelDecorative-Bold.ttf'), 19)
F_VIL = ImageFont.truetype(os.path.join(FONTS, 'AlegreyaSans-Bold.ttf'), 14)
F_VLG = ImageFont.truetype(os.path.join(FONTS, 'AlegreyaSans-Medium.ttf'), 12)
F_LV = ImageFont.truetype(os.path.join(FONTS, 'AlegreyaSans-Medium.ttf'), 11)
F_TIT = ImageFont.truetype(os.path.join(FONTS, 'CinzelDecorative-Black.ttf'), 34)


def spaced(text):
    return ' '.join(list(text))


def label(dr, xy, text, font, fill, halo=(255, 255, 255, 170), sw=2, anchor='mm'):
    dr.text(xy, text, font=font, fill=fill, anchor=anchor, stroke_width=sw, stroke_fill=halo)


def annotate(img, box, full):
    u0, v0, u1, v1 = box
    Hh, W = img.shape[:2]
    im = Image.fromarray(img).convert('RGBA')
    ov = Image.new('RGBA', im.size, (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)

    def P(u, v):
        return ((u - u0) / (u1 - u0) * W, (v - v0) / (v1 - v0) * Hh)

    def inside(x, y):
        return 0 <= x <= W and 0 <= y <= Hh
    for e in royaume['eaux']:
        x, y = P(e['u'], e['v'])
        if not inside(x, y):
            continue
        if e.get('mer'):
            if not full and e['n'] != 'Mer du Couchant':
                continue
            t = spaced(e['n'].upper())
            if e.get('vertical'):
                tw = int(dr.textlength(t, font=F_MER)) + 20
                tmp = Image.new('RGBA', (tw, 40), (0, 0, 0, 0))
                ImageDraw.Draw(tmp).text((tw / 2, 20), t, font=F_MER, fill=(200, 222, 240, 230), anchor='mm')
                tmp = tmp.rotate(90, expand=True)
                ov.alpha_composite(tmp, (int(x - tmp.width / 2), int(y - tmp.height / 2)))
            else:
                label(dr, (x, y), t, F_MER, (200, 222, 240, 235), halo=(20, 50, 90, 120), sw=1)
        else:
            label(dr, (x, y), e['n'], F_VLG, (215, 232, 250, 255), halo=(30, 70, 110, 210), sw=2)
    for r in royaume['regions']:
        x, y = P(r['u'], r['v'])
        if not inside(x, y):
            continue
        col = (92, 56, 30, 255) if r.get('mont') else (60, 44, 30, 245)
        halo = (255, 250, 240, 150)
        if r.get('mer'):
            col, halo = (236, 244, 250, 255), (20, 50, 90, 150)
        label(dr, (x, y), spaced(r['n'].upper()), F_REG_S if full else F_REG, col, halo=halo, sw=2)
        label(dr, (x, y + (11 if full else 14)), 'niv. ' + r['lv'], F_LV, (40, 40, 40, 230), halo=(255, 255, 255, 140), sw=2)
    for l in lieux:
        x, y = P(l['x'] / WORLD, l['z'] / WORLD)
        if not inside(x, y):
            continue
        t = l['t']
        if full and t in ('guilde', 'site') and l['id'] not in ('tour', 'tartare', 'corbeau', 'aurores', 'dragons', 'nirvanis'):
            continue
        if t == 'capitale':
            r = 7
            dr.ellipse((x - r, y - r, x + r, y + r), fill=(250, 214, 90, 255), outline=(60, 30, 10, 255), width=2)
            dr.ellipse((x - 2.5, y - 2.5, x + 2.5, y + 2.5), fill=(120, 30, 20, 255))
            label(dr, (x, y - 16), l['n'], F_CAP, (90, 20, 10, 255), halo=(255, 248, 230, 220), sw=3)
        elif t in ('ville', 'port'):
            r = 5
            dr.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, 255) if t == 'ville' else (190, 220, 255, 255), outline=(30, 30, 30, 255), width=2)
            label(dr, (x, y - 13), l['n'], F_VIL, (20, 20, 20, 255), halo=(255, 255, 255, 210), sw=2)
        elif t == 'village':
            r = 3
            dr.ellipse((x - r, y - r, x + r, y + r), fill=(40, 40, 40, 255), outline=(255, 255, 255, 220), width=1)
            label(dr, (x, y - 10), l['n'], F_VLG, (25, 25, 25, 255), halo=(255, 255, 255, 190), sw=2)
        elif t == 'guilde':
            r = 4
            dr.rectangle((x - r, y - r, x + r, y + r), fill=(120, 70, 170, 255), outline=(255, 255, 255, 230), width=1)
            label(dr, (x, y + 11), l['n'], F_LV, (60, 20, 90, 255), halo=(255, 255, 255, 190), sw=2)
        else:
            r = 5
            dr.polygon([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], fill=(200, 40, 40, 255), outline=(255, 255, 255, 230))
            label(dr, (x, y + 11), l['n'], F_LV, (110, 20, 20, 255), halo=(255, 255, 255, 190), sw=2)
    km = W / ((u1 - u0) * WORLD / 1000.0)
    L5 = 5 * km if full else 1 * km
    x0, y0 = W - 40 - L5, Hh - 40
    dr.rectangle((x0 - 10, y0 - 26, x0 + L5 + 10, y0 + 12), fill=(255, 255, 255, 170))
    for k in range(5):
        dr.rectangle((x0 + k * L5 / 5, y0 - 4, x0 + (k + 1) * L5 / 5, y0 + 4), fill=(30, 30, 30, 255) if k % 2 == 0 else (250, 250, 250, 255), outline=(30, 30, 30, 255))
    dr.text((x0 + L5 / 2, y0 - 14), '5 km' if full else '1 km', font=F_VLG, fill=(20, 20, 20, 255), anchor='mm')
    nx_, ny_ = W - 46, 60
    dr.polygon([(nx_, ny_ - 24), (nx_ + 9, ny_ + 8), (nx_, ny_ + 2), (nx_ - 9, ny_ + 8)], fill=(30, 30, 30, 230), outline=(255, 255, 255, 230))
    dr.text((nx_, ny_ - 36), 'N', font=F_VIL, fill=(255, 255, 255, 255), anchor='mm', stroke_width=2, stroke_fill=(20, 20, 20, 200))
    if full:
        dr.text((40, 34), 'Royaume de Fiora', font=F_TIT, fill=(250, 240, 210, 255), anchor='lm', stroke_width=3, stroke_fill=(30, 30, 50, 200))
        dr.text((42, 66), 'proposition de carte · 32,8 × 32,8 km', font=F_VLG, fill=(230, 236, 245, 255), anchor='lm', stroke_width=2, stroke_fill=(30, 30, 50, 180))
        lx, ly = 30, Hh - 178
        dr.rounded_rectangle((lx, ly, lx + 238, ly + 150), 8, fill=(255, 252, 244, 215), outline=(80, 60, 40, 200))
        items = [('capitale', 'Capitale'), ('ville', 'Ville'), ('port', 'Port'), ('village', 'Village'), ('site', 'Lieu remarquable, donjon')]
        for k, (t, nm) in enumerate(items):
            yy = ly + 20 + k * 26; xx = lx + 22
            if t == 'capitale':
                dr.ellipse((xx - 7, yy - 7, xx + 7, yy + 7), fill=(250, 214, 90, 255), outline=(60, 30, 10, 255), width=2)
            elif t in ('ville', 'port'):
                dr.ellipse((xx - 5, yy - 5, xx + 5, yy + 5), fill=(255, 255, 255, 255) if t == 'ville' else (190, 220, 255, 255), outline=(30, 30, 30, 255), width=2)
            elif t == 'village':
                dr.ellipse((xx - 3, yy - 3, xx + 3, yy + 3), fill=(40, 40, 40, 255))
            else:
                dr.polygon([(xx, yy - 5), (xx + 5, yy), (xx, yy + 5), (xx - 5, yy)], fill=(200, 40, 40, 255))
            dr.text((xx + 18, yy), nm, font=F_VLG, fill=(30, 30, 30, 255), anchor='lm')
    im.alpha_composite(ov)
    return np.array(im.convert('RGB'))


if '--macro' in sys.argv:
    # couleur du sol vue de loin, pour le jeu (2048², sans relief)
    mac = np.zeros((2048, 2048, 3), np.float32)
    for k in range(4):
        i0 = k * 1024
        part = colours((slice(i0, min(N, i0 + 1025)), slice(0, N)))
        mac[k * 512:(k + 1) * 512] = cv2.resize(part, (2048, 512 if k < 3 else 512), interpolation=cv2.INTER_AREA)
    mac = np.where(sea[::2, ::2][:2048, :2048, None], np.float32([40, 90, 120]), mac)
    cv2.imwrite(os.path.join(out, 'macro.png'), np.clip(mac, 0, 255).astype(np.uint8)[:, :, ::-1])
    print('macro.png')
if '--fond' in sys.argv:
    # fond de la carte du jeu, sans noms (le jeu écrit les noms lui-même, nets à tous les zooms) :
    #   python3 carte.py <dossier gen_monde> <sortie> --fond 4096
    taille = int(sys.argv[sys.argv.index('--fond') + 1])
    fond, _ = render(0, 0, 1, 1, taille)
    cv2.imwrite(os.path.join(out, 'carte_fond_%d.png' % taille), fond[:, :, ::-1])
    print('carte_fond_%d.png' % taille)
    sys.exit(0)
base, box = render(0, 0, 1, 1, 2048)
cv2.imwrite(os.path.join(out, 'carte.png'), base[:, :, ::-1])
cv2.imwrite(os.path.join(out, 'carte_noms.png'), annotate(base, box, True)[:, :, ::-1])
core, cbox = render(0.285, 0.330, 0.640, 0.720, 1800)
cv2.imwrite(os.path.join(out, 'carte_coeur.png'), annotate(core, cbox, False)[:, :, ::-1])
print('terres %.0f km², sommet %.0f m, %d rivières' % (land.sum() * DX * DX / 1e6, h.max(), len(rivers)))
print('forêt %.0f %%, neige %.0f %%, désert %.0f %%, cultures %.0f %% des terres' % tuple(100 * (a * land).sum() / land.sum() for a in (forest, snow, zd, farm)))
