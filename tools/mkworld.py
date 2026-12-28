# Prépare les données du monde 1.5.0 pour Godot : relief 16 bits, couleurs du sol, types de sol, carte.
import numpy as np, json, struct, math, cv2, os
OUT = '/home/claude/dtgodot/assets/world/'
W, H, X0, Z0, S = 4100, 4450, -12400, -8800, 4
hu = np.load('/tmp/h/c/hu.npy')            # (h*20 + 1200)
col = np.load('/tmp/h/c/col.npy').copy()   # RGB
h = hu.astype(np.float32) / 20.0 - 60.0
w = json.load(open(OUT + 'monde.json'))

# --- villes : rues en grille effacées là où la 1.5 posait de vraies rues (géométrie) ---
PLAN = {'magnolia','hargeon','akane','clover','onibus','shirotsume','oak','era','crocus','kunugi','oshibana','hosenka',
        'acalypha','margaret','freesia','mildian','edovillage','edocite','givrelune','portbanquise','sablor','kharzem','portcorail'}
jj, ii = np.mgrid[0:H, 0:W]
town_id = np.full((H, W), -1, np.int16)
for k, t in enumerate(w['towns']):
    r = t['r']
    i0, i1 = int((t['x'] - r - X0) / S) - 1, int((t['x'] + r - X0) / S) + 2
    j0, j1 = int((t['z'] - r - Z0) / S) - 1, int((t['z'] + r - Z0) / S) + 2
    i0, j0 = max(i0, 0), max(j0, 0)
    sub = (np.hypot(X0 + ii[j0:j1, i0:i1] * S - t['x'], Z0 + jj[j0:j1, i0:i1] * S - t['z']) < r)
    town_id[j0:j1, i0:i1][sub] = k
rgb = col.astype(np.int32)
def near(c, tol=7):
    c = [int(c[i:i + 2], 16) for i in (1, 3, 5)]
    return (np.abs(rgb[:, :, 0] - c[0]) <= tol) & (np.abs(rgb[:, :, 1] - c[1]) <= tol) & (np.abs(rgb[:, :, 2] - c[2]) <= tol)
grid = near('#9c948a', 3) | near('#8e867c', 3)
for k, t in enumerate(w['towns']):
    if t['id'] not in PLAN: continue
    m = (town_id == k) & grid
    col[m] = (0xc4, 0xb2, 0x96) if t['id'] not in ('crocus', 'era') else (0xd6, 0xcc, 0xbb)
rgb = col.astype(np.int32)

# --- types de sol (R terre/chemin, G pavés, B sable, A roche) ---
r_, g_, b_ = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
mx = rgb.max(2); mn = rgb.min(2); sat = mx - mn
green = (g_ > r_ + 4) & (g_ > b_ + 4)
road = np.zeros((H, W), bool)
for c in ('#cfae78', '#b89d6a', '#c8a870', '#c8a070', '#d8c0e8'):
    road |= near(c, 4)
mud = near('#7a6a4a', 6) | near('#7a7262', 6) | near('#8a8070', 6)
intown = town_id >= 0
pave = intown & ~green & (sat < 70) & ~road
sandy = (r_ >= g_) & (g_ >= b_) & (r_ - b_ > 34) & (mx > 150) & ~road & ~intown
canyon = near('#c87850', 30) & (r_ - b_ > 60) & (sat > 80)
sandy &= ~canyon
grey = (sat < 30) & (mx < 200) & ~intown & ~road
splat = np.zeros((H, W, 4), np.uint8)
splat[:, :, 0][road | mud] = 255
splat[:, :, 1][pave] = 255
splat[:, :, 2][sandy] = 255
splat[:, :, 3][grey | canyon] = 255
splat = cv2.GaussianBlur(splat, (3, 3), 0.7)
print('types: chemin %.3f pavés %.3f sable %.3f roche %.3f' % ((road | mud).mean(), pave.mean(), sandy.mean(), (grey | canyon).mean()))

# --- fichiers ---
hu.astype('<u2').tofile(OUT + 'relief16.bin')
cv2.imwrite(OUT + 'sol_couleur.png', cv2.cvtColor(col, cv2.COLOR_RGB2BGR), [cv2.IMWRITE_PNG_COMPRESSION, 6])
cv2.imwrite(OUT + 'sol_type.png', cv2.cvtColor(splat, cv2.COLOR_RGBA2BGRA), [cv2.IMWRITE_PNG_COMPRESSION, 6])

# --- carte (4 m par pixel) : eau, ombrage du relief, rues et maisons ---
gx = np.zeros_like(h); gz = np.zeros_like(h)
gx[:, 1:-1] = (h[:, 2:] - h[:, :-2]) / (2 * S); gz[1:-1, :] = (h[2:, :] - h[:-2, :]) / (2 * S)
shade = np.clip(1.0 - (gx * 0.55 + gz * 0.75) * 0.9, 0.62, 1.25)
m = col.astype(np.float32) * shade[:, :, None]
dep = np.clip(-h, 0, 60)
t = np.clip(dep / 14.0, 0, 1)[:, :, None]
shallow = np.array([96, 196, 214], np.float32); deep = np.array([28, 78, 150], np.float32)
edo = (X0 + ii * S) > 2600
wat = shallow * (1 - t) + deep * t
wat[edo] = (np.array([120, 90, 170]) * (1 - t[edo]) + np.array([50, 30, 90]) * t[edo])
m = np.where((h < 0.0)[:, :, None], wat, m)
coast = (h < 0.0) & (h > -0.7)
m[coast] = m[coast] * 0.5 + np.array([230, 240, 235]) * 0.5
img = np.clip(m, 0, 255).astype(np.uint8)
# géométrie fixe vue de dessus (rues, places, ponts, quais, murs)
raw = open(OUT + 'geo.bin', 'rb').read(); n, = struct.unpack_from('<I', raw, 0); off = 4
tris = []
for c in range(n):
    x, z, nv = struct.unpack_from('<ffI', raw, off); off += 12
    p = np.frombuffer(raw, np.float32, nv * 3, off).reshape(-1, 3, 3); off += nv * 12
    cc = np.frombuffer(raw, np.uint8, nv * 4, off).reshape(-1, 3, 4); off += nv * 4
    tris.append((p, cc[:, 0, :]))
P = np.concatenate([q[0] for q in tris]); C = np.concatenate([q[1] for q in tris])
e1 = P[:, 1] - P[:, 0]; e2 = P[:, 2] - P[:, 0]; N = np.cross(e1, e2); A = np.linalg.norm(N, axis=1) / 2
ny = np.abs(N[:, 1]) / (2 * A + 1e-9)
sel = (ny > 0.6) & (A > 0.3) & (C[:, 3].view(np.int8) == 0)
order = np.argsort(P[sel][:, :, 1].max(1))
Ps = P[sel][order]; Cs = C[sel][order]
for p, c in zip(Ps, Cs):
    pts = np.array([[(v[0] - X0) / S * 4, (v[2] - Z0) / S * 4] for v in p], np.int32)
    cv2.fillConvexPoly(img, pts, (int(c[0]), int(c[1]), int(c[2])), lineType=cv2.LINE_AA, shift=2)
# maisons (toits)
for hh in w['houses']:
    x, y, z, s, ry, sh, st, role, town = hh
    Wd, Dd = w['hsh'][sh][0] * s, w['hsh'][sh][1] * s
    roof = w['hs'][st % len(w['hs'])][1]
    rc = tuple(int(roof[i:i + 2], 16) for i in (1, 3, 5))
    cs, sn = math.cos(ry), math.sin(ry)
    pts = []
    for lx, lz in [(-Wd / 2, -Dd / 2), (Wd / 2, -Dd / 2), (Wd / 2, Dd / 2), (-Wd / 2, Dd / 2)]:
        X = x + lx * cs + lz * sn; Z = z - lx * sn + lz * cs
        pts.append([(X - X0) / S * 4, (Z - Z0) / S * 4])
    cv2.fillConvexPoly(img, np.array(pts, np.int32), rc, lineType=cv2.LINE_AA, shift=2)
    cv2.polylines(img, [np.array(pts, np.int32)], True, (int(rc[0] * .55), int(rc[1] * .55), int(rc[2] * .55)), 1, cv2.LINE_AA, 2)
cv2.imwrite(OUT + 'carte.jpg', cv2.cvtColor(img, cv2.COLOR_RGB2BGR), [cv2.IMWRITE_JPEG_QUALITY, 88])
for f in ('relief16.bin', 'sol_couleur.png', 'sol_type.png', 'carte.jpg'):
    print(f, os.path.getsize(OUT + f) // 1024, 'Ko')

# --- cartes pour le jeu (CPU) : types de sol et distance aux routes tous les 8 m, régions tous les 16 m ---
cls = np.ones((H, W), np.uint8)
cls[splat[:, :, 3] > 127] = 5
cls[splat[:, :, 2] > 127] = 4
cls[(mn > 215) & (sat < 30)] = 6
cls[splat[:, :, 1] > 127] = 3
cls[splat[:, :, 0] > 127] = 2
cls[edo & (cls == 1)] = 7
cls[h < -0.55] = 0
cls8 = cls[::2, ::2].copy()
cls8.tofile(OUT + 'sol8.bin')
roadm = ((road | (splat[:, :, 0] > 127)) & (h > -0.55)).astype(np.uint8)
big = cv2.resize(roadm, (W * 2, H * 2), interpolation=cv2.INTER_NEAREST)   # 2 m
dist = cv2.distanceTransform(1 - big, cv2.DIST_L2, 5) * 2.0                  # mètres
d8 = np.clip(dist[::4, ::4] * 4.0, 0, 255).astype(np.uint8)                  # quarts de mètre
d8.tofile(OUT + 'route8.bin')
import base64
rg = json.load(open('/tmp/h/x/x_reg.json'))
np.frombuffer(base64.b64decode(rg['data']), np.uint8).tofile(OUT + 'region16.bin')
w['regions'] = rg['names']
json.dump(w, open(OUT + 'monde.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print('sol8', cls8.shape, np.bincount(cls8.flatten(), minlength=8), 'route8', d8.shape)
