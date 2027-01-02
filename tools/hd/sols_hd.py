#!/usr/bin/env python3
"""Les 16 matières du sol en 4096 × 4096 (version 3.3), à partir de photos CC0 en 1K et 2K.
    python3 tools/hd/sols_hd.py <dossier aframe-enviropacks/package/asset> <dossier com.mavrodiev.asset-library/package/Textures> <sortie>

Une photo de 2 m répétée se voit de loin. Ici chaque matière couvre 5 à 16 m : la photo est recomposée sur une grande
tuile par des centaines de morceaux pris à des endroits différents, aux bords irréguliers, choisis selon le relief (les
cailloux restent entiers). Les couleurs moyennes restent celles des couches d'origine : la carte vue de loin, l'herbe et
les transitions restent accordées."""
import sys, os, json
import numpy as np, cv2
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
A, M, OUT = sys.argv[1:4]
HERE = os.path.dirname(os.path.abspath(__file__)) + '/../../assets/terrain/'
S = 4096
cv2.setNumThreads(4)
vieux_a = np.asarray(Image.open(HERE + 'couches_alb_ht.png')).reshape(16, 1024, 1024, 4)
vieux_n = np.asarray(Image.open(HERE + 'couches_nrm_rgh.png')).reshape(16, 1024, 1024, 4)
noms = [c for c in json.load(open(HERE + 'couches.json'))['couches']]

def img(p, mode='RGB'): return np.asarray(Image.open(p).convert(mode)).astype(np.float32) / 255

def ph(n):        # Poly Haven 1K : couleur, hauteur (canal B du masque), normale GL, rugosité (1 - A)
    d = '%s/PolyHaven/%s/%s_' % (M, n, n); k = np.asarray(Image.open(d + 'mask_1k.png')).astype(np.float32) / 255
    return [img(d + 'diff_1k.jpg'), k[..., 2], img(d + 'nor_gl_1k.jpg'), 1 - k[..., 3]]

def flou(a, s):
    p = int(s * 3) + 2
    return cv2.GaussianBlur(cv2.copyMakeBorder(a, p, p, p, p, cv2.BORDER_WRAP), (0, 0), s)[p:-p, p:-p]

def n01(a):
    lo, hi = np.percentile(a, [0.5, 99.5]); return np.clip((a - lo) / (hi - lo + 1e-6), 0, 1)

def ph2(n, rug='rough', nor_gl=True):        # Poly Haven 2K (ces photos-là : normale GL, hauteur tirée de la photo ou du fichier)
    d = '%s/%s_2k_jpg/%s_' % (A, n, n); c = img(d + 'diff_2k.jpg')
    h = img(d + 'disp_2k.jpg', 'L') if os.path.exists(d + 'disp_2k.jpg') else n01(flou(c.mean(-1), 1.5))
    return [c, n01(h), img(d + 'nor_2k.jpg'), img(d + '%s_2k.jpg' % rug, 'L')]

def acg2(n):
    d = '%s/%s_2K-JPG/%s_2K_' % (A, n, n); nn = img(d + 'Normal.jpg')
    return [img(d + 'Color.jpg'), n01(img(d + 'Displacement.jpg', 'L')), nn, img(d + 'Roughness.jpg', 'L')]

def acg1(n):
    d = '%s/ambientCG/%s/%s_' % (M, n, n); c = img(d + '1K-JPG_Color.jpg'); k = np.asarray(Image.open(d + 'MetallicSmoothness.png')).astype(np.float32) / 255
    return [c, n01(flou(c.mean(-1), 1.2)), img(d + '1K-JPG_NormalGL.jpg'), 1 - k[..., 3]]

def vieux(i):
    a = vieux_a[i].astype(np.float32) / 255; n = vieux_n[i].astype(np.float32) / 255
    return [a[..., :3], a[..., 3], n[..., :3], n[..., 3]]

def accorde(s, i, force=1.0, contraste=1.0):
    """ramène la couleur moyenne (et en partie le contraste) à ceux de la couche d'origine"""
    c, r = s[0], vieux_a[i][..., :3].astype(np.float32) / 255
    m0, m1 = c.mean((0, 1)), r.mean((0, 1)); e0, e1 = c.std() + 1e-4, r.std()
    k = np.clip((e1 / e0) ** 0.5, 0.7, 1.6) * contraste
    s[0] = np.clip((c - m0) * k + m0 * (1 - force) + m1 * force, 0, 1); return s

def recompose(srcs, graine, nb=320, rayon=520, relief=1.6, doux=1.6):
    """la grande tuile : srcs = liste de matières [couleur, hauteur, normale, rugosité] (toutes de même taille)"""
    r = np.random.default_rng(graine); T = srcs[0][0].shape[0]
    emp = [np.dstack([s[0], s[1], s[2], s[3]]).astype(np.float32) for s in srcs]        # 8 canaux
    n = S // T; out = np.tile(emp[0], (n, n, 1))
    b = r.standard_normal((S // 16, S // 16)).astype(np.float32)
    bruit = cv2.resize(flou(b, 2.0), (S, S), interpolation=cv2.INTER_CUBIC); bruit /= bruit.std()
    q = int(np.sqrt(nb)) + 1; cases = [(i, j) for i in range(q) for j in range(q)]; r.shuffle(cases)
    for i, j in cases:
        R = int(rayon * r.uniform(0.75, 1.25)); cx = int((i + r.random()) * S / q); cy = int((j + r.random()) * S / q)
        s = emp[r.integers(len(emp))]; ox, oy = r.integers(T, size=2)
        ys = np.arange(-R, R) ; xs = ys
        iy, ix = (cy + ys) % S, (cx + xs) % S
        d = np.sqrt(xs[None, :] ** 2 + ys[:, None] ** 2).astype(np.float32) / R
        p = s[np.ix_((ys + oy) % T, (xs + ox) % T)]; g = out[np.ix_(iy, ix)]
        # le bord suit un bruit et le relief : ce qui dépasse reste entier
        m = (0.78 - d) * 6 + bruit[np.ix_(iy, ix)] * 0.5 + (p[..., 3] - g[..., 3]) * relief
        m = np.clip(m * doux + 0.5, 0, 1); m = (m * m * (3 - 2 * m) * (d < 1))[..., None]
        out[np.ix_(iy, ix)] = g * (1 - m) + p * m
    # de grandes nuances très douces, pour que 8 m de sol ne soient pas uniformes
    b = flou(r.standard_normal((128, 128)).astype(np.float32), 5.0); b = cv2.resize(b / b.std(), (S, S), interpolation=cv2.INTER_CUBIC)
    out[..., :3] *= (1 + 0.045 * b)[..., None]
    return out

def teinte(c, stops):
    l = n01(c @ np.array([0.2126, 0.7152, 0.0722], np.float32)); xs = [s[0] for s in stops]
    return np.stack([np.interp(l, xs, [s[1][k] / 255 for s in stops]) for k in range(3)], -1).astype(np.float32)

def normale(h, f):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    n = np.dstack([-gx * f, gy * f, np.ones_like(h)]); return n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5

def sable():
    r = np.random.default_rng(8); s = ph('coast_sand_01'); g = np.tile(s[0].mean(-1) - flou(s[0].mean(-1), 2.0), (4, 4))
    def b(sg, k): a = flou(np.random.default_rng(k).standard_normal((512, 512)).astype(np.float32), sg); return cv2.resize(a / a.std(), (S, S), interpolation=cv2.INTER_CUBIC)
    x = np.arange(S, dtype=np.float32)[None, :] / S; w = b(22, 1) * 0.012 + b(7, 2) * 0.0018
    f = np.sin((x + w) * 2 * np.pi * 84 + b(14, 3) * 0.5); f = np.where(f > 0, np.abs(f) ** 0.6, -np.abs(f) ** 1.6)
    amp = np.clip(0.7 + 0.35 * b(30, 4), 0.15, 1.2)        # les rides s'effacent par endroits
    h = n01(f * 0.7 * amp + g * 2.2 + b(40, 5) * 0.15)
    c = np.array([0.84, 0.71, 0.52], np.float32) * ((0.9 + 0.17 * h) * (1 + g * 1.2) * (1 + 0.025 * b(28, 6)))[..., None]
    return np.dstack([c, h, normale(flou(h, 0.8), 7.0), np.full((S, S), 0.95)]).astype(np.float32)

# ---- fin des outils
def couche(i):
    n = noms[i]['nom']
    if n == 'prairie': return recompose([accorde(ph('leafy_grass'), i), accorde(ph('forrest_ground_01'), i), accorde(ph('leafy_grass'), i)], i), 8.0
    if n == 'gazon': return recompose([vieux(i)], i, relief=0.0), 6.4
    if n == 'herbe_seche':
        a, b = ph('forrest_ground_01'), ph('leafy_grass')
        for s in (a, b): s[0] = s[0] * 0.25 + 0.75 * teinte(s[0], [(0, (52, 42, 26)), (0.35, (122, 104, 62)), (0.65, (176, 156, 100)), (1, (222, 205, 150))])
        return recompose([accorde(a, i), accorde(b, i)], i), 8.0
    if n == 'terre': return recompose([accorde(ph2('forrest_ground_03'), i, 0.85)], i, 180, 700), 5.0
    if n in ('sous_bois', 'aiguilles'): return recompose([vieux(i)], i), 8.0
    if n == 'roche':
        a = ph('rock_face_03'); a[0] = a[0] * 0.25 + 0.75 * a[0].mean(-1, keepdims=True); return recompose([accorde(a, i), vieux(i)], i, 140, 800), 14.0
    if n == 'gres_rouge':
        a = ph2('sandstone_cracks'); o = recompose([accorde(a, i, 0.9)], i, 120, 800)
        v = np.arange(S, dtype=np.float32)[:, None] / S; w = flou(np.random.default_rng(77).standard_normal((256, 256)).astype(np.float32), 9.0); w = cv2.resize(w / w.std(), (S, S), interpolation=cv2.INTER_CUBIC) * 0.018 + o[..., 3] * 0.006
        b = np.sin((v + w) * 2 * np.pi * 6 + 0.7) * 0.5 + np.sin((v + w) * 2 * np.pi * 17 + 2.1) * 0.3 + np.sin((v + w) * 2 * np.pi * 31) * 0.2
        o[..., :3] *= 1 + (b[..., None] * np.array([0.05, 0.08, 0.1], np.float32)); return o, 10.0
    if n == 'sable': return sable(), 11.5
    if n == 'sable_plage': return recompose([accorde(ph('coast_sand_01'), i), vieux(i)], i), 9.0
    if n == 'neige': return recompose([accorde(acg2('Snow004'), i), accorde(acg2('Snow003'), i)], i, 120, 900, 0.0, 0.45), 5.5
    if n == 'eboulis': return recompose([accorde(ph('rocky_trail'), i, 0.8)], i), 8.0
    if n == 'boue': return recompose([vieux(i)], i), 8.0
    if n == 'basalte':
        a = acg1('Rock020'); a[0] = teinte(a[0], [(0, (14, 12, 12)), (0.4, (46, 40, 38)), (0.7, (76, 66, 60)), (1, (120, 104, 94))]); return recompose([accorde(a, i), vieux(i)], i, 140, 800), 13.0
    if n == 'toundra':
        a = ph2('aerial_grass_rock'); a[0] = a[0] * 0.55 + 0.45 * teinte(a[0], [(0, (40, 38, 28)), (0.4, (96, 98, 66)), (0.7, (140, 138, 100)), (1, (190, 186, 150))]); return recompose([accorde(a, i)], i, 140, 800), 9.0
    return recompose([vieux(i)], i, 140, 800), 8.0

seules = [int(x) for x in sys.argv[4].split(',')] if len(sys.argv) > 4 else range(16)        # ne refaire que certaines couches
md = 'r+' if len(sys.argv) > 4 else 'w+'
alb = np.lib.format.open_memmap('/tmp/hd_alb.npy', md, np.uint8, (16 * S, S, 4)) if md == 'w+' else np.load('/tmp/hd_alb.npy', mmap_mode='r+')
nrm = np.lib.format.open_memmap('/tmp/hd_nrm.npy', md, np.uint8, (16 * S, S, 4)) if md == 'w+' else np.load('/tmp/hd_nrm.npy', mmap_mode='r+')
info = []; W = Image.new('RGB', (4 * 480, 4 * 480))
for i in seules:
    o, t = couche(i); o = np.clip(o, 0, 1)
    o = (o * 255 + 0.5).astype(np.uint8)
    alb[i * S:(i + 1) * S] = o[..., :4]; nrm[i * S:(i + 1) * S] = np.dstack([o[..., 4:7], o[..., 7]])
    if noms[i]['nom'] == 'neige':        # moins de taches bleues
        c = alb[i * S:(i + 1) * S, :, :3].astype(np.float32); m = c.mean((0, 1)); l = (c @ np.array([.2126, .7152, .0722], np.float32))[..., None]
        alb[i * S:(i + 1) * S, :, :3] = np.clip(m * (1 + (l / l.mean() - 1) * 0.9) * 0.72 + c * 0.28, 0, 255).astype(np.uint8)
    info.append({'id': i, 'nom': noms[i]['nom'], 'taille_m': t}); W.paste(Image.fromarray(o[:, :, :3]).resize((476, 476), Image.LANCZOS), ((i % 4) * 480, (i // 4) * 480))
    print(noms[i]['nom'], t, 'm', o[..., :3].mean((0, 1)).round(), vieux_a[i][..., :3].mean((0, 1)).round(), flush=True)
W.save('/tmp/hd_sols.jpg', quality=90)
if md == 'w+': json.dump({'couches': info}, open(OUT + '/couches_hd.json', 'w'), ensure_ascii=False, indent=1)
cv2.imwrite(OUT + '/sols_alb_ht.png', np.asarray(alb)[:, :, [2, 1, 0, 3]], [cv2.IMWRITE_PNG_COMPRESSION, 2])
cv2.imwrite(OUT + '/sols_nrm_rgh.png', np.asarray(nrm)[:, :, [2, 1, 0, 3]], [cv2.IMWRITE_PNG_COMPRESSION, 2])
