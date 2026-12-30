#!/usr/bin/env python3
"""Plans des villes de Fiora (générateur commun à toutes les villes et villages).

Une ville n'est pas un quadrillage : on sème des points plus serrés au centre qu'aux abords et on
trace les frontières entre eux (cellules de Voronoï) ; ces frontières, courbées et de largeurs
différentes, deviennent les rues : rues principales du centre vers les entrées, rues de travers,
ruelles étroites, impasses ; quelques petites places aux carrefours. Les grands bâtiments (place
du Marché, hôtel de ville, cathédrale ou église, maison de guilde, parc) sont posés d'abord.
Les maisons s'alignent ensuite le long des rues, des deux côtés, en suivant leurs courbes, là où il
reste de la place (grille d'occupation au demi-mètre) : les îlots ont des formes et des tailles
différentes, avec des cours et des jardins au milieu.

usage : plan_ville.py --ville magnolia --entree /tmp/orig2 --sortie /tmp/orig3
  (relief.r16, rugosite.u8, arbres.u8, ctl1.png, ctl2.png de --entree ; la sortie sert à routes.py)
"""
import argparse, json, math, os, shutil, struct
import numpy as np
from scipy import ndimage
from scipy.spatial import Voronoi, cKDTree
from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("--projet", default=os.path.join(os.path.dirname(__file__), "..", ".."))
ap.add_argument("--ville", default="magnolia")
ap.add_argument("--entree", default="/tmp/orig2")
ap.add_argument("--sortie", default="/tmp/orig3")
ap.add_argument("--graine", type=int, default=1207)
A = ap.parse_args()
PROJ = os.path.abspath(A.projet)
MONDE = os.path.join(PROJ, "assets", "monde")
os.makedirs(A.sortie, exist_ok=True)
rng = np.random.default_rng(A.graine)

N, HALF = 4097, 16384.0
rj = json.load(open(os.path.join(MONDE, "relief.json")))
HS = (rj["hmax"] - rj["hmin"]) / 65535.0
H = rj["hmin"] + np.fromfile(os.path.join(A.entree, "relief.r16"), "<u2").reshape(N, N).astype(np.float64) * HS

def sol(x, z):
    return ndimage.map_coordinates(H, [(np.asarray(z) + HALF) / 8.0, (np.asarray(x) + HALF) / 8.0], order=1, mode="nearest")

lieu = [l for l in json.load(open(os.path.join(MONDE, "lieux.json")))["lieux"] if l["id"] == A.ville][0]
CX, CZ = float(lieu["x"]), float(lieu["z"])

# ---------------------------------------------------------------- réglages par ville
CFG = {
    "magnolia": dict(R=440.0, rho=(30.0, 62.0), riviere=True, cathedrale=True, hotel=True, guilde=True, parc=True,
                     larg=(5.5, 9.5), prof=(8.5, 12.5), etages=(1.6, 2.4)),
}
cfg = CFG[A.ville]
R = cfg["R"]

# ---------------------------------------------------------------- rivières, axe de la ville
b = open(os.path.join(MONDE, "eaux.bin"), "rb").read()
nl, nr = struct.unpack("<II", b[4:12]); o = 12
LACS = []
for k in range(nl):
    lvl, cnt = struct.unpack("<fI", b[o:o + 8]); o += 8
    xs = np.frombuffer(b, "<u2", cnt, o); o += cnt * 2
    ys = np.frombuffer(b, "<u2", cnt, o); o += cnt * 2
    LACS.append((xs, ys))
RIV = []
for k in range(nr):
    n, = struct.unpack("<I", b[o:o + 4]); o += 4
    RIV.append(np.frombuffer(b, "<f4", n * 6, o).reshape(n, 6).astype(np.float64)); o += n * 24
# points de toutes les rivières tous les 2 m (pour savoir où est l'eau)
rp, rw = [], []
for r in RIV:
    for i in range(len(r) - 1):
        a, c = r[i], r[i + 1]
        L = math.hypot(c[0] - a[0], c[1] - a[1]); m = max(1, int(L / 2.0)); t = (np.arange(m) + 0.5) / m
        rp.append(np.stack([a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t], 1))
        rw.append(np.maximum(a[4] + (c[4] - a[4]) * t, a[5] + (c[5] - a[5]) * t))
RP = np.concatenate(rp); RW = np.concatenate(rw); RTREE = cKDTree(RP)

RIVF = None
if cfg.get("riviere"):
    best = min(((np.min(np.hypot(r[:, 0] - CX, r[:, 1] - CZ)), k) for k, r in enumerate(RIV)))
    riv = RIV[best[1]]
    P = riv[:, :2]
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
    S = np.arange(0, d[-1], 2.0)
    AX = ndimage.gaussian_filter1d(np.stack([np.interp(S, d, P[:, 0]), np.interp(S, d, P[:, 1])], 1), 30.0, axis=0, mode="nearest")
    LVL = ndimage.gaussian_filter1d(np.interp(S, d, riv[:, 2]), 10.0, mode="nearest")
    HWR = ndimage.gaussian_filter1d(np.interp(S, d, np.maximum(riv[:, 4], riv[:, 5])), 10.0, mode="nearest")
    T = np.gradient(AX, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
    NRM = np.stack([-T[:, 1], T[:, 0]], 1)
    i0 = int(np.argmin(np.hypot(AX[:, 0] - CX, AX[:, 1] - CZ)))
    if NRM[i0, 1] > 0: NRM = -NRM
    RIVF = dict(S=S, AX=AX, LVL=LVL, HWR=HWR, T=T, NRM=NRM, S0=S[i0], RW=float(HWR[i0]))
    print("rivière %d : demi-largeur %.1f m, niveau %.1f m" % (best[1], RIVF["RW"], LVL[i0]))

def monde(s, dd):
    """repère de la rivière (le long de l'eau, distance au fil de l'eau) → monde"""
    F = RIVF; s = np.asarray(s, float) + F["S0"]; dd = np.asarray(dd, float)
    return (np.interp(s, F["S"], F["AX"][:, 0]) + np.interp(s, F["S"], F["NRM"][:, 0]) * dd,
            np.interp(s, F["S"], F["AX"][:, 1]) + np.interp(s, F["S"], F["NRM"][:, 1]) * dd)
def repere(s):
    F = RIVF; s = s + F["S0"]
    t = np.array([np.interp(s, F["S"], F["T"][:, 0]), np.interp(s, F["S"], F["T"][:, 1])])
    n = np.array([np.interp(s, F["S"], F["NRM"][:, 0]), np.interp(s, F["S"], F["NRM"][:, 1])])
    return t / np.linalg.norm(t), n / np.linalg.norm(n)

# ---------------------------------------------------------------- grille locale (0,5 m) : eau, pentes, rues, bâtiments
PX = 0.5
W0 = R + 80.0
X0, Z0 = CX - W0, CZ - W0
NG = int(2 * W0 / PX)
def g(x, z):
    return ((np.asarray(x) - X0) / PX, (np.asarray(z) - Z0) / PX)
gx = X0 + (np.arange(NG) + 0.5) * PX
gz = Z0 + (np.arange(NG) + 0.5) * PX
GX, GZ = np.meshgrid(gx, gz)
# eau : rivières (largeur d'eau réelle + 1 m), lacs, mer
dd, kk = RTREE.query(np.stack([GX.ravel(), GZ.ravel()], 1), distance_upper_bound=80.0, workers=-1)
ok = np.isfinite(dd)
eau = np.zeros(GX.size, bool)
eau[ok] = dd[ok] < RW[kk[ok]] + 1.0
eau = eau.reshape(GX.shape)
hg = ndimage.map_coordinates(H, [(GZ + HALF) / 8.0, (GX + HALF) / 8.0], order=1)
eau |= hg < 0.4
for xs, ys in LACS:
    lx = xs.astype(float) * 16.0 - HALF; lz = ys.astype(float) * 16.0 - HALF
    sel = (np.abs(lx - CX) < W0 + 16) & (np.abs(lz - CZ) < W0 + 16)
    for x, z in zip(lx[sel], lz[sel]):
        i0, j0 = g(x - 8, z - 8); i1, j1 = g(x + 8, z + 8)
        eau[max(int(j0), 0):max(int(j1), 0), max(int(i0), 0):max(int(i1), 0)] = True
gy_, gx_ = np.gradient(ndimage.gaussian_filter(hg, 6.0), PX)
pente = np.hypot(gx_, gy_)
# contour irrégulier de la ville
ang = np.arctan2(GZ - CZ, GX - CX)
rr = np.hypot(GX - CX, GZ - CZ)
bord = R * (1.0 + 0.08 * np.sin(3 * ang + 1.3) + 0.06 * np.sin(5 * ang + 0.4) + 0.04 * np.sin(8 * ang + 2.2))
DEDANS = (rr < bord) & ~eau & (pente < 0.32)
if RIVF:
    # près de la rivière : on garde la place des quais
    q = np.stack([GX.ravel(), GZ.ravel()], 1)
    _t = cKDTree(RIVF["AX"]); _, k2 = _t.query(q)
    dv = np.einsum("ij,ij->i", q - RIVF["AX"][k2], RIVF["NRM"][k2]).reshape(GX.shape)
    DEDANS &= np.abs(dv) > RIVF["RW"] + 1.0
print("grille : eau %.2f, pente forte %.2f, dans le contour %.2f, dedans %.2f" % (eau.mean(), (pente >= 0.32).mean(), (rr < bord).mean(), DEDANS.mean()))
OCC = np.zeros(GX.shape, np.uint8)        # 0 libre, 1 hors ville, 2 rue/place, 3 bâtiment
OCC[~DEDANS] = 1

def trace(poly, larg, val):
    """polyligne (monde) de largeur larg marquée dans la grille"""
    im = Image.fromarray(np.zeros(OCC.shape, np.uint8))
    dr = ImageDraw.Draw(im)
    pts = [tuple(np.array(g(p[0], p[1]))) for p in poly]
    w = max(1, int(round(larg / PX)))
    dr.line(pts, fill=1, width=w, joint="curve")
    for p in pts: dr.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=1)
    m = np.asarray(im) > 0
    OCC[m & (OCC != 1)] = val
    return m
def remplit(poly, val):
    im = Image.fromarray(np.zeros(OCC.shape, np.uint8))
    ImageDraw.Draw(im).polygon([tuple(np.array(g(p[0], p[1]))) for p in poly], fill=1)
    m = np.asarray(im) > 0
    OCC[m & (OCC != 1)] = val
    return m
def libre_poly(poly):
    im = Image.fromarray(np.zeros(OCC.shape, np.uint8))
    ImageDraw.Draw(im).polygon([tuple(np.array(g(p[0], p[1]))) for p in poly], fill=1)
    m = np.asarray(im) > 0
    return m.any() and not (OCC[m] != 0).any()

def rect(c, t, l, p):
    """rectangle : centre c, axe t (le long de la façade), largeur l, profondeur p"""
    n = np.array([-t[1], t[0]])
    c = np.asarray(c, float)
    return [c - t * l / 2 - n * p / 2, c + t * l / 2 - n * p / 2, c + t * l / 2 + n * p / 2, c - t * l / 2 + n * p / 2]

RUES = []           # {"hw", "pts", "classe"}
def dans_poly(pt, poly):
    x, z = pt; ins = False
    n = len(poly)
    for i in range(n):
        x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % n]
        if (z1 > z) != (z2 > z) and x < (x2 - x1) * (z - z1) / (z2 - z1 + 1e-12) + x1: ins = not ins
    return ins
def paver(poly):
    """remplit un polygone de pavés : des axes tous les 4 m (rues de classe « pave »)"""
    P = np.array(poly, float)
    mn = P.min(0) - 2; mx = P.max(0) + 2
    for z in np.arange(mn[1] + 2.0, mx[1], 4.0):
        run = []
        for x in np.arange(mn[0], mx[0] + 0.1, 2.0):
            if dans_poly((x, z), poly): run.append((x, z))
            elif run:
                if len(run) > 1: RUES.append({"hw": 2.6, "pts": [[round(float(q[0]), 2), round(float(q[1]), 2)] for q in run], "classe": "pave"})
                run = []
        if len(run) > 1: RUES.append({"hw": 2.6, "pts": [[round(float(q[0]), 2), round(float(q[1]), 2)] for q in run], "classe": "pave"})
BAT = []
ARBRES = []
QUAIS = []
PLACES = []
def ajoute_rue(pts, hw, classe):
    pts = [[round(float(p[0]), 2), round(float(p[1]), 2)] for p in pts]
    if len(pts) >= 2: RUES.append({"hw": hw, "pts": pts, "classe": classe})

# ---------------------------------------------------------------- routes du royaume dans la ville : rues principales
ENTREES = []
for rt in json.load(open(os.path.join(MONDE, "routes.json")))["routes"]:
    if rt.get("ville"): continue
    pts = np.array([[p[0], p[2]] for p in rt["points"]])
    dc = np.hypot(pts[:, 0] - CX, pts[:, 1] - CZ)
    if dc.min() > R: continue
    hw = {1: 3.0, 2: 2.1, 3: 0.75}[rt["classe"]]
    d0 = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]
    ss = np.arange(0, d0[-1], 1.0)
    q = np.stack([np.interp(ss, d0, pts[:, 0]), np.interp(ss, d0, pts[:, 1])], 1)
    trace(q, 2 * hw + 1.2, 2)
    inside = np.hypot(q[:, 0] - CX, q[:, 1] - CZ) < R * 0.97
    for i in range(1, len(q)):
        if inside[i] != inside[i - 1]: ENTREES.append(q[i])
print("entrées de la ville :", len(ENTREES))

# ---------------------------------------------------------------- grands bâtiments et places (posés d'abord)
QUAI = None
if RIVF:
    RWc = RIVF["RW"]
    QUAI_MUR = RWc + 1.0; QUAI = QUAI_MUR + 5.0
CENTRE = np.array([CX, CZ])
if RIVF:
    cx, cz = monde(0.0, QUAI + 70.0); CENTRE = np.array([float(cx), float(cz)])
    t_loc, n_loc = repere(0.0)
else:
    t_loc, n_loc = np.array([1.0, 0.0]), np.array([0.0, 1.0])
# place du Marché : quadrilatère irrégulier
def poly_place(c, t, n, a, bb):
    j = lambda: rng.uniform(-0.12, 0.12)
    return [c + t * a * (-1 + j()) + n * bb * (-1 + j()), c + t * a * (1 + j()) + n * bb * (-1 + j()),
            c + t * a * (1 + j()) + n * bb * (1 + j()), c + t * a * (-1 + j()) + n * bb * (1 + j())]
place = poly_place(CENTRE, t_loc, n_loc, 30.0, 23.0)
remplit(place, 2); PLACES.append([[round(float(p[0]), 2), round(float(p[1]), 2)] for p in place]); paver(place)
ajoute_rue(place + [place[0]], 2.2, "rue")
BAT.append({"type": "fontaine", "c": [round(float(CENTRE[0]), 2), round(float(CENTRE[1]), 2)], "angle": round(float(math.atan2(t_loc[1], t_loc[0])), 4)})
for row in (-0.55, 0.55):
    for k in range(-2, 3):
        if k == 0: continue
        c = CENTRE + t_loc * (k * 10.0) + n_loc * (row * 23.0)
        BAT.append({"type": "etal", "c": [round(float(c[0]), 2), round(float(c[1]), 2)], "l": 3.2, "p": 2.6,
                    "angle": round(float(math.atan2(t_loc[1], t_loc[0])), 4), "toile": int(rng.integers(0, 4))})
RESERVES = []
def reserve(poly, val=3):
    remplit(poly, val); RESERVES.append(poly)
if cfg.get("hotel"):
    c = CENTRE + n_loc * (23.0 + 2.5 + 10.0)
    BAT.append({"type": "hotel_de_ville", "c": [round(float(c[0]), 2), round(float(c[1]), 2)], "l": 34.0, "p": 20.0,
                "angle": round(float(math.atan2(t_loc[1], t_loc[0])), 4), "face": 0})
    reserve(rect(c, t_loc, 36.0, 22.0))
if cfg.get("cathedrale"):
    if RIVF:
        tc, nc = repere(-160.0)
        cc = np.array(monde(-160.0, QUAI + 105.0), float)
    else:
        tc, nc = t_loc, n_loc; cc = CENTRE + t_loc * -120
    cpar = cc - nc * (37.0 + 11.0)
    par = rect(cpar, tc, 32.0, 22.0)
    remplit(par, 2); PLACES.append([[round(float(p[0]), 2), round(float(p[1]), 2)] for p in par]); paver(par)
    ajoute_rue(par + [par[0]], 2.2, "rue")
    BAT.append({"type": "cathedrale", "c": [round(float(cc[0]), 2), round(float(cc[1]), 2)], "l": 28.0, "p": 74.0,
                "angle": round(float(math.atan2(tc[1], tc[0])), 4)})
    reserve(rect(cc + nc * 3.0, tc, 30.0, 82.0))
if cfg.get("guilde") and RIVF:
    tg, ng = repere(330.0)
    gc = np.array(monde(330.0, QUAI + 3.0 + 18.0 + 14.0), float)
    pl = rect(np.array(monde(330.0, QUAI + 3.0 + 9.0), float), tg, 48.0, 18.0)
    remplit(pl, 2); PLACES.append([[round(float(p[0]), 2), round(float(p[1]), 2)] for p in pl]); paver(pl)
    BAT.append({"type": "guilde", "c": [round(float(gc[0]), 2), round(float(gc[1]), 2)], "l": 42.0, "p": 28.0,
                "angle": round(float(math.atan2(tg[1], tg[0])), 4)})
    reserve(rect(gc - ng * 1.5, tg, 46.0, 38.0))
PARC = None
if cfg.get("parc") and RIVF:
    ps, pd = -40.0, -(QUAI + 75.0)
    tp, npk = repere(ps)
    pc = np.array(monde(ps, pd), float)
    parc = poly_place(pc, tp, npk, 75.0, 52.0)
    reserve(parc, 2)
    PARC = dict(c=pc, t=tp, n=npk)
    ARBRES.append({"c": [round(float(pc[0]), 2), round(float(pc[1]), 2)], "v": 0, "echelle": 2.7, "geant": True})
    for k in range(12):
        for _ in range(20):
            off = np.array([rng.uniform(-68, 68), rng.uniform(-46, 46)])
            if math.hypot(off[0] / 1.0, off[1] / 1.0) < 34: continue
            if abs(off[0] - 6) < 14 and off[1] > 0: continue
            q = pc + tp * off[0] + npk * off[1]
            ARBRES.append({"c": [round(float(q[0]), 2), round(float(q[1]), 2)], "v": int(rng.choice([0, 1, 2, 3, 4, 5])),
                           "echelle": round(float(rng.uniform(0.8, 1.1)), 2)})
            break
    # allées du parc
    an = np.linspace(0, 2 * math.pi, 64)
    ajoute_rue([pc + tp * math.cos(a) * 32 + npk * math.sin(a) * 26 for a in an], 1.3, "allee")
    ajoute_rue([pc - tp * 74, pc + tp * 74], 1.4, "allee")
    ajoute_rue([pc - npk * 50, pc + npk * 50], 1.4, "allee")

# ---------------------------------------------------------------- quais et ponts
PONTS_S = []
if RIVF:
    LN = R
    for sg in (1, -1):
        ss = np.arange(-LN, LN + 0.1, 4.0)
        xq, zq = monde(ss, [sg * QUAI] * len(ss))
        ins = DEDANS[np.clip(g(xq, zq)[1].astype(int), 0, NG - 1), np.clip(g(xq, zq)[0].astype(int), 0, NG - 1)] | \
              (np.hypot(xq - CX, zq - CZ) < R * 0.95)
        ins &= np.hypot(xq - CX, zq - CZ) < R * (0.95 if sg > 0 else 0.62)
        cur = []
        for s, x, z, k in zip(ss, xq, zq, ins):
            if k: cur.append((s, x, z))
            elif cur:
                if len(cur) > 3: QUAIS.append(cur)
                cur = []
        if len(cur) > 3: QUAIS.append(cur)
    qu = []
    for qd in QUAIS:
        s = np.array([c[0] for c in qd]); sg = 1 if np.mean([monde(c[0], 0)[1] for c in qd]) is not None else 1
    # rue du quai (une par rive) et murs
    QUAIS_OUT = []
    for sg in (1, -1):
        ss = np.arange(-LN, LN + 0.1, 4.0)
        xq, zq = monde(ss, [sg * QUAI] * len(ss))
        ins = np.hypot(xq - CX, zq - CZ) < R * (0.93 if sg > 0 else 0.6)
        idx = np.nonzero(ins)[0]
        if len(idx) < 3: continue
        a, c = idx[0], idx[-1]
        sq = ss[a:c + 1]
        ajoute_rue(list(zip(xq[a:c + 1], zq[a:c + 1])), 2.8, "quai")
        trace(list(zip(xq[a:c + 1], zq[a:c + 1])), 2 * 2.8 + 1.2, 2)
        # murs du quai, coupés aux ponts
        if sg > 0: PONTS_S = [float(sq[len(sq) // 2 - 12]), float(sq[len(sq) // 2 + 30])] if len(sq) > 80 else [float(sq[len(sq) // 2])]
    for sg in (1, -1):
        ss = np.arange(-LN, LN + 0.1, 4.0)
        xm, zm = monde(ss, [sg * QUAI_MUR] * len(ss))
        ins = np.hypot(xm - CX, zm - CZ) < R * (0.93 if sg > 0 else 0.6)
        lv = np.interp(ss + RIVF["S0"], RIVF["S"], RIVF["LVL"])
        cur = []
        for s, x, z, l, k in zip(ss, xm, zm, lv, ins):
            coupe = (not k) or min([abs(s - p) for p in PONTS_S] + [99]) < 6.0
            if coupe:
                if len(cur) > 2: QUAIS_OUT.append({"pts": cur, "cote": sg})
                cur = []
            else: cur.append([round(float(x), 2), round(float(z), 2), round(float(l), 2)])
        if len(cur) > 2: QUAIS_OUT.append({"pts": cur, "cote": sg})
    QUAIS = QUAIS_OUT
    for s in PONTS_S:
        dd_ = np.arange(-QUAI, QUAI + 0.1, 3.0)
        xp, zp = monde([s] * len(dd_), dd_)
        ajoute_rue(list(zip(xp, zp)), 2.6, "pont")
        trace(list(zip(xp, zp)), 2 * 2.6 + 1.2, 2)

# ---------------------------------------------------------------- semis de points, cellules de Voronoï → rues
def espace(p):
    r = math.hypot(p[0] - CX, p[1] - CZ) / R
    return cfg["rho"][0] + (cfg["rho"][1] - cfg["rho"][0]) * min(r, 1.0) ** 1.4
seeds = [CENTRE.copy()]
tree_pts = [CENTRE.copy()]
for _ in range(9000):
    a = rng.uniform(0, 2 * math.pi); r = R * math.sqrt(rng.uniform(0, 1.0)) * 1.05
    p = np.array([CX + math.cos(a) * r, CZ + math.sin(a) * r])
    i, j = g(*p)
    if not (0 <= int(i) < NG and 0 <= int(j) < NG): continue
    if OCC[int(j), int(i)] == 1 and rng.random() < 0.85: continue
    e = espace(p)
    if min(np.hypot(*(np.array(seeds) - p).T)) < e: continue
    seeds.append(p)
seeds = np.array(seeds)
far = np.array([[CX + 5 * R * math.cos(a), CZ + 5 * R * math.sin(a)] for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)])
vor = Voronoi(np.vstack([seeds, far]))
print("points semés :", len(seeds))

def dans(p):
    i, j = g(*p)
    if not (0 <= int(i) < NG and 0 <= int(j) < NG): return False
    return OCC[int(j), int(i)] != 1
def coupe_poly(a, c, n=24):
    """garde la partie du segment dans la ville (sans eau ni grands bâtiments), en morceaux"""
    out, cur = [], []
    for t in np.linspace(0, 1, n):
        p = a + (c - a) * t
        i, j = g(*p)
        ok = 0 <= int(i) < NG and 0 <= int(j) < NG and OCC[int(j), int(i)] in (0, 2)
        ok = ok and not any(np.all(np.isfinite(p)) and False for _ in [0])
        if ok:
            # pas à travers les bâtiments réservés
            if OCC[int(j), int(i)] == 3: ok = False
        if ok: cur.append(p)
        elif cur:
            if len(cur) > 1: out.append(cur)
            cur = []
    if len(cur) > 1: out.append(cur)
    return out

# graphe des arêtes de Voronoï dans la ville
aretes = []
for (p1, p2), (v1, v2) in zip(vor.ridge_points, vor.ridge_vertices):
    if v1 < 0 or v2 < 0: continue
    a = vor.vertices[v1]; c = vor.vertices[v2]
    if np.hypot(*(a - c)) < 4.0: continue
    if np.hypot(*(a - CENTRE)) > R * 1.2 and np.hypot(*(c - CENTRE)) > R * 1.2: continue
    aretes.append((v1, v2))
# chemins les plus courts du centre vers les entrées : rues principales
import heapq
adj = {}
for v1, v2 in aretes:
    L = float(np.hypot(*(vor.vertices[v1] - vor.vertices[v2])))
    mid = (vor.vertices[v1] + vor.vertices[v2]) / 2
    if not dans(mid): L *= 50.0
    adj.setdefault(v1, []).append((v2, L)); adj.setdefault(v2, []).append((v1, L))
def plus_proche(p):
    return min(adj.keys(), key=lambda v: np.hypot(*(vor.vertices[v] - p)))
principales = set()
if adj:
    src = plus_proche(CENTRE)
    dist = {src: 0.0}; prev = {}; hq = [(0.0, src)]
    while hq:
        du, u = heapq.heappop(hq)
        if du > dist.get(u, 1e18): continue
        for v, L in adj[u]:
            if du + L < dist.get(v, 1e18): dist[v] = du + L; prev[v] = u; heapq.heappush(hq, (du + L, v))
    for e in ENTREES + [np.array([CX, CZ])]:
        v = plus_proche(e)
        while v in prev:
            principales.add((min(v, prev[v]), max(v, prev[v]))); v = prev[v]

def courbe(a, c, amp):
    """segment → polyligne légèrement courbée (rues qui serpentent)"""
    L = float(np.hypot(*(c - a))); n = max(2, int(L / 6.0) + 1)
    t = np.linspace(0, 1, n)
    nn = np.array([-(c - a)[1], (c - a)[0]]) / max(L, 1e-6)
    ph = rng.uniform(0, math.pi)
    off = amp * L * np.sin(math.pi * t) * (0.7 + 0.3 * np.sin(2 * math.pi * t + ph))
    return [a + (c - a) * tt + nn * o for tt, o in zip(t, off)]

nb = {"principale": 0, "rue": 0, "ruelle": 0, "impasse": 0, "aucune": 0}
for v1, v2 in aretes:
    a = vor.vertices[v1]; c = vor.vertices[v2]
    key = (min(v1, v2), max(v1, v2))
    rc = np.hypot(*(((a + c) / 2) - CENTRE)) / R
    if key in principales: cl, hw = "principale", 2.6
    else:
        u = rng.random()
        if u < 0.10 + 0.12 * rc: cl = "aucune"
        elif u < 0.45 - 0.1 * rc: cl, hw = "ruelle", float(rng.uniform(1.0, 1.3))
        else: cl, hw = "rue", float(rng.uniform(1.8, 2.2))
    if cl == "aucune": nb[cl] += 1; continue
    pts = courbe(a, c, 0.05 if cl == "principale" else 0.09)
    if cl == "ruelle" and rng.random() < 0.22:
        # impasse : la ruelle s'arrête à mi-chemin
        k = int(len(pts) * rng.uniform(0.45, 0.7)); pts = pts[:max(k, 2)]; cl = "impasse"
    for part in coupe_poly(np.array(pts[0]), np.array(pts[-1]), n=2):
        pass
    # découpe le long de la polyligne (eau, hors ville, bâtiments réservés)
    cur, parts = [], []
    for p in pts:
        i, j = g(*p)
        ok = 0 <= int(i) < NG and 0 <= int(j) < NG and OCC[int(j), int(i)] in (0, 2)
        if ok: cur.append(p)
        elif cur:
            if len(cur) > 1: parts.append(cur)
            cur = []
    if len(cur) > 1: parts.append(cur)
    for prt in parts:
        L = sum(np.hypot(*(np.array(prt[k + 1]) - np.array(prt[k]))) for k in range(len(prt) - 1))
        if L < 8.0: continue
        ajoute_rue(prt, hw, cl)
        nb[cl] += 1
print("rues :", nb)
for r in RUES:
    trace(r["pts"], 2 * r["hw"] + (1.2 if r["classe"] in ("principale", "rue", "quai", "pont") else 0.6), 2)
# petites places à quelques carrefours
deg = {}
for v1, v2 in aretes:
    deg[v1] = deg.get(v1, 0) + 1; deg[v2] = deg.get(v2, 0) + 1
for v, dg in deg.items():
    p = vor.vertices[v]
    if dg >= 3 and dans(p) and np.hypot(*(p - CENTRE)) > 70 and np.hypot(*(p - CENTRE)) < R * 0.8 and rng.random() < 0.12:
        rad = float(rng.uniform(6.0, 9.5))
        poly = [p + rad * np.array([math.cos(a), math.sin(a)]) * (1 + rng.uniform(-0.15, 0.15)) for a in np.linspace(0, 2 * math.pi, 10, endpoint=False)]
        if libre_poly(poly) or True:
            remplit(poly, 2)
            ajoute_rue(poly + [poly[0]], 1.5, "place")
            paver(poly)
            PLACES.append([[round(float(q[0]), 2), round(float(q[1]), 2)] for q in poly])

# ---------------------------------------------------------------- maisons le long des rues
def maison_ok(poly):
    im = Image.fromarray(np.zeros((1, 1), np.uint8))
    pg = [np.array(g(q[0], q[1])) for q in poly]
    mn = np.floor(np.min(pg, 0)).astype(int); mx = np.ceil(np.max(pg, 0)).astype(int)
    if mn[0] < 0 or mn[1] < 0 or mx[0] >= NG or mx[1] >= NG: return None
    w, h = mx - mn + 1
    im = Image.new("L", (int(w), int(h)), 0)
    ImageDraw.Draw(im).polygon([tuple(q - mn) for q in pg], fill=1)
    m = np.asarray(im) > 0
    sub = OCC[mn[1]:mn[1] + h, mn[0]:mn[0] + w]
    if (sub[m] != 0).any(): return None
    return (mn, m)
def marque(res):
    mn, m = res
    h, w = m.shape
    sub = OCC[mn[1]:mn[1] + h, mn[0]:mn[0] + w]
    sub[m & (sub == 0)] = 3
def maison_ok_marque(poly):
    """masque du rectangle entier (sans test : le test se fait en retrait)"""
    pg = [np.array(g(q[0], q[1])) for q in poly]
    mn = np.floor(np.min(pg, 0)).astype(int); mx = np.ceil(np.max(pg, 0)).astype(int)
    mn = np.maximum(mn, 0); mx = np.minimum(mx, NG - 1)
    w, h = mx - mn + 1
    im = Image.new("L", (int(w), int(h)), 0)
    ImageDraw.Draw(im).polygon([tuple(q - mn) for q in pg], fill=1)
    return (mn, np.asarray(im) > 0)

ordre = {"principale": 0, "quai": 1, "place": 2, "rue": 3, "pont": 9, "ruelle": 4, "impasse": 5, "allee": 9, "pave": 9}
nmaisons = 0
for r in sorted(RUES, key=lambda r: ordre.get(r["classe"], 9)):
    if ordre.get(r["classe"], 9) >= 9: continue
    P = np.array(r["pts"], float)
    seg = np.hypot(*np.diff(P, axis=0).T)
    cum = np.r_[0, np.cumsum(seg)]
    Ltot = cum[-1]
    if Ltot < 6: continue
    hw = r["hw"]
    def pos(s):
        s = min(max(s, 0.0), Ltot - 1e-6)
        k = int(np.searchsorted(cum, s, side="right") - 1); k = min(max(k, 0), len(seg) - 1)
        t = (s - cum[k]) / max(seg[k], 1e-6)
        p = P[k] + (P[k + 1] - P[k]) * t
        tg = (P[k + 1] - P[k]) / max(seg[k], 1e-6)
        return p, tg
    for side in ([1] if r["classe"] == "quai" else [1, -1]):
        s = 0.5
        while s < Ltot - 4.0:
            p, tg = pos(s)
            rc = np.hypot(*(p - CENTRE)) / R
            w = float(rng.uniform(*cfg["larg"])) * (1.0 + 0.35 * rc)
            dpt = float(rng.uniform(*cfg["prof"]))
            if s + w > Ltot: break
            pm, tm = pos(s + w / 2)
            nside = np.array([-tm[1], tm[0]]) * side
            if r["classe"] == "quai" and RIVF:
                # côté ville du quai (loin de l'eau)
                kq = int(np.argmin(np.hypot(RIVF["AX"][:, 0] - pm[0], RIVF["AX"][:, 1] - pm[1])))
                nr_ = RIVF["NRM"][kq]
                dv_ = float(np.dot(pm - RIVF["AX"][kq], nr_))
                if np.dot(nside, nr_) * dv_ < 0: nside = -nside
            placed = False
            essais = [(w, dpt), (w, dpt - 2.0), (w * 0.75, dpt), (w * 0.75, dpt - 3.0), (w, dpt - 3.5)]
            for (ww_, dp) in essais:
                if dp < 6.0 or ww_ < 4.5: continue
                w = ww_
                recul = hw + 0.95 + float(rng.uniform(0.0, 0.3))
                c = pm + nside * (recul + dp / 2)
                tt = np.array([nside[1], -nside[0]])     # axe de façade : sa normale (n) pointe vers l'intérieur de l'îlot
                poly = rect(c, tt, w, dp)
                # test un peu en retrait : deux maisons voisines peuvent se toucher
                res = maison_ok(rect(c, tt, w - 0.5, dp - 0.5))
                if res is None: continue
                res = maison_ok_marque(poly)
                xs_ = np.array([q[0] for q in poly]); zs_ = np.array([q[1] for q in poly])
                hgs = sol(xs_, zs_)
                if hgs.max() - hgs.min() > 0.34 * max(w, dp): continue
                marque(res)
                f = 1.0 - min(rc, 1.0)
                et = int(np.clip(round(cfg["etages"][0] + cfg["etages"][1] * f + rng.normal(0, 0.55)), 1, 4))
                if r["classe"] in ("ruelle", "impasse"): et = max(1, et - 1) if rng.random() < 0.5 else et
                BAT.append({"type": "maison", "c": [round(float(c[0]), 2), round(float(c[1]), 2)], "l": round(w, 2), "p": round(dp, 2),
                            "angle": round(float(math.atan2(tt[1], tt[0])), 4), "face": 0,
                            "etages": et, "rdc": int(rng.random() < 0.5 + 0.3 * f), "colombage": int(rng.random() < 0.45),
                            "crepi": int(rng.integers(0, 6)), "toit": int(rng.integers(0, 4)) if rng.random() < 0.85 else 0,
                            "pignon": int(rng.random() < 0.3), "pente": round(float(rng.uniform(0.75, 1.15)), 2),
                            "volets": int(rng.integers(0, 5)), "cheminee": int(rng.random() < 0.8),
                            "porte": round(float(rng.random()), 3), "graine": int(rng.integers(0, 1 << 20))})
                nmaisons += 1
                placed = True
                break
            s += w if placed else 1.5
print("maisons :", nmaisons)

# ---------------------------------------------------------------- relief de la ville adouci, rochers effacés, arbres retirés
c8 = np.arange(N) * 8.0 - HALF
I0 = int((CX - W0 - 100 + HALF) / 8); I1 = int((CX + W0 + 100 + HALF) / 8)
J0 = int((CZ - W0 - 100 + HALF) / 8); J1 = int((CZ + W0 + 100 + HALF) / 8)
sx, sz = np.meshgrid(c8[I0:I1], c8[J0:J1])
# masque : dans la ville (grille fine ramenée à 8 m), adouci sur les bords
fin = (OCC != 1).astype(np.float32)
mk = ndimage.map_coordinates(fin, [(sz - Z0) / PX, (sx - X0) / PX], order=1, mode="constant", cval=0.0)
mk = ndimage.gaussian_filter(mk, 2.0)
mask = np.zeros(H.shape); mask[J0:J1, I0:I1] = np.clip(mk * 1.3, 0, 1)
lisse = ndimage.gaussian_filter(H, 2.5)
Hn = H + (lisse - H) * mask
np.clip(np.round((Hn - rj["hmin"]) / HS), 0, 65535).astype("<u2").tofile(os.path.join(A.sortie, "relief.r16"))
rug = np.fromfile(os.path.join(A.entree, "rugosite.u8"), np.uint8).reshape(2049, 2049).astype(np.float32)
m16 = np.clip(ndimage.maximum_filter(mask[::2, ::2], size=3) * 1.4, 0, 1)
np.round(rug * (1.0 - m16)).astype(np.uint8).tofile(os.path.join(A.sortie, "rugosite.u8"))
NC, CASE = 5462, 6.0
arb = np.fromfile(os.path.join(A.entree, "arbres.u8"), np.uint8).reshape(NC, NC)
ci = np.arange(NC); cxs = -HALF + (ci + 0.5) * CASE
a0 = int((CX - W0 - 50 + HALF) / CASE); a1 = int((CX + W0 + 50 + HALF) / CASE)
b0 = int((CZ - W0 - 50 + HALF) / CASE); b1 = int((CZ + W0 + 50 + HALF) / CASE)
tx, tz = np.meshgrid(cxs[a0:a1], cxs[b0:b1])
mt = ndimage.map_coordinates(mask, [(tz + HALF) / 8.0, (tx + HALF) / 8.0], order=1)
sub = arb[b0:b1, a0:a1]; sub[mt > 0.05] = 0; arb[b0:b1, a0:a1] = sub
arb.tofile(os.path.join(A.sortie, "arbres.u8"))
for f in ("macro.png", "carte.jpg"):
    shutil.copyfile(os.path.join(A.entree, f), os.path.join(A.sortie, f))
for f in ("ctl1.png", "ctl2.png"):
    src = os.path.join(A.entree, f)
    im = np.asarray(Image.open(src).convert("RGBA")).astype(np.float32)
    im[..., 0] *= 1.0 - m16[:im.shape[0], :im.shape[1]]
    Image.fromarray(np.clip(np.round(im), 0, 255).astype(np.uint8), "RGBA").save(os.path.join(MONDE, f), optimize=True)

# ---------------------------------------------------------------- points de vue (captures)
def pt(p): return [round(float(p[0]), 2), round(float(p[1]), 2)]
VUES = {}
fo = CENTRE
hv = [b for b in BAT if b["type"] == "hotel_de_ville"]
if hv:
    TH = np.array(hv[0]["c"]); cam = fo + (fo - TH) / np.linalg.norm(fo - TH) * 22.0
    VUES["ville_place"] = pt(cam) + [1.8] + pt(TH) + [7.0]
ca = [b for b in BAT if b["type"] == "cathedrale"]
if ca:
    a = ca[0]["angle"]; tcv = np.array([math.cos(a), math.sin(a)]); ncv = np.array([-math.sin(a), math.cos(a)])
    cc = np.array(ca[0]["c"]); fac = cc - ncv * 37.0
    VUES["ville_cathedrale"] = pt(fac - ncv * 20.0 - tcv * 14.0) + [1.7] + pt(fac) + [17.0]
gu = [b for b in BAT if b["type"] == "guilde"]
if gu and RIVF:
    VUES["ville_guilde"] = pt(monde(270.0, -(QUAI + 0.5))) + [2.0] + gu[0]["c"] + [9.0]
if RIVF:
    VUES["ville_vue"] = pt(monde(160, -260)) + [70.0] + pt(monde(-20, 120)) + [0.0]
    VUES["ville_quais"] = pt(monde(140, QUAI - 1.5)) + [1.8] + pt(monde(-30, 8.0)) + [3.0]
if PARC:
    VUES["ville_parc"] = pt(PARC["c"] - PARC["n"] * 44.0 + PARC["t"] * 6.0) + [1.8] + pt(PARC["c"]) + [14.0]
# une ruelle : la plus longue ruelle près du centre
rl = [r for r in RUES if r["classe"] in ("ruelle", "impasse")]
if rl:
    def lg(r): P = np.array(r["pts"]); return np.sum(np.hypot(*np.diff(P, axis=0).T))
    rl = sorted([r for r in rl if np.hypot(*(np.array(r["pts"][0]) - CENTRE)) < R * 0.5], key=lambda r: -lg(r))
    if rl:
        P = np.array(rl[0]["pts"]); VUES["ville_ruelle"] = pt(P[0]) + [1.7] + pt(P[min(len(P) - 1, 4)]) + [2.2]
ru = [r for r in RUES if r["classe"] == "principale"]
if ru:
    P = np.array(max(ru, key=lambda r: len(r["pts"]))["pts"]); k = len(P) // 2
    VUES["ville_rue"] = pt(P[k]) + [1.7] + pt(P[min(len(P) - 1, k + 4)]) + [3.0]

vj = {"nom": lieu["n"], "id": A.ville, "centre": [CX, CZ], "rues": RUES, "batiments": BAT, "quais": QUAIS,
      "arbres": ARBRES, "places": PLACES, "vues": VUES}
os.makedirs(os.path.join(PROJ, "assets", "villes"), exist_ok=True)
json.dump(vj, open(os.path.join(PROJ, "assets", "villes", A.ville + ".json"), "w"), ensure_ascii=False, separators=(",", ":"))
print("%s : %d rues, %d bâtiments, %d places, vues %s" % (lieu["n"], len(RUES), len(BAT), len(PLACES), list(VUES)))
# aperçu du plan
im = np.zeros(OCC.shape + (3,), np.uint8)
im[OCC == 0] = (90, 140, 70); im[OCC == 1] = (40, 60, 120); im[OCC == 2] = (150, 150, 150); im[OCC == 3] = (180, 70, 50)
Image.fromarray(im).resize((NG // 2, NG // 2)).save("/tmp/plan_%s.png" % A.ville)
