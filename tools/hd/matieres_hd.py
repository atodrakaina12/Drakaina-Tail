#!/usr/bin/env python3
"""Façades (grain et relief des murs), matières des intérieurs et des grottes, carte du sol vue de loin. Photos CC0.
    python3 tools/hd/matieres_hd.py <aframe…/asset> <com.mavrodiev…/Textures> assets/hd"""
import sys, os, json, runpy
import numpy as np, cv2
from PIL import Image
A, M, OUT = sys.argv[1:4]
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sols_hd.py')).read().split('# ---- fin des outils')[0]
__file__ = os.path.abspath(__file__); exec(src)          # mêmes outils que les sols
os.makedirs(OUT + '/mat', exist_ok=True)
def ecrire(p, a): cv2.imwrite(p, (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)[..., [2, 1, 0] + ([3] if a.shape[-1] == 4 else [])], [cv2.IMWRITE_PNG_COMPRESSION, 3])
def acg2b(n):
    d = '%s/%s_2K-JPG/%s_2K_' % (A, n, n); c = img(d + 'Color.jpg'); return [c, n01(flou(c.mean(-1), 1.2)), img(d + 'Normal.jpg'), img(d + 'Roughness.jpg', 'L')]
def phm(n):       # Poly Haven 1K sans masque empaqueté
    d = '%s/PolyHaven/%s/%s_' % (M, n, n); c = img(d + 'diff_1k.jpg'); k = np.asarray(Image.open(d + 'MetallicSmoothness.png')).astype(np.float32) / 255
    return [c, n01(flou(c.mean(-1), 1.2)), img(d + 'nor_gl_1k.jpg'), 1 - k[..., 3]]
info = {}
def mat(nom, s, taille, grand=None):
    if 'sans_mat' in sys.argv: return
    if grand: o = recompose([s], grand[0], *grand[1:]); s = [o[..., :3], o[..., 3], o[..., 4:7], o[..., 7]]
    h = s[1]; creux = np.clip(1 - (flou(h, 6.0) - h) * 1.6, 0.35, 1)
    ecrire('%s/mat/%s_alb.png' % (OUT, nom), s[0]); ecrire('%s/mat/%s_nrm.png' % (OUT, nom), s[2]); ecrire('%s/mat/%s_orm.png' % (OUT, nom), np.dstack([creux, s[3], np.zeros_like(h)]))
    info[nom] = {'t': [taille, taille], 'c': [round(float(x), 3) for x in s[0].mean((0, 1))]}; print(nom, s[0].shape, info[nom], flush=True)
mat('floor_oak', acg2b('WoodFloor041'), 2.4); mat('wall_walnut', acg2b('Wood027'), 1.4); mat('wall_oak', acg1('Wood048'), 1.2)
mat('wall_brick_white', acg1('Bricks060'), 1.6); mat('wall_brick_red', acg1('Bricks051'), 1.5); mat('wall_plaster_white', phm('plaster_grey_04'), 9.0, (31, 200, 620, 0.0, 0.5))
mat('floor_concrete', phm('concrete_pavement_02'), 2.0); mat('g_mousse', ph2('mossy_rock'), 3.0); mat('g_roche', ph2('rock_05'), 3.0); mat('g_sable', ph2('sandstone_cracks'), 3.5); mat('g_neige', acg2('Snow003'), 2.5)
mat('g_falaise', ph('rock_face_03'), 3.0); mat('g_sol', ph2('forrest_ground_03'), 2.4); mat('g_herbe', ph('leafy_grass'), 2.0); mat('g_basalte', acg1('Rock020'), 2.2); mat('g_galets', ph('rocky_trail'), 2.0)
if info: json.dump(info, open(OUT + '/mat/matieres_hd.json', 'w'), indent=1)

# façades : RG = relief (normale), B = grain (clarté autour de 0,5), A = rugosité ; 5 tranches de 4096
def large(a): b = cv2.resize(a, (256, 256), interpolation=cv2.INTER_AREA); return cv2.resize(flou(b, 14.0), (S, S), interpolation=cv2.INTER_CUBIC)
def tranche(s, graine, *k, tuile=False):
    o = np.tile(np.dstack(s), (S // s[0].shape[0],) * 2 + (1,)) if tuile else recompose([s], graine, *k)
    l = o[..., :3] @ np.array([0.2126, 0.7152, 0.0722], np.float32); f = large(l); g = l / f * (f / l.mean()) ** 0.35
    return (np.clip(np.dstack([o[..., 4], o[..., 5], np.clip(g * 0.5, 0, 1), o[..., 7]]), 0, 1) * 255 + 0.5).astype(np.uint8)
if 'carte_seule' not in sys.argv:
  F = np.lib.format.open_memmap('/tmp/hd_fac.npy', 'w+', np.uint8, (5 * S, S, 4))
  L = [lambda: tranche(phm('plaster_grey_04'), 41, 200, 620, 0.0, 0.5), lambda: tranche(ph2('rock_05'), 42, 140, 800), lambda: tranche(acg2b('Wood027'), 43, tuile=True),
     lambda: tranche(ph2('sandstone_cracks'), 44, 140, 800), lambda: tranche(acg1('Concrete008'), 45, 200, 620)]
  for i, f in enumerate(L): F[i * S:(i + 1) * S] = f(); print('façade', i, flush=True)
  cv2.imwrite(OUT + '/facades.png', np.asarray(F)[:, :, [2, 1, 0, 3]], [cv2.IMWRITE_PNG_COMPRESSION, 3]); del F

# la carte du sol vue de loin : 2048 -> 8192 (4 m par point) ; ravines et crêtes tirées du relief, roche des pentes, grain des forêts
mac = np.asarray(Image.open(HERE + '../monde/macro.png').convert('RGB')).astype(np.float32); N = 8192
z = np.frombuffer(open(HERE + '../monde/relief.r16', 'rb').read(), '<u2').reshape(4097, 4097).astype(np.float32) * (2780.0 / 65535)
g = (np.arange(N, dtype=np.float32) + 0.5) * 4096.0 / N; gx, gy = np.meshgrid(g, g)
Z = cv2.remap(z, gx, gy, cv2.INTER_CUBIC); C = cv2.resize(mac, (N, N), interpolation=cv2.INTER_CUBIC)
dx = cv2.Sobel(Z, cv2.CV_32F, 1, 0, ksize=3) / 32; dy = cv2.Sobel(Z, cv2.CV_32F, 0, 1, ksize=3) / 32; pente = np.sqrt(dx * dx + dy * dy); del dx, dy
def bt(s, k): a = np.random.default_rng(k).standard_normal((N // s, N // s)).astype(np.float32); a = cv2.GaussianBlur(a, (0, 0), 1.0); a = cv2.resize(a, (N, N), interpolation=cv2.INTER_CUBIC); return a / a.std()
gr = bt(1, 1) * 0.5 + bt(3, 2) * 0.6 + bt(8, 3) * 0.5
courb = np.clip((cv2.GaussianBlur(Z, (0, 0), 3) - Z) / 3.0, -1, 1) * 0.6 + np.clip((cv2.GaussianBlur(Z, (0, 0), 12) - Z) / 14.0, -1, 1) * 0.5
terre = np.clip(Z - 180.0, 0, 3) / 3        # la mer reste unie
k = 1 + terre * (-0.14 * courb + gr * (0.035 + 0.06 * np.clip(pente * 1.4, 0, 1))); C *= k[..., None]
vert = np.clip((C[..., 1] - C[..., 0]) / 30.0, 0, 1) * terre; C *= (1 - vert * 0.10 * np.clip(bt(2, 5), -1.5, 1.5))[..., None]
ecrire(OUT + '/macro.png', C / 255); Image.fromarray(np.clip(C[3200:4200, 2600:3800], 0, 255).astype(np.uint8)).save('/tmp/hd_macro.jpg', quality=90); print('carte', flush=True)
