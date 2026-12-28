#!/usr/bin/env python3
"""Outil (hors jeu) : rues des villes et chemins de campagne en « décalques » posés sur le relief,
petits ponts là où les rues et les chemins traversent l'eau.

    python3 tools/mkrues.py        (puis : godot --headless --path . --script tools/bake_geo.gd)

Entrées : tools/data/geo_orig.bin (géométrie de la 1.5.0), tools/data/orig_sol_*.png,
          assets/world/relief16.bin, assets/world/monde.json
Sorties : assets/world/geo.bin   (sans les anciens rubans de rue surélevés)
          assets/world/rues.bin  (décalques par morceaux de 64 m)
          assets/world/ponts.json
          assets/world/sol_couleur.png, sol_type.png, route8.bin (sol des villes et chemins retouchés)
"""
import json, math, os, struct, sys
import numpy as np
import cv2
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def A(*p): return os.path.join(ROOT, *p)

W, H = 4100, 4450
X0, Z0, STEP = -12400.0, -8800.0, 4.0
SEA = -0.55
CH = 64.0
RES = 0.25              # pixels des masques des villes (m)
REL = np.fromfile(A('assets/world/relief16.bin'), '<u2').reshape(H, W).astype(np.float32) / 20.0 - 60.0
D = json.load(open(A('assets/world/monde.json')))


def h0(x, z):
    """hauteur du sol, même découpage en triangles que le terrain (diagonale b-c)"""
    fx = (np.asarray(x, np.float64) - X0) / STEP
    fz = (np.asarray(z, np.float64) - Z0) / STEP
    i = np.clip(np.floor(fx).astype(np.int64), 0, W - 2)
    j = np.clip(np.floor(fz).astype(np.int64), 0, H - 2)
    tx = fx - i; tz = fz - j
    a = REL[j, i]; b = REL[j, i + 1]; c = REL[j + 1, i]; e = REL[j + 1, i + 1]
    return np.where(tx + tz <= 1.0, a + (b - a) * tx + (c - a) * tz, e + (c - e) * (1 - tx) + (b - e) * (1 - tz))


# ---------------------------------------------------------------- géométrie de la 1.5.0
def load_geo(path):
    raw = open(path, 'rb').read()
    n, = struct.unpack_from('<I', raw, 0); off = 4
    out = []
    for _ in range(n):
        x, z, nv = struct.unpack_from('<ffI', raw, off); off += 12
        p = np.frombuffer(raw, np.float32, nv * 3, off).reshape(-1, 3, 3).copy(); off += nv * 12
        c = np.frombuffer(raw, np.uint8, nv * 4, off).reshape(-1, 3, 4).copy(); off += nv * 4
        out.append([x, z, p, c])
    return out


def save_geo(path, chunks):
    buf = [struct.pack('<I', len(chunks))]
    for x, z, p, c in chunks:
        buf.append(struct.pack('<ffI', x, z, p.shape[0] * 3))
        buf.append(p.astype(np.float32).tobytes()); buf.append(c.astype(np.uint8).tobytes())
    open(path, 'wb').write(b''.join(buf))


chunks = load_geo(A('tools/data/geo_orig.bin'))
P = np.concatenate([c[2] for c in chunks]); C = np.concatenate([c[3][:, 0, :] for c in chunks])
OWN = np.concatenate([np.full(c[2].shape[0], k, np.int32) for k, c in enumerate(chunks)])
LOC = np.concatenate([np.arange(c[2].shape[0]) for c in chunks])
cen = P.mean(1)
nrm = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); area2 = np.linalg.norm(nrm, axis=1)
ny = np.abs(nrm[:, 1]) / np.maximum(area2, 1e-9)
g = h0(cen[:, 0], cen[:, 2]); ab = cen[:, 1] - g
ymin = P[:, :, 1].min(1) - g; ymax = P[:, :, 1].max(1) - g
rgb = C[:, :3].astype(np.float32) / 255.0
mx = rgb.max(1); mn = rgb.min(1); sat = (mx - mn) / np.maximum(mx, 1e-6)
wv = C[:, 3].astype(np.int8)
plain = (wv == 0) & (sat < 0.35)
edges = np.stack([np.linalg.norm(P[:, 1] - P[:, 0], axis=1), np.linalg.norm(P[:, 2] - P[:, 1], axis=1), np.linalg.norm(P[:, 0] - P[:, 2], axis=1)], 1)
thin = area2 / np.maximum(edges.max(1), 1e-6)     # hauteur du triangle sur son plus grand côté
blue = (wv == 0) & (rgb[:, 2] > rgb[:, 0] + 0.2) & (rgb[:, 2] > 0.55) & (ny > 0.9)

towns = D['towns']
tx_ = np.array([t['x'] for t in towns]); tz_ = np.array([t['z'] for t in towns]); tr_ = np.array([t['r'] for t in towns])
# ville la plus proche (distance rapportée au rayon)
dn = np.full(len(P), 1e9); town_of = np.full(len(P), -1)
for k, t in enumerate(towns):
    d = np.hypot(cen[:, 0] - t['x'], cen[:, 2] - t['z'])
    ok = (d < t['r'] + 25.0) & (d / (t['r'] + 25.0) < dn)
    dn[ok] = d[ok] / (t['r'] + 25.0); town_of[ok] = k
intown = town_of >= 0
street = intown & plain & (ny > 0.95) & (ab > -0.03) & (ab <= 0.10)
curb = intown & plain & (ny > 0.95) & (ab > 0.10) & (ab <= 0.18) & (thin < 0.45)
side_c = intown & plain & (ny < 0.35) & (ymin > -0.04) & (ymin < 0.09) & (ymax > 0.08) & (ymax < 0.19)
water_t = intown & blue & (ab > -0.1) & (ab < 0.35)
print('rubans de rue', street.sum(), 'bordures', curb.sum(), 'côtés candidats', side_c.sum(), 'eau des canaux', water_t.sum())

drop = street | curb


def raster(idx, x0, z0, w, h):
    m = np.zeros((h, w), np.uint8)
    if len(idx) == 0: return m
    pts = np.round(((P[idx][:, :, [0, 2]] - [x0, z0]) / RES - 0.5) * 16).astype(np.int32)
    cv2.fillPoly(m, list(pts.reshape(-1, 3, 1, 2)), 255, cv2.LINE_8, 4)
    return m


def bilin(img, fx, fz):
    """échantillonnage bilinéaire (coordonnées en pixels, centres des pixels)"""
    hh, ww = img.shape[:2]
    fx = np.clip(fx - 0.5, 0, ww - 1.001); fz = np.clip(fz - 0.5, 0, hh - 1.001)
    i = fx.astype(int); j = fz.astype(int); ax = fx - i; az = fz - j
    i1 = np.minimum(i + 1, ww - 1); j1 = np.minimum(j + 1, hh - 1)
    if img.ndim == 3: ax = ax[..., None]; az = az[..., None]
    return (img[j, i] * (1 - ax) + img[j, i1] * ax) * (1 - az) + (img[j1, i] * (1 - ax) + img[j1, i1] * ax) * az


# ---------------------------------------------------------------- décalques
OUT = {}     # (couche, cx, cz) -> [sommets, sd, larg, grad, couleurs, indices]


def emit(layer, xs, zs, sd, hw, gx, gz, col, keep, lift):
    """grille régulière (xs, zs) ; on garde les cases où keep[j, i] ; découpage par morceaux de 64 m"""
    nzr, nxr = sd.shape
    cells = np.argwhere(keep)
    if len(cells) == 0: return
    yy = h0(xs[None, :].repeat(nzr, 0), zs[:, None].repeat(nxr, 1)) + lift
    ccx = np.floor((xs[cells[:, 1]] + 0.01) / CH).astype(int); ccz = np.floor((zs[cells[:, 0]] + 0.01) / CH).astype(int)
    for key in set(zip(ccx.tolist(), ccz.tolist())):
        sel = cells[(ccx == key[0]) & (ccz == key[1])]
        k = (layer, key[0], key[1])
        if k not in OUT: OUT[k] = [[], [], [], [], [], [], {}]
        o = OUT[k]; vmap = o[6]
        cxw = (key[0] + 0.5) * CH; czw = (key[1] + 0.5) * CH

        def vid(j, i):
            q = (round(float(xs[i]) * 4), round(float(zs[j]) * 4))
            v = vmap.get(q)
            if v is None:
                v = len(o[0]); vmap[q] = v
                o[0].append((xs[i] - cxw, yy[j, i], zs[j] - czw)); o[1].append(sd[j, i]); o[2].append(hw[j, i])
                o[3].append((gx[j, i], gz[j, i])); o[4].append(col[j, i])
            return v
        for j, i in sel:
            a = vid(j, i); b = vid(j, i + 1); c = vid(j + 1, i); e = vid(j + 1, i + 1)
            o[5].extend((a, b, c, b, e, c))


ORIG_COL = np.array(Image.open(A('tools/data/orig_sol_couleur.png')).convert('RGB'))
ORIG_TY = np.array(Image.open(A('tools/data/orig_sol_type.png')))
street_lo = np.zeros((H, W), np.float32)       # couverture des rues à 4 m (pour le sol vu de loin)
canal_deco = {"lily": [], "reed": []}
canal_lo = np.zeros((H, W), np.float32)        # eau des canaux à 4 m (pas d'herbe dedans)
street_col = np.zeros((H, W, 3), np.float32)
town_with_streets = set()
canal_bridges = []

for k, t in enumerate(towns):
    idx = np.where(drop & (town_of == k))[0]
    if len(idx) < 30: continue
    town_with_streets.add(k)
    lo = P[idx][:, :, [0, 2]].reshape(-1, 2).min(0) - 6.0; hi = P[idx][:, :, [0, 2]].reshape(-1, 2).max(0) + 6.0
    lo = np.floor(lo / 4.0) * 4.0; hi = np.ceil(hi / 4.0) * 4.0
    w = int(round((hi[0] - lo[0]) / RES)); h = int(round((hi[1] - lo[1]) / RES))
    m = raster(idx, lo[0], lo[1], w, h)
    # couleur des rues de la ville
    colimg = np.zeros((h, w, 3), np.float32)
    pts = np.round(((P[idx][:, :, [0, 2]] - lo) / RES - 0.5) * 16).astype(np.int32)
    for tri, cc in zip(pts.reshape(-1, 3, 1, 2), rgb[idx]):
        cv2.fillPoly(colimg, [tri], tuple(float(v) for v in cc), cv2.LINE_8, 4)
    # on bouche les petites encoches (angles des rubans), on retire les miettes
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
    nlab, lab, stats, _ = cv2.connectedComponentsWithStats(m, 8)
    for q in range(1, nlab):
        if stats[q, cv2.CC_STAT_AREA] < 3.0 / (RES * RES): m[lab == q] = 0
    din = cv2.distanceTransform(m, cv2.DIST_L2, 5) * RES
    dout = cv2.distanceTransform(255 - m, cv2.DIST_L2, 5) * RES
    sdi = (din - dout).astype(np.float32)
    sdi = cv2.GaussianBlur(sdi, (0, 0), 1.2)          # bords réguliers
    gzi, gxi = np.gradient(sdi)
    gn = np.maximum(np.hypot(gxi, gzi), 1e-6); gxi /= gn; gzi /= gn
    msk = (m > 0).astype(np.float32)
    bl = cv2.GaussianBlur(msk, (0, 0), 12)
    colb = cv2.GaussianBlur(colimg * msk[..., None], (0, 0), 12) / np.maximum(bl[..., None], 1e-4)
    med = np.median(rgb[idx], 0)
    colb = colb * 0.5 + med * 0.5
    # eau des canaux de la ville : pas de rue sur l'eau ; petits ponts là où une rue traverse
    widx = np.where(water_t & (town_of == k))[0]
    if len(widx):
        wm = raster(widx, lo[0], lo[1], w, h)
        wm = cv2.morphologyEx(wm, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
        wy = float(np.median(cen[widx, 1]))
        cross = ((m > 0) & (wm > 0)).astype(np.uint8)
        nlab, lab, stats, cents = cv2.connectedComponentsWithStats(cross, 8)
        found = []
        for q in range(1, nlab):
            if stats[q, cv2.CC_STAT_AREA] * RES * RES < 3.0: continue
            comp = np.argwhere(lab == q)[::5]          # (z, x)
            hits = []
            for (pz, px) in comp:
                y0_, y1_ = max(0, pz - 40), min(h, pz + 40); x0_, x1_ = max(0, px - 40), min(w, px + 40)
                sub = np.argwhere(wm[y0_:y1_, x0_:x1_] > 0).astype(np.float64)
                if len(sub) < 20: continue
                sub -= sub.mean(0)
                ev, evec = np.linalg.eigh(np.cov(sub.T))
                tz_, tx_ = evec[:, 0]                   # en travers du canal (z, x)
                ok = True; ends = []
                for sg in (-1, 1):
                    st = 0
                    while st < 120:
                        qx = int(round(px + tx_ * st * sg)); qz = int(round(pz + tz_ * st * sg))
                        if qx < 0 or qz < 0 or qx >= w or qz >= h or wm[qz, qx] == 0: break
                        st += 1
                    if st >= 120: ok = False; break
                    for far in (5, 9, 13):          # la rue continue bien en s'éloignant du canal
                        qx = int(round(px + tx_ * (st + far) * sg)); qz = int(round(pz + tz_ * (st + far) * sg))
                        if qx < 0 or qz < 0 or qx >= w or qz >= h or m[qz, qx] == 0: ok = False; break
                    if not ok: break
                    ends.append(st)
                if ok: hits.append((px, pz, tx_, tz_, ends[0], ends[1], evec[1, 1], evec[0, 1]))
            if not hits: continue
            hits = np.array(hits, np.float64)
            # regroupement le long du canal
            ux, uz = hits[0, 6], hits[0, 7]
            proj = hits[:, 0] * ux + hits[:, 1] * uz
            order = np.argsort(proj); proj = proj[order]; hits = hits[order]
            groups = [[0]]
            for i in range(1, len(proj)):
                if proj[i] - proj[i - 1] > 6: groups.append([i])
                else: groups[-1].append(i)
            for gi in groups:
                if (proj[gi[-1]] - proj[gi[0]]) * RES < 1.0 and len(gi) < 3: continue
                hh_ = hits[gi]
                px, pz, tx_, tz_, e0, e1 = hh_[len(gi) // 2, :6]
                axv = np.array([tx_, tz_]); axv /= np.linalg.norm(axv)
                mid = np.array([lo[0] + (px + 0.5) * RES, lo[1] + (pz + 0.5) * RES]) + axv * (e1 - e0) * 0.5 * RES
                half = (e0 + e1) * 0.5 * RES + 1.0
                if half * 2 > 24: continue
                wid = float(np.clip((proj[gi[-1]] - proj[gi[0]]) * RES + 1.0, 2.6, 4.2))
                if any(np.hypot(*(mid - f)) < 5 for f in found): continue
                p0_ = mid - axv * half; p1_ = mid + axv * half
                ya, yb = float(h0(p0_[0], p0_[1])), float(h0(p1_[0], p1_[1]))
                if abs(ya - yb) > 0.8 or min(ya, yb) < wy - 0.4: continue
                found.append(mid)
                p0 = mid - axv * half; p1 = mid + axv * half
                canal_bridges.append({'a': [round(float(p0[0]), 2), round(float(p0[1]), 2)], 'b': [round(float(p1[0]), 2), round(float(p1[1]), 2)],
                                      'w': round(wid, 2), 'y0': round(float(h0(p0[0], p0[1])), 2), 'y1': round(float(h0(p1[0], p1[1])), 2),
                                      'eau': round(wy, 2), 'type': 'pierre', 'ville': t['id']})
        # nénuphars et quelques roseaux dans les canaux (loin des ponts)
        dw = cv2.distanceTransform(wm, cv2.DIST_L2, 5) * RES
        rng = np.random.default_rng(k * 7919 + 13)
        ys_, xs_ = np.nonzero(wm[::4, ::4] > 0)
        for jj_, ii_ in zip(ys_ * 4, xs_ * 4):
            de = dw[jj_, ii_]
            wx_ = lo[0] + (ii_ + 0.5) * RES; wz_ = lo[1] + (jj_ + 0.5) * RES
            if any(math.hypot(wx_ - (b['a'][0] + b['b'][0]) / 2, wz_ - (b['a'][1] + b['b'][1]) / 2) < 6.0 for b in canal_bridges if b['ville'] == t['id']): continue
            cl = math.sin(wx_ * 0.21 + wz_ * 0.13) * math.cos(wz_ * 0.17 - wx_ * 0.09)
            q = rng.random()
            if 0.7 < de < 2.2 and cl > 0.2 and q < 0.16:
                canal_deco["lily"].append([round(wx_, 2), round(wy + 0.012, 3), round(wz_, 2), round(0.7 + rng.random() * 0.5, 2), round(rng.random() * 6.28, 2)])
            elif de < 0.55 and cl > 0.45 and q < 0.05:
                canal_deco["reed"].append([round(wx_, 2), round(wy - 0.05, 3), round(wz_, 2), round(0.55 + rng.random() * 0.3, 2), round(rng.random() * 6.28, 2)])
        wsm = cv2.resize((wm > 0).astype(np.float32), (int(round(w * RES / 4)), int(round(h * RES / 4))), interpolation=cv2.INTER_AREA)
        i0_ = int((lo[0] - X0) / 4); j0_ = int((lo[1] - Z0) / 4)
        canal_lo[j0_:j0_ + wsm.shape[0], i0_:i0_ + wsm.shape[1]] = np.maximum(canal_lo[j0_:j0_ + wsm.shape[0], i0_:i0_ + wsm.shape[1]], wsm)
        # les rues s'arrêtent au bord de l'eau
        m[cv2.dilate(wm, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))) > 0] = 0
        din = cv2.distanceTransform(m, cv2.DIST_L2, 5) * RES
        dout = cv2.distanceTransform(255 - m, cv2.DIST_L2, 5) * RES
        sdi = cv2.GaussianBlur((din - dout).astype(np.float32), (0, 0), 1.2)
        gzi, gxi = np.gradient(sdi)
        gn = np.maximum(np.hypot(gxi, gzi), 1e-6); gxi /= gn; gzi /= gn
        msk = (m > 0).astype(np.float32)
    # maillage : grille de 1 m alignée sur le monde
    xs = np.arange(lo[0], hi[0] + 0.01, 1.0); zs = np.arange(lo[1], hi[1] + 0.01, 1.0)
    fx = (xs - lo[0]) / RES; fz = (zs - lo[1]) / RES
    FX, FZ = np.meshgrid(fx, fz)
    sd = bilin(sdi, FX, FZ); gx = bilin(gxi, FX, FZ); gz = bilin(gzi, FX, FZ)
    col = np.clip(bilin(colb, FX, FZ) * 255, 0, 255).astype(np.uint8)
    col = np.concatenate([col, np.full(col.shape[:2] + (1,), 255, np.uint8)], 2)
    hw = np.zeros_like(sd)
    q4 = np.stack([sd[:-1, :-1], sd[:-1, 1:], sd[1:, :-1], sd[1:, 1:]]).max(0)
    emit(0, xs, zs, sd, hw, gx, gz, col, q4 > -1.0, 0.03)
    # couverture à 4 m pour le sol lointain
    i0 = int((lo[0] - X0) / 4); j0 = int((lo[1] - Z0) / 4)
    small = cv2.resize(msk, (int(round(w * RES / 4)), int(round(h * RES / 4))), interpolation=cv2.INTER_AREA)
    csm = cv2.resize(colb, (small.shape[1], small.shape[0]), interpolation=cv2.INTER_AREA)
    hh_, ww_ = small.shape
    street_lo[j0:j0 + hh_, i0:i0 + ww_] = np.maximum(street_lo[j0:j0 + hh_, i0:i0 + ww_], small)
    street_col[j0:j0 + hh_, i0:i0 + ww_] = np.where(small[..., None] > 0.01, csm, street_col[j0:j0 + hh_, i0:i0 + ww_])
    print('  %-12s %4d x %4d px, %5d triangles retirés' % (t['id'], w, h, len(idx)))

# bordures (côtés verticaux) des rubans retirés : on les enlève aussi s'ils touchent une rue
side_idx = np.where(side_c)[0]
if len(side_idx):
    near = np.zeros(len(side_idx), bool)
    pts_r = cen[curb][:, [0, 2]]
    from scipy.spatial import cKDTree
    tree = cKDTree(pts_r)
    dd, _ = tree.query(cen[side_idx][:, [0, 2]], k=1)
    near = dd < 0.9
    drop[side_idx[near]] = True
    print('côtés de bordures retirés', near.sum())

# ---------------------------------------------------------------- chemins de campagne
HW_ROAD = 2.0
roads = [np.array(r, np.float64) for r in D['roads']]
big = [k for k in town_with_streets if not towns[k].get('vil')]
segs = []
for ri, r in enumerate(roads):
    for a, b in zip(r[:-1], r[1:]): segs.append((a, b, ri))
SA = np.array([s[0] for s in segs]); SB = np.array([s[1] for s in segs]); SR = np.array([s[2] for s in segs])
def resample(r, step):
    L = np.hypot(*np.diff(r, axis=0).T); cum = np.concatenate([[0], np.cumsum(L)])
    ss = np.arange(0, cum[-1], step)
    seg = np.clip(np.searchsorted(cum, ss, 'right') - 1, 0, len(r) - 2)
    tt = (ss - cum[seg]) / np.maximum(L[seg], 1e-6)
    return r[seg] + (r[seg + 1] - r[seg]) * tt[:, None]


# teinte de chaque chemin : couleur peinte d'origine le long de son tracé
road_tint = []
for r in roads:
    pts = resample(r, 6.0)
    ii = np.clip(((pts[:, 0] - X0) / 4).astype(int), 0, W - 1); jj = np.clip(((pts[:, 1] - Z0) / 4).astype(int), 0, H - 1)
    road_tint.append(np.median(ORIG_COL[jj, ii].astype(np.float32), 0))


def seg_dist(px, pz, a, b):
    d = b - a; L2 = max(d @ d, 1e-9)
    t = np.clip(((px - a[0]) * d[0] + (pz - a[1]) * d[1]) / L2, 0, 1)
    return np.hypot(px - (a[0] + t * d[0]), pz - (a[1] + t * d[1]))


slo = np.minimum(SA, SB) - (HW_ROAD + 4); shi = np.maximum(SA, SB) + (HW_ROAD + 4)
cks = set()
for a, b in zip(SA, SB):
    L = np.hypot(*(b - a)); n = max(2, int(L / 16) + 2)
    for s in np.linspace(0, 1, n):
        p = a + (b - a) * s
        for ox in (-6, 0, 6):
            for oz in (-6, 0, 6): cks.add((int(math.floor((p[0] + ox) / CH)), int(math.floor((p[1] + oz) / CH))))
GR = 2.0
road_lo = np.zeros((H, W), np.float32)
for (ci, cj) in sorted(cks):
    x0 = ci * CH; z0 = cj * CH
    sel = np.where((shi[:, 0] >= x0) & (slo[:, 0] <= x0 + CH) & (shi[:, 1] >= z0) & (slo[:, 1] <= z0 + CH))[0]
    if len(sel) == 0: continue
    xs = np.arange(x0, x0 + CH + 0.01, GR); zs = np.arange(z0, z0 + CH + 0.01, GR)
    X, Z = np.meshgrid(xs, zs)
    best = np.full(X.shape, 1e9); bri = np.zeros(X.shape, int); bgx = np.zeros(X.shape); bgz = np.zeros(X.shape)
    for s in sel:
        a = SA[s]; b = SB[s]; d = b - a; L2 = max(d @ d, 1e-9)
        t = np.clip(((X - a[0]) * d[0] + (Z - a[1]) * d[1]) / L2, 0, 1)
        qx = X - (a[0] + t * d[0]); qz = Z - (a[1] + t * d[1]); dd = np.hypot(qx, qz)
        bt = dd < best
        best = np.where(bt, dd, best); bri = np.where(bt, SR[s], bri)
        bgx = np.where(bt, qx / np.maximum(dd, 1e-6), bgx); bgz = np.where(bt, qz / np.maximum(dd, 1e-6), bgz)
    sd = HW_ROAD - best
    # dans les villes à rues, le chemin s'arrête (les rues prennent le relais)
    for k in big:
        t = towns[k]
        dt = np.hypot(X - t['x'], Z - t['z'])
        sd = np.minimum(sd, np.where(dt < t['r'] - 14, -9.0, 9.0))
    sd = np.minimum(sd, np.where(h0(X, Z) < SEA - 0.3, -9.0, 9.0))      # sous l'eau profonde : rien
    keep = np.stack([sd[:-1, :-1], sd[:-1, 1:], sd[1:, :-1], sd[1:, 1:]]).max(0) > -1.6
    if not keep.any(): continue
    col = np.zeros(X.shape + (4,), np.uint8)
    tint = np.array(road_tint)[bri]
    col[..., :3] = np.clip(tint, 0, 255).astype(np.uint8); col[..., 3] = 255
    hw = np.full(X.shape, HW_ROAD, np.float32)
    emit(1, xs, zs, sd.astype(np.float32), hw, -bgx, -bgz, col, keep, 0.02)
    # couverture à 4 m
    ii = ((X[::2, ::2] - X0) / 4).astype(int); jj = ((Z[::2, ::2] - Z0) / 4).astype(int)
    ok = (ii >= 0) & (jj >= 0) & (ii < W) & (jj < H)
    cov = np.clip((sd[::2, ::2] + 1.0) / 3.0, 0, 1)
    road_lo[jj[ok], ii[ok]] = np.maximum(road_lo[jj[ok], ii[ok]], cov[ok])

# ---------------------------------------------------------------- ponts des chemins
walks = D['walks']
bridges = list(canal_bridges)
for ri, r in enumerate(roads):
    pts = resample(r, 0.5); ss = pts
    wet = h0(pts[:, 0], pts[:, 1]) < SEA + 0.05
    s = 0
    while s < len(ss):
        if not wet[s]: s += 1; continue
        e = s
        while e + 1 < len(ss) and wet[e + 1]: e += 1
        span = (e - s + 1) * 0.5
        if 1.5 <= span <= 60.0 and s > 0 and e < len(ss) - 1:
            a = pts[max(0, s - 4)]; b = pts[min(len(ss) - 1, e + 4)]
            mid = (a + b) / 2
            # pas de pont si une passerelle de la 1.5.0 est déjà là, ou dans une ville à canal
            nearw = any(seg_dist(mid[0], mid[1], np.array(wk[:2], float), np.array(wk[2:4], float)) < wk[4] + 8 for wk in walks)
            intown_ = any(math.hypot(mid[0] - towns[k]['x'], mid[1] - towns[k]['z']) < towns[k]['r'] - 10 for k in big)
            if not nearw and not intown_:
                y0 = float(h0(a[0], a[1])); y1 = float(h0(b[0], b[1]))
                bridges.append({'a': [round(float(a[0]), 2), round(float(a[1]), 2)], 'b': [round(float(b[0]), 2), round(float(b[1]), 2)],
                                'w': 3.4, 'y0': round(y0, 2), 'y1': round(y1, 2), 'eau': SEA,
                                'type': 'pierre' if span <= 14 else 'bois', 'ville': ''})
        s = e + 1
# doublons (deux chemins qui passent au même gué)
uniq = []
for b in bridges:
    m_ = np.array([(b['a'][0] + b['b'][0]) / 2, (b['a'][1] + b['b'][1]) / 2])
    if all(np.hypot(*(m_ - np.array([(u['a'][0] + u['b'][0]) / 2, (u['a'][1] + u['b'][1]) / 2]))) > 6 for u in uniq): uniq.append(b)
bridges = uniq
print('ponts : %d sur les canaux, %d sur les chemins' % (sum(1 for b in bridges if b['ville']), sum(1 for b in bridges if not b['ville'])))
json.dump(bridges, open(A('assets/world/ponts.json'), 'w'), ensure_ascii=False, separators=(',', ':'))

# ---------------------------------------------------------------- passage libre aux ponts des canaux
# (murets et bornes du bord du canal retirés sous le tablier, visuellement et pour les collisions)
coll = json.load(open(A('tools/data/orig_collisions.json')))
def in_bridge(px, pz, b, pad):
    a = np.array(b['a']); e = np.array(b['b']); L = max(np.hypot(*(e - a)), 0.01); u = (e - a) / L; v = np.array([-u[1], u[0]])
    rx = np.asarray(px) - a[0]; rz = np.asarray(pz) - a[1]
    t = (rx * u[0] + rz * u[1]) / L; lat = np.abs(rx * v[0] + rz * v[1])
    return (t > -0.03) & (t < 1.03) & (lat < b['w'] * 0.5 + pad)
nc0 = len(coll['circles'])
for b in bridges:
    if not b['ville']: continue
    keep = [c for c in coll['circles'] if not in_bridge(c[0], c[1], b, c[2] + 0.2)]
    coll['circles'] = keep
    sel = in_bridge(cen[:, 0], cen[:, 2], b, 0.25) & (ymax < 1.7) & ~blue & ~drop
    drop |= sel
print('ponts des canaux : %d obstacles retirés' % (nc0 - len(coll['circles'])))
# obstacles invisibles : la 1.5.0 avait aussi exporté les arbres, cabanes et clôtures qu'elle
# semait elle-même autour du joueur ; la version Godot sème les siens (avec leurs obstacles).
# On ne garde que les obstacles adossés à quelque chose de visible.
from scipy.spatial import cKDTree
veg0 = json.load(open(A('tools/data/orig_vegetation.json')))
vp = [np.array(a, np.float64).reshape(-1, 5)[:, [0, 2]] for k, a in veg0.items() if not k.startswith('g') and not k.startswith('flower') and len(a)]
vt = cKDTree(np.concatenate(vp))
hs_ = np.array([[hh[0], hh[2]] for hh in D['houses']]); ht = cKDTree(hs_)
gsel = (~drop) & (ab > 0.1) & (ymax - (cen[:, 1] - ab) < 9.0)
gpts = cen[gsel][:, [0, 2]]; gt = cKDTree(gpts)
ci = np.array(coll['circles'], np.float64)
dv, _ = vt.query(ci[:, :2]); dh_, _ = ht.query(ci[:, :2])
keep = (dv < 1.0) | (dh_ < 9.0)
for i in np.where(~keep)[0]:
    if gt.query_ball_point(ci[i, :2], ci[i, 2] + 0.5, return_length=True) > 0: keep[i] = True
coll['circles'] = [c for c, k_ in zip(coll['circles'], keep) if k_]
kb = []
for b in coll['boxes']:
    x0, z0, x1, z1 = b[:4]
    idx = gt.query_ball_point([(x0 + x1) / 2, (z0 + z1) / 2], math.hypot(x1 - x0, z1 - z0) / 2 + 0.3)
    inside = any(x0 - 0.3 <= gpts[i, 0] <= x1 + 0.3 and z0 - 0.3 <= gpts[i, 1] <= z1 + 0.3 for i in idx)
    hin = bool(((hs_[:, 0] >= x0 - 1) & (hs_[:, 0] <= x1 + 1) & (hs_[:, 1] >= z0 - 1) & (hs_[:, 1] <= z1 + 1)).any())
    if inside or hin: kb.append(b)
print('obstacles invisibles retirés : %d cercles, %d boîtes' % ((~keep).sum() - 0, len(coll['boxes']) - len(kb)))
coll['boxes'] = kb
json.dump(coll, open(A('assets/world/collisions.json'), 'w'), separators=(',', ':'))

# ---------------------------------------------------------------- écriture des décalques
buf = []; ntri = 0; nch = 0
for (layer, ci, cj), o in sorted(OUT.items()):
    nv = len(o[0]); ni = len(o[5])
    if ni == 0: continue
    assert nv < 65536
    buf.append(struct.pack('<IffII', layer, (ci + 0.5) * CH, (cj + 0.5) * CH, nv, ni))
    buf.append(np.array(o[0], np.float32).tobytes())
    buf.append(np.stack([np.array(o[1], np.float32), np.array(o[2], np.float32)], 1).tobytes())
    buf.append(np.array(o[3], np.float32).tobytes())
    buf.append(np.array(o[4], np.uint8).tobytes())
    buf.append(np.array(o[5], np.uint16).tobytes())
    if ni % 2: buf.append(b'\0\0')
    ntri += ni // 3; nch += 1
open(A('assets/world/rues.bin'), 'wb').write(struct.pack('<I', nch) + b''.join(buf))
print('décalques : %d morceaux, %d triangles, %.1f Mo' % (nch, ntri, sum(len(b) for b in buf) / 1e6))

# ---------------------------------------------------------------- géométrie sans les rubans
for k, c in enumerate(chunks):
    sel = drop[OWN == k]
    if sel.any():
        c[2] = c[2][~sel]; c[3] = c[3][~sel]
save_geo(A('assets/world/geo.bin'), chunks)
print('géométrie : %d triangles retirés sur %d' % (drop.sum(), len(drop)))

# ---------------------------------------------------------------- sol vu de loin
col = ORIG_COL.astype(np.float32); ty = ORIG_TY.astype(np.float32)
# 1) sol des villes : plus de grand disque pavé ; pelouse et terre battue entre les rues
pave = ty[:, :, 1] > 20
hole = pave.astype(np.uint8) * 255
hole = cv2.dilate(hole, np.ones((3, 3), np.uint8))
# 2) anciens chemins peints trop larges et en escalier, sous les nouveaux chemins
rl = (road_lo > 0.02) & (ORIG_TY[:, :, 0] > 60)
hole2 = cv2.dilate(rl.astype(np.uint8) * 255, np.ones((3, 3), np.uint8))
both = np.maximum(hole, hole2)
inp = cv2.inpaint(ORIG_COL[:, :, ::-1].copy(), both, 6, cv2.INPAINT_TELEA)[:, :, ::-1].astype(np.float32)
# lissage de l'intérieur rebouché
inb = cv2.GaussianBlur(inp, (0, 0), 3)
fill = (both > 0)[..., None]
col = np.where(fill, inb, col)
# terre battue près des rues, pavés sous les rues
dstreet = cv2.distanceTransform(((street_lo < 0.15) * 255).astype(np.uint8), cv2.DIST_L2, 3) * 4.0
inbig = cv2.dilate(hole, np.ones((5, 5), np.uint8)) > 0
dirt = np.clip(1.0 - dstreet / 7.0, 0, 1) * 0.55 * inbig
ty[:, :, 1] = np.where(inbig, street_lo * 255, ty[:, :, 1])
ty[:, :, 0] = np.where(inbig, np.maximum(dirt * 255, 0), ty[:, :, 0])
sc = street_col * 255
col = np.where((street_lo > 0.01)[..., None], col * (1 - street_lo[..., None]) + sc * street_lo[..., None], col)
# chemins : trace douce, la terre vient de la texture du terrain
rcov = cv2.GaussianBlur(road_lo, (0, 0), 0.8)
ty[:, :, 0] = np.where(hole2 > 0, rcov * 200, np.maximum(ty[:, :, 0], rcov * 200))
dirtc = np.array([150, 116, 78], np.float32)
col = col * (1 - rcov[..., None] * 0.35) + dirtc * rcov[..., None] * 0.35
Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).save(A('assets/world/sol_couleur.png'))
Image.fromarray(np.clip(ty, 0, 255).astype(np.uint8)).save(A('assets/world/sol_type.png'))

# ---------------------------------------------------------------- décor des canaux
veg = json.load(open(A('tools/data/orig_vegetation.json')))
for kk, lst in canal_deco.items():
    veg[kk] = [v for e in lst for v in e]
json.dump(veg, open(A('assets/world/vegetation.json'), 'w'), separators=(',', ':'))
print('canaux : %d nénuphars, %d roseaux' % (len(canal_deco['lily']), len(canal_deco['reed'])))

# ---------------------------------------------------------------- herbe entre les rues des villes
s8 = np.fromfile(A('tools/data/orig_sol8.bin'), np.uint8).reshape(2225, 2050).copy()
colf = np.clip(col, 0, 255) / 255.0
yy8, xx8 = np.mgrid[0:2225, 0:2050]
cxw = X0 + xx8 * 8 + 4; czw = Z0 + yy8 * 8 + 4
st8 = cv2.resize(street_lo, (2050, 2225), interpolation=cv2.INTER_AREA) if False else street_lo[:4450:2, :4100:2][:2225, :2050]
for k in town_with_streets:
    t = towns[k]
    if t.get('vil'): continue
    d = np.hypot(cxw - t['x'], czw - t['z'])
    cn8 = cv2.dilate((canal_lo[:4450:2, :4100:2][:2225, :2050] > 0.01).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    m8 = (d < t['r'] - 3) & (s8 == 3) & (st8 < 0.05) & ~cn8
    if not m8.any(): continue
    c = colf[np.clip(((czw[m8] - Z0) / 4).astype(int), 0, H - 1), np.clip(((cxw[m8] - X0) / 4).astype(int), 0, W - 1)]
    cls = np.where(c.min(1) > 0.72, 6, np.where((c[:, 1] > c[:, 0] + 0.03) & (c[:, 1] > c[:, 2] + 0.05), 1, np.where(c[:, 0] > c[:, 2] + 0.1, 4, 3)))
    s8[m8] = cls
# anciens chemins peints (cases « chemin » de 8 m) le long des nouveaux chemins : redeviennent des prés
rd8 = cv2.distanceTransform(255 - cv2.resize((road_lo > 0.3).astype(np.uint8) * 255, (2050, 2225), interpolation=cv2.INTER_NEAREST), cv2.DIST_L2, 3) * 8.0
s8[(s8 == 2) & (rd8 < 24.0)] = 1
s8.tofile(A('assets/world/sol8.bin'))

# ---------------------------------------------------------------- distance aux chemins (herbe, PNJ)
# distance exacte (centre de chaque case de 8 m -> chemin le plus proche), puis rues et canaux
dist8 = np.full((2225, 2050), 63.75, np.float32)
for a_, b_ in zip(SA, SB):
    lo_ = np.minimum(a_, b_) - 40.0; hi_ = np.maximum(a_, b_) + 40.0
    i0 = max(0, int((lo_[0] - X0) / 8)); i1 = min(2050, int((hi_[0] - X0) / 8) + 1)
    j0 = max(0, int((lo_[1] - Z0) / 8)); j1 = min(2225, int((hi_[1] - Z0) / 8) + 1)
    if i0 >= i1 or j0 >= j1: continue
    Xc = X0 + np.arange(i0, i1) * 8 + 4.0; Zc = Z0 + np.arange(j0, j1) * 8 + 4.0
    XX, ZZ = np.meshgrid(Xc, Zc)
    dd = seg_dist(XX, ZZ, a_, b_).astype(np.float32)
    dist8[j0:j1, i0:i1] = np.minimum(dist8[j0:j1, i0:i1], dd)
dist8[(street_lo[:4450:2, :4100:2][:2225, :2050] > 0.2)] = 0.0
dist8[(canal_lo[:4450:2, :4100:2][:2225, :2050] > 0.05)] = 0.0
dt = dist8
r8 = np.clip(dt * 4.0, 0, 255).astype(np.uint8)
r8 = r8[:2225, :2050]
r8.tofile(A('assets/world/route8.bin'))
print('fini')
