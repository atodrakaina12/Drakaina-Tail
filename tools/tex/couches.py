#!/usr/bin/env python3
"""Couches du sol (textures photo CC0 et dérivées), empilées pour un Texture2DArray de Godot.

    python3 couches.py <dossier de sortie>

Sources (CC0 / MIT) :
  src_acg/ground037, rock023 : ambientCG (CC0), via le dépôt Terrain3D (MIT)
  src_acg/Ice002             : ambientCG (CC0), via le dépôt three.js (MIT)
  src_ez/ground, leaves      : dépôt ez-tree de Dan Greenheck (MIT)
Les couches « dérivées » partent de ces photos (recolorées, recomposées) ; sable, neige et éboulis
sont fabriqués ici, avec le grain des photos.

Sorties : couches_alb_ht.png (albédo sRGB + hauteur), couches_nrm_rgh.png (normale GL + rugosité),
          1024 × (1024 × couches), couches.json (noms, taille réelle d'une tuile en mètres), apercu_couches.jpg
"""
import sys, os, json, math
import numpy as np
import cv2
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/couches'
os.makedirs(OUT, exist_ok=True)
S = 1024
rng = np.random.default_rng(42)


def load(p, mode='RGB'):
    im = Image.open(os.path.join(HERE, p)).convert(mode)
    if im.size != (S, S):
        im = im.resize((S, S), Image.LANCZOS)
    return np.asarray(im).astype(np.float32) / 255.0


def lum(c):
    return c[..., 0] * 0.2126 + c[..., 1] * 0.7152 + c[..., 2] * 0.0722


def pnoise(scale_px, seed, octaves=1, gain=0.5):
    """Bruit lisse et raccordable (périodique) : bruit blanc filtré en fréquence."""
    out = np.zeros((S, S), np.float32); amp = 1.0; tot = 0
    for o in range(octaves):
        r = np.random.default_rng(seed * 131 + o).standard_normal((S, S))
        f = np.fft.fftfreq(S)
        fx, fy = np.meshgrid(f, f)
        k = np.exp(-((fx * fx + fy * fy) * (scale_px / (2 ** o)) ** 2) * 2.0)
        n = np.real(np.fft.ifft2(np.fft.fft2(r) * k)).astype(np.float32)
        n /= (n.std() + 1e-9)
        out += n * amp; tot += amp; amp *= gain
    return out / tot


def blur_wrap(a, s):
    p = int(s * 3) + 2
    b = cv2.copyMakeBorder(a, p, p, p, p, cv2.BORDER_WRAP)
    return cv2.GaussianBlur(b, (0, 0), s)[p:-p, p:-p]


def highpass(a, s):
    return a - blur_wrap(a, s)


def normal_from_height(h, strength):
    """Normale (convention OpenGL, Y vers le haut de l'image = V+) depuis une hauteur 0..1, raccordable."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    nx, ny, nz = -gx * strength, gy * strength, np.ones_like(h)
    L = np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([nx / L * 0.5 + 0.5, ny / L * 0.5 + 0.5, nz / L * 0.5 + 0.5], -1)


def gradient_map(l, stops):
    """Couleur selon la luminance : stops = [(l, (r,g,b)), …]."""
    xs = [s[0] for s in stops]
    out = np.zeros(l.shape + (3,), np.float32)
    for c in range(3):
        out[..., c] = np.interp(l, xs, [s[1][c] / 255.0 for s in stops])
    return out


def norm01(a):
    a = a - a.min(); return a / (a.max() + 1e-9)


def unpack_t3d(name):
    a = load('src_acg/%s_alb_ht.png' % name, 'RGBA'); n = load('src_acg/%s_nrm_rgh.png' % name, 'RGBA')
    return a[..., :3], a[..., 3], n[..., :3], n[..., 3]


def paste_wrap(dst, dst_h, spr, x, y, h_add):
    """Colle un sprite RGBA (raccord aux bords), ombre portée douce, hauteur ajoutée."""
    sh, sw = spr.shape[:2]
    rows = (np.arange(sh) + y) % S; cols = (np.arange(sw) + x) % S
    ix = np.ix_(rows, cols)
    a = spr[..., 3:4]
    dst[ix] = dst[ix] * (1 - a) + spr[..., :3] * a
    dst_h[ix] = np.maximum(dst_h[ix], (h_add + 0.25 * spr[..., 3]) * spr[..., 3])


def sprites_from_branch(path, n, size_px, tints, seed):
    """Petites branches feuillues, tournées et teintées comme des feuilles mortes."""
    im = Image.open(os.path.join(HERE, path)).convert('RGBA')
    im = im.crop(im.getbbox())
    r = np.random.default_rng(seed)
    out = []
    for k in range(n):
        s = int(size_px * (0.55 + 0.9 * r.random()))
        w = max(4, int(s * im.width / max(im.width, im.height))); hh = max(4, int(s * im.height / max(im.width, im.height)))
        sp = im.resize((w, hh), Image.LANCZOS).rotate(r.random() * 360, expand=True, resample=Image.BICUBIC)
        a = np.asarray(sp).astype(np.float32) / 255.0
        t = np.array(tints[r.integers(len(tints))], np.float32) / 255.0
        g = lum(a[..., :3])[..., None]
        col = np.clip((0.55 + 0.9 * g) * t * (0.8 + 0.4 * r.random()), 0, 1)
        out.append(np.concatenate([col, a[..., 3:4]], -1))
    return out


layers = []   # (nom, albédo, hauteur, normale, rugosité, taille m)


def add(name, alb, ht, nrm, rgh, size_m):
    layers.append((name, np.clip(alb, 0, 1), np.clip(ht, 0, 1), np.clip(nrm, 0, 1), np.clip(rgh, 0, 1), size_m))
    print('  %-14s %.1f m' % (name, size_m), flush=True)


print('couches…', flush=True)
G_a, G_h, G_n, G_r = unpack_t3d('ground037')
R_a, R_h, R_n, R_r = unpack_t3d('rock023')
ez_grass = load('src_ez/ground/grass.jpg')
ez_dirt = load('src_ez/ground/dirt_color.jpg')
ez_dirt_n = load('src_ez/ground/dirt_normal.jpg')

# 0 prairie : herbe et terre (photo)
g0 = G_a * np.array([0.80, 0.92, 0.66]); g0 = g0 * 0.9 + lum(g0)[..., None] * 0.1
add('prairie', g0, G_h, G_n, G_r, 2.2)
# 1 gazon dense (photo) : hauteur tirée de la luminance
gh = norm01(blur_wrap(lum(ez_grass), 1.0)) * 0.7 + 0.15
add('gazon', ez_grass * 1.05, gh, normal_from_height(gh, 3.0), np.full((S, S), 0.86, np.float32), 1.6)
# 2 herbe sèche : la prairie recolorée en paille
l = lum(G_a)
dry = gradient_map(np.clip(l * 1.25, 0, 1), [(0, (52, 42, 26)), (0.35, (122, 104, 62)), (0.65, (176, 156, 100)), (1, (222, 205, 150))])
add('herbe_seche', dry * 0.88 + G_a * 0.12, G_h, G_n, np.clip(G_r + 0.05, 0, 1), 2.2)
# 3 terre (photo)
dh = norm01(blur_wrap(lum(ez_dirt), 0.8)) * 0.8 + 0.1
add('terre', ez_dirt * 1.08, dh, ez_dirt_n, np.full((S, S), 0.92, np.float32), 1.8)
# 4 sous-bois : terre sombre et feuilles mortes
base = ez_dirt * 0.98
hh = dh * 0.4
tints = [(120, 84, 50), (98, 70, 44), (140, 104, 62), (84, 62, 42), (112, 66, 40), (150, 120, 76)]
spr = sprites_from_branch('src_ez/leaves/oak.png', 260, 70, tints, 1) + sprites_from_branch('src_ez/leaves/ash.png', 200, 64, tints, 2) \
    + sprites_from_branch('src_ez/leaves/aspen.png', 170, 56, tints, 3)
for sp in spr: sp[..., 3] *= 0.9
order = rng.permutation(len(spr))
for k in order:
    sp = spr[k]
    # ombre portée
    sh = sp.copy(); sh[..., :3] = 0.0; sh[..., 3] *= 0.35
    x, y = int(rng.integers(S)), int(rng.integers(S))
    paste_wrap(base, hh, sh, x + 3, y + 4, 0.0)
    paste_wrap(base, hh, sp, x, y, 0.45 + 0.3 * rng.random())
hh = blur_wrap(hh, 0.7)
base = base * 0.85 + lum(base)[..., None] * 0.15
add('sous_bois', base, hh, normal_from_height(hh, 6.0), np.full((S, S), 0.82, np.float32) - 0.1 * hh, 2.0)
# 5 aiguilles (forêt de résineux) : terre brun-rouge, aiguilles sèches, un peu de mousse
base = gradient_map(lum(ez_dirt), [(0, (30, 20, 14)), (0.4, (78, 52, 34)), (1, (140, 100, 66))])
hh = dh * 0.35
moss = np.clip(pnoise(40, 7, 3) * 0.8 - 0.4, 0, 1)[..., None]
base = base * (1 - moss * 0.7) + G_a * np.array([0.7, 0.95, 0.55]) * moss * 0.7
tints = [(132, 92, 56), (108, 74, 46), (150, 108, 66), (92, 64, 40)]
for sp in sprites_from_branch('src_ez/leaves/pine.png', 650, 42, tints, 4):
    sp[..., 3] *= 0.85
    x, y = int(rng.integers(S)), int(rng.integers(S))
    paste_wrap(base, hh, sp, x, y, 0.4 + 0.2 * rng.random())
hh = blur_wrap(hh, 0.6)
add('aiguilles', base, hh, normal_from_height(hh, 5.0), np.full((S, S), 0.85, np.float32), 2.0)
# 6 roche (photo)
add('roche', R_a, R_h, R_n, R_r, 4.0)
# 7 grès rouge : la roche recolorée, avec des strates horizontales de teintes différentes
v = np.arange(S, dtype=np.float32)[:, None] / S * np.ones((1, S), np.float32)
band = np.sin(v * 2 * math.pi * 3 + 0.7) * 0.5 + np.sin(v * 2 * math.pi * 7 + 2.1) * 0.3 + np.sin(v * 2 * math.pi * 13 + 0.3) * 0.2
lr = lum(R_a)
red = gradient_map(np.clip(lr * 1.15, 0, 1), [(0, (70, 28, 16)), (0.35, (150, 66, 36)), (0.6, (196, 104, 58)), (1, (236, 178, 128))])
cream = gradient_map(np.clip(lr * 1.15, 0, 1), [(0, (90, 60, 40)), (0.4, (176, 130, 90)), (1, (238, 214, 180))])
kb = np.clip(band * 0.9 + 0.1, 0, 1)[..., None]
add('gres_rouge', red * (1 - kb * 0.55) + cream * kb * 0.55, R_h, R_n, np.clip(R_r + 0.05, 0, 1), 4.0)
# 8 sable du désert : grain des photos + rides du vent
grain = highpass(lum(ez_dirt), 2.0) * 0.6 + pnoise(1.2, 11) * 0.03
x = np.arange(S, dtype=np.float32)[None, :] / S * np.ones((S, 1), np.float32)
yv = np.arange(S, dtype=np.float32)[:, None] / S * np.ones((1, S), np.float32)
warp = pnoise(300, 12) * 0.025 + np.sin(yv * 2 * math.pi * 2 + 0.5) * 0.012
rip = np.sin((x + warp) * 2 * math.pi * 22 + pnoise(120, 14) * 0.6)
rip = np.where(rip > 0, np.abs(rip) ** 0.6, -(np.abs(rip) ** 1.6))
sh = norm01(rip * 0.8 + grain * 2.6 + pnoise(300, 15) * 0.12)
col = np.ones((S, S, 3), np.float32) * np.array([0.84, 0.71, 0.52])
col *= (0.90 + 0.18 * sh)[..., None]
col *= (1 + grain[..., None] * 1.6)
col *= (0.98 + 0.04 * pnoise(220, 16))[..., None]
add('sable', col, sh, normal_from_height(sh, 2.2), np.full((S, S), 0.95, np.float32), 3.0)
# 9 sable de plage : plus clair, plus fin, quelques coquillages
grain = highpass(lum(ez_dirt), 1.5) * 0.5
sh = norm01(np.sin((x + pnoise(200, 21) * 0.06) * 2 * math.pi * 14) * 0.25 + grain * 2 + pnoise(260, 22) * 0.5)
col = np.ones((S, S, 3), np.float32) * np.array([0.88, 0.80, 0.64]) * (0.93 + 0.14 * sh)[..., None] * (1 + grain[..., None])
hh = sh * 0.5
for k in range(160):
    r = int(3 + rng.random() * 7); cx, cy = int(rng.integers(S)), int(rng.integers(S))
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    m = np.clip(1 - (xx * xx + yy * yy * (1.3 + rng.random())) / (r * r), 0, 1)
    c = np.array([[0.95, 0.92, 0.86], [0.72, 0.66, 0.58], [0.85, 0.75, 0.68], [0.5, 0.48, 0.45]][rng.integers(4)], np.float32)
    sp = np.concatenate([np.ones(m.shape + (3,), np.float32) * c * (0.8 + 0.3 * m[..., None]), (m > 0.05).astype(np.float32)[..., None] * 0.95], -1)
    paste_wrap(col, hh, sp, cx, cy, 0.5 + m.max() * 0.3)
add('sable_plage', col, hh, normal_from_height(hh, 2.5), np.full((S, S), 0.9, np.float32), 2.5)
# 10 neige : bosses douces, ombres bleutées, paillettes
sh = norm01(pnoise(70, 31, 3) * 0.7 + pnoise(14, 32, 2) * 0.25 + highpass(lum(ez_dirt), 1.5) * 0.4)
col = gradient_map(sh, [(0, (168, 184, 210)), (0.45, (206, 216, 232)), (1, (232, 238, 246))])
spark = (np.random.default_rng(33).random((S, S)) > 0.9985).astype(np.float32)
spark = blur_wrap(spark, 0.6) * 8
col = col + spark[..., None] * 0.3
add('neige', col, sh, normal_from_height(sh, 3.2), np.clip(0.62 - spark * 0.4, 0.2, 1), 3.0)
# 11 éboulis : cailloux (grain de la roche photographiée) dans la terre
pts = rng.random((420, 2)) * S
grid_y, grid_x = np.mgrid[0:S, 0:S].astype(np.float32)
gx0, gy0 = grid_x.copy(), grid_y.copy()
grid_x = grid_x + pnoise(18, 61) * 7.0; grid_y = grid_y + pnoise(18, 62) * 7.0
d1 = np.full((S, S), 1e9, np.float32); d2 = np.full((S, S), 1e9, np.float32); idx = np.zeros((S, S), np.int32)
for k, (px, py) in enumerate(pts):
    dx = np.abs(grid_x - px); dx = np.minimum(dx, S - dx)
    dy = np.abs(grid_y - py); dy = np.minimum(dy, S - dy)
    d = np.sqrt(dx * dx + dy * dy)
    closer = d < d1
    d2 = np.where(closer, d1, np.minimum(d2, d)); idx = np.where(closer, k, idx); d1 = np.where(closer, d, d1)
rad = (14 + 14 * rng.random(420))[idx] * np.clip((d1 + d2) / 2 / 26.0, 0.6, 1.4)
stone = np.sqrt(np.clip(1 - (d1 / rad) ** 2, 0, 1))
stone = np.minimum(stone, np.clip((d2 - d1) / 3.0, 0, 1))
offx = (rng.integers(0, S, 420))[idx]; offy = (rng.integers(0, S, 420))[idx]
sx = ((gx0.astype(np.int32) + offx) % S); sy = ((gy0.astype(np.int32) + offy) % S)
scol = R_a[sy, sx] * (0.6 + 0.4 * rng.random(420)[idx])[..., None] * (0.75 + 0.35 * stone[..., None])
dirtc = ez_dirt * 0.6
col = dirtc * (1 - stone[..., None]) + scol * stone[..., None]
hh = stone * (0.6 + 0.4 * rng.random(420)[idx]) * 0.9 + 0.05
add('eboulis', col, hh, normal_from_height(blur_wrap(hh, 0.8), 6.0), 0.75 + 0.15 * (1 - stone), 2.0)
# 12 boue : terre mouillée, flaques luisantes
wet = np.clip(pnoise(50, 41, 2) * 0.9 - 0.2, 0, 1)
col = ez_dirt * np.array([0.78, 0.74, 0.66]) * (1 - wet[..., None] * 0.3)
hh = dh * (1 - wet * 0.8) * 0.8
add('boue', col, hh, normal_from_height(blur_wrap(hh, 1.0), 3.0), 0.72 - wet * 0.5, 2.0)
# 13 basalte (île du volcan)
bas = gradient_map(np.clip(lr * 1.1, 0, 1), [(0, (14, 12, 12)), (0.4, (46, 40, 38)), (0.7, (76, 66, 60)), (1, (120, 104, 94))])
add('basalte', bas, R_h, R_n, np.clip(R_r * 0.9, 0, 1), 3.5)
# 14 toundra : herbe rase, mousses et lichens du grand nord
tun = gradient_map(np.clip(l * 1.2, 0, 1), [(0, (40, 38, 28)), (0.4, (96, 98, 66)), (0.7, (140, 138, 100)), (1, (190, 186, 150))])
lich = (np.clip(pnoise(4, 51) * 1.2 - 1.1, 0, 1) > 0.02).astype(np.float32)
lich = blur_wrap(lich, 0.8)[..., None]
tun = tun * (1 - lich * 0.6) + np.array([0.78, 0.8, 0.7]) * lich * 0.6
add('toundra', tun, G_h, G_n, np.clip(G_r + 0.03, 0, 1), 2.2)
# 15 glace (photo)
ia = load('src_acg/Ice002_1K-JPG_Color.jpg'); idp = load('src_acg/Ice002_1K-JPG_Displacement.jpg', 'L')
inn = load('src_acg/Ice002_1K-JPG_NormalGL.jpg'); ir = load('src_acg/Ice002_1K-JPG_Roughness.jpg', 'L')
add('glace', ia, idp, inn, ir, 2.0)

# ----------------------------------------------------------------- empilement
alb = np.concatenate([np.concatenate([L[1], L[2][..., None]], -1) for L in layers], 0)
nrm = np.concatenate([np.concatenate([L[3], L[4][..., None]], -1) for L in layers], 0)
Image.fromarray((alb * 255 + 0.5).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'couches_alb_ht.png'), optimize=False, compress_level=6)
Image.fromarray((nrm * 255 + 0.5).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'couches_nrm_rgh.png'), optimize=False, compress_level=6)
json.dump({'couches': [{'id': k, 'nom': L[0], 'taille_m': L[5]} for k, L in enumerate(layers)]}, open(os.path.join(OUT, 'couches.json'), 'w'), ensure_ascii=False, indent=1)
# aperçu : 4 × 4 vignettes
tiles = [Image.fromarray((L[1] * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS) for L in layers]
prev = Image.new('RGB', (1024, 256 * ((len(tiles) + 3) // 4)))
for k, t in enumerate(tiles):
    prev.paste(t, ((k % 4) * 256, (k // 4) * 256))
prev.save(os.path.join(OUT, 'apercu_couches.jpg'), quality=88)
print('%d couches' % len(layers))
