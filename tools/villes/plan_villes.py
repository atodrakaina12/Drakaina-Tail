#!/usr/bin/env python3
"""Plans de toutes les villes et villages de Fiora (un seul générateur pour tous).

Une ville n'est pas un quadrillage : on sème des points plus serrés au centre qu'aux abords et on
trace les frontières entre eux (cellules de Voronoï) ; ces frontières, courbées et de largeurs
différentes, deviennent les rues : rues principales du centre vers les entrées, rues de travers,
ruelles étroites, impasses ; quelques petites places aux carrefours. Les grands bâtiments (place,
hôtel de ville, cathédrale, église ou chapelle, palais, maison de guilde, parc) sont posés d'abord ;
les maisons s'alignent ensuite le long des rues, des deux côtés, en suivant leurs courbes, là où il
reste de la place (grille d'occupation au demi-mètre). Chaque région a son style : centre (crépis et
colombages), nord (pierre et ardoise), montagne (chalets), sud (chaux et tuiles basses), désert
(toits plats), jungle (bois et chaume), Edoria (pierre blanche et ardoise bleue).

Écrit assets/villes/<id>.json pour chaque lieu habité, adoucit le relief des villes
(relief.r16, rugosite.u8, arbres.u8 du dossier --sortie, à donner ensuite à routes.py comme --origine),
et retire forêts et champs des villes (ctl1.png, ctl2.png).
usage : plan_villes.py --entree /tmp/orig2 --sortie /tmp/orig3 [--seulement magnolia,crocus]
"""
import argparse, json, math, os, shutil, struct, heapq, zlib
import numpy as np
from scipy import ndimage
from scipy.spatial import Voronoi, cKDTree
from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("--projet", default=os.path.join(os.path.dirname(__file__), "..", ".."))
ap.add_argument("--entree", default="/tmp/orig2")
ap.add_argument("--sortie", default="/tmp/orig3")
ap.add_argument("--seulement", default="")
ap.add_argument("--sauf", default="", help="lieux déjà planifiés à garder tels quels (ex. magnolia)")
ap.add_argument("--villes_dir", default="", help="dossier des plans (par défaut assets/villes)")
ap.add_argument("--ctl_dir", default="", help="où écrire ctl1.png et ctl2.png (par défaut assets/monde)")
A = ap.parse_args()
PROJ = os.path.abspath(A.projet)
MONDE = os.path.join(PROJ, "assets", "monde")
VILLES = A.villes_dir or os.path.join(PROJ, "assets", "villes")
CTL_DIR = A.ctl_dir or MONDE
os.makedirs(A.sortie, exist_ok=True); os.makedirs(VILLES, exist_ok=True)

N, HALF = 4097, 16384.0
rj = json.load(open(os.path.join(MONDE, "relief.json")))
HS = (rj["hmax"] - rj["hmin"]) / 65535.0
H = rj["hmin"] + np.fromfile(os.path.join(A.entree, "relief.r16"), "<u2").reshape(N, N).astype(np.float64) * HS
# relief adouci des villes : 20 m en plaine, 32 m en montagne (terrasses plus larges)
H_L1 = ndimage.gaussian_filter(H, 2.5)
H_L2 = ndimage.gaussian_filter(H, 4.0)
HSRC = H_L1
def sol(x, z):
    return ndimage.map_coordinates(HSRC, [(np.asarray(z) + HALF) / 8.0, (np.asarray(x) + HALF) / 8.0], order=1, mode="nearest")

C1 = np.asarray(Image.open(os.path.join(A.entree, "ctl1.png")).convert("RGBA"), np.float32) / 255.0
C2 = np.asarray(Image.open(os.path.join(A.entree, "ctl2.png")).convert("RGBA"), np.float32) / 255.0
C3 = np.asarray(Image.open(os.path.join(MONDE, "ctl3.png")).convert("RGBA"), np.float32) / 255.0
def climat(x, z):
    i = int(np.clip((x + HALF) / 16.0, 0, 2048)); j = int(np.clip((z + HALF) / 16.0, 0, 2048))
    return dict(foret=C1[j, i, 0], neige=C1[j, i, 1], desert=C1[j, i, 2], canyon=C1[j, i, 3], jungle=C3[j, i, 1], temp=C3[j, i, 3])

# ---------------------------------------------------------------- eau : rivières, lacs, mer
b = open(os.path.join(MONDE, "eaux.bin"), "rb").read()
nl, nr = struct.unpack("<II", b[4:12]); o = 12
LACS = []
for k in range(nl):
    lvl, cnt = struct.unpack("<fI", b[o:o + 8]); o += 8
    xs = np.frombuffer(b, "<u2", cnt, o); o += cnt * 2
    ys = np.frombuffer(b, "<u2", cnt, o); o += cnt * 2
    LACS.append((xs.astype(float) * 16.0 - HALF, ys.astype(float) * 16.0 - HALF))
RIV = []
for k in range(nr):
    n, = struct.unpack("<I", b[o:o + 4]); o += 4
    RIV.append(np.frombuffer(b, "<f4", n * 6, o).reshape(n, 6).astype(np.float64)); o += n * 24
rp, rw = [], []
for r in RIV:
    for i in range(len(r) - 1):
        a, c = r[i], r[i + 1]
        L = math.hypot(c[0] - a[0], c[1] - a[1]); m = max(1, int(L / 2.0)); t = (np.arange(m) + 0.5) / m
        rp.append(np.stack([a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t], 1))
        rw.append(np.maximum(a[4] + (c[4] - a[4]) * t, a[5] + (c[5] - a[5]) * t))
RPTS = np.concatenate(rp); RWID = np.concatenate(rw); RTREE = cKDTree(RPTS)
ROUTES = [rt for rt in json.load(open(os.path.join(MONDE, "routes.json")))["routes"] if not rt.get("ville")]
LIEUX = json.load(open(os.path.join(MONDE, "lieux.json")))["lieux"]

# ---------------------------------------------------------------- styles des régions
STYLES = {
    "centre":   dict(crepi=[0, 1, 2, 3, 4, 5], colombage=0.45, rdc=0.55, toits=[(0, .4), (1, .3), (2, .18), (3, .12)], pente=(0.75, 1.15), debord=0.35, volets=0.8, plat=0.0),
    "nord":     dict(crepi=[3, 8, 8, 0, 5], colombage=0.12, rdc=0.85, toits=[(3, .75), (2, .25)], pente=(1.05, 1.4), debord=0.3, volets=0.5, plat=0.0),
    "montagne": dict(crepi=[9, 9, 9, 3, 8], colombage=0.15, rdc=0.9, toits=[(3, .5), (2, .5)], pente=(0.5, 0.68), debord=0.85, volets=0.9, plat=0.0),
    "sud":      dict(crepi=[7, 7, 0, 4, 10, 3], colombage=0.04, rdc=0.2, toits=[(1, .7), (0, .3)], pente=(0.42, 0.6), debord=0.3, volets=0.95, plat=0.0),
    "desert":   dict(crepi=[6, 6, 10, 7, 6], colombage=0.0, rdc=0.0, toits=[(1, 1.0)], pente=(0.4, 0.5), debord=0.0, volets=0.15, plat=1.0),
    "jungle":   dict(crepi=[9, 9, 6, 7], colombage=0.0, rdc=0.15, toits=[(4, 1.0)], pente=(1.05, 1.35), debord=0.6, volets=0.3, plat=0.0),
    "edoria":   dict(crepi=[7, 7, 3, 8], colombage=0.08, rdc=0.7, toits=[(5, .8), (3, .2)], pente=(0.9, 1.2), debord=0.35, volets=0.7, plat=0.0),
}
def style_de(l):
    c = climat(l["x"], l["z"])
    if l["id"] in ("edocite", "edovillage"): return "edoria"
    if c["desert"] > 0.5: return "desert"
    if c["jungle"] > 0.4: return "jungle"
    if c["neige"] > 0.5 or c["temp"] < 0.22: return "nord"
    if l["y"] > 260 or (c["foret"] > 0.6 and c["temp"] < 0.46): return "montagne"
    if c["temp"] > 0.69: return "sud"
    return "centre"

def alea(id_, k):
    return (zlib.crc32((id_ + str(k)).encode()) % 10000) / 10000.0

def config(l):
    t = l["t"]; u = alea(l["id"], 1)
    st = style_de(l)
    if l["id"] == "magnolia":
        return dict(R=440.0, rho=(30.0, 62.0), riviere=True, cathedrale=True, hotel=True, guilde_dt=True, parc=True,
                    larg=(5.5, 9.5), prof=(8.5, 12.5), etages=(1.6, 2.4), place=(30.0, 23.0), style="centre", trou=0.0)
    if t == "capitale":
        return dict(R=520.0, rho=(28.0, 58.0), cathedrale=True, hotel=True, palais=True, larg=(5.5, 9.5), prof=(9.0, 13.0),
                    etages=(1.8, 2.4), place=(36.0, 26.0), style=st, trou=0.0)
    if t == "ville":
        return dict(R=220.0 + 120.0 * u, rho=(28.0, 54.0), eglise=True, hotel=True, larg=(5.5, 10.0), prof=(8.5, 12.5),
                    etages=(1.5, 2.0), place=(26.0, 19.0), style=st, trou=0.03)
    if t == "port":
        return dict(R=210.0 + 70.0 * u, rho=(28.0, 50.0), eglise=True, hotel=True, larg=(5.5, 10.0), prof=(8.5, 12.0),
                    etages=(1.5, 1.8), place=(24.0, 18.0), style=st, trou=0.04)
    if t == "village":
        return dict(R=80.0 + 45.0 * u, rho=(25.0, 36.0), chapelle=True, puits=True, larg=(7.0, 11.0), prof=(7.5, 10.5),
                    etages=(1.2, 0.8), place=(13.0, 10.0), style=st, trou=0.2)
    if t == "guilde":
        return dict(R=70.0, rho=(24.0, 34.0), guilde=True, larg=(7.0, 11.0), prof=(7.5, 10.0), etages=(1.2, 0.9),
                    place=(0.0, 0.0), style=st, trou=0.25)
    return None

GUILDES = {"pegase": 1, "lamya": 2, "sabre": 3, "cerbere": 4, "sirene": 5, "kait": 6, "fees": 7, "ogre": 8, "boisfer": 9}

# accumulateurs (relief adouci, arbres, champs)
MASK = np.zeros(H.shape, np.float32)       # villes de plaine
MASK2 = np.zeros(H.shape, np.float32)      # villes de montagne

def planifier(lieu, cfg, rng):
    global HSRC
    montagne = cfg["style"] in ("montagne", "nord")
    HSRC = H_L2 if montagne else H_L1
    CX, CZ = float(lieu["x"]), float(lieu["z"])
    R = cfg["R"]
    sty = STYLES[cfg["style"]]
    # ------------------------------------------------ grille locale
    PX = 0.5
    W0 = R + 80.0
    X0, Z0 = CX - W0, CZ - W0
    NG = int(2 * W0 / PX)
    def g(x, z): return ((np.asarray(x) - X0) / PX, (np.asarray(z) - Z0) / PX)
    gx = X0 + (np.arange(NG) + 0.5) * PX; gz = Z0 + (np.arange(NG) + 0.5) * PX
    GX, GZ = np.meshgrid(gx, gz)
    dd, kk = RTREE.query(np.stack([GX.ravel(), GZ.ravel()], 1), distance_upper_bound=80.0, workers=-1)
    ok = np.isfinite(dd)
    eau = np.zeros(GX.size, bool); eau[ok] = dd[ok] < RWID[kk[ok]] + 1.0
    eau = eau.reshape(GX.shape)
    hg = ndimage.map_coordinates(HSRC, [(GZ + HALF) / 8.0, (GX + HALF) / 8.0], order=1)
    eau |= hg < 0.4
    for lx, lz in LACS:
        sel = (np.abs(lx - CX) < W0 + 16) & (np.abs(lz - CZ) < W0 + 16)
        for x, z in zip(lx[sel], lz[sel]):
            i0, j0 = g(x - 8, z - 8); i1, j1 = g(x + 8, z + 8)
            eau[max(int(j0), 0):max(int(j1), 0), max(int(i0), 0):max(int(i1), 0)] = True
    gy_, gx_ = np.gradient(ndimage.gaussian_filter(hg, 6.0), PX)
    pente = np.hypot(gx_, gy_)
    ang = np.arctan2(GZ - CZ, GX - CX); rr = np.hypot(GX - CX, GZ - CZ)
    ph = alea(lieu["id"], 7) * 6.28
    bord = R * (1.0 + 0.08 * np.sin(3 * ang + 1.3 + ph) + 0.06 * np.sin(5 * ang + 0.4 + ph) + 0.04 * np.sin(8 * ang + 2.2))
    DEDANS = (rr < bord) & ~eau & (pente < (0.55 if cfg["style"] in ("montagne", "nord") else 0.42))
    RIVF = None
    if cfg.get("riviere"):
        best = min(((np.min(np.hypot(r[:, 0] - CX, r[:, 1] - CZ)), k) for k, r in enumerate(RIV)))
        riv = RIV[best[1]]; P = riv[:, :2]
        d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
        S = np.arange(0, d[-1], 2.0)
        AX = ndimage.gaussian_filter1d(np.stack([np.interp(S, d, P[:, 0]), np.interp(S, d, P[:, 1])], 1), 30.0, axis=0, mode="nearest")
        LVL = ndimage.gaussian_filter1d(np.interp(S, d, riv[:, 2]), 10.0, mode="nearest")
        HWR = ndimage.gaussian_filter1d(np.interp(S, d, np.maximum(riv[:, 4], riv[:, 5])), 10.0, mode="nearest")
        T = np.gradient(AX, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
        NRM = np.stack([-T[:, 1], T[:, 0]], 1)
        i0 = int(np.argmin(np.hypot(AX[:, 0] - CX, AX[:, 1] - CZ)))
        if NRM[i0, 1] > 0: NRM = -NRM
        RIVF = dict(S=S, AX=AX, LVL=LVL, T=T, NRM=NRM, S0=S[i0], RW=float(HWR[i0]))
        q = np.stack([GX.ravel(), GZ.ravel()], 1)
        _, k2 = cKDTree(AX).query(q)
        dv = np.einsum("ij,ij->i", q - AX[k2], NRM[k2]).reshape(GX.shape)
        DEDANS &= np.abs(dv) > RIVF["RW"] + 1.0
    def monde(s, dd):
        F = RIVF; s = np.asarray(s, float) + F["S0"]; dd = np.asarray(dd, float)
        return (np.interp(s, F["S"], F["AX"][:, 0]) + np.interp(s, F["S"], F["NRM"][:, 0]) * dd,
                np.interp(s, F["S"], F["AX"][:, 1]) + np.interp(s, F["S"], F["NRM"][:, 1]) * dd)
    def repere(s):
        F = RIVF; s = s + F["S0"]
        t = np.array([np.interp(s, F["S"], F["T"][:, 0]), np.interp(s, F["S"], F["T"][:, 1])])
        n = np.array([np.interp(s, F["S"], F["NRM"][:, 0]), np.interp(s, F["S"], F["NRM"][:, 1])])
        return t / np.linalg.norm(t), n / np.linalg.norm(n)
    OCC = np.zeros(GX.shape, np.uint8)        # 0 libre, 1 hors ville, 2 rue/place, 3 bâtiment
    OCC[~DEDANS] = 1
    if DEDANS.mean() < 0.02:
        # lieu très pentu (hameau de montagne, port sur la falaise) : on bâtit quand même, en terrasses
        DEDANS = (rr < bord) & ~eau
        OCC[:] = 0; OCC[~DEDANS] = 1
        cfg = dict(cfg); cfg["raide"] = True
    if DEDANS.mean() < 0.005: return None

    def trace(poly, larg, val):
        im = Image.new("L", (NG, NG), 0); dr = ImageDraw.Draw(im)
        pts = [tuple(np.array(g(p[0], p[1]))) for p in poly]
        w = max(1, int(round(larg / PX)))
        dr.line(pts, fill=1, width=w, joint="curve")
        for p in pts: dr.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=1)
        m = np.asarray(im) > 0
        OCC[m & (OCC != 1)] = val
    def remplit(poly, val):
        im = Image.new("L", (NG, NG), 0)
        ImageDraw.Draw(im).polygon([tuple(np.array(g(p[0], p[1]))) for p in poly], fill=1)
        m = np.asarray(im) > 0
        OCC[m & (OCC != 1)] = val
    def masque_local(poly):
        pg = [np.array(g(q[0], q[1])) for q in poly]
        mn = np.floor(np.min(pg, 0)).astype(int); mx = np.ceil(np.max(pg, 0)).astype(int)
        if mn[0] < 0 or mn[1] < 0 or mx[0] >= NG or mx[1] >= NG: return None
        w, h = mx - mn + 1
        im = Image.new("L", (int(w), int(h)), 0)
        ImageDraw.Draw(im).polygon([tuple(q - mn) for q in pg], fill=1)
        return (mn, np.asarray(im) > 0)
    def libre(poly):
        res = masque_local(poly)
        if res is None: return False
        mn, m = res; h, w = m.shape
        return not (OCC[mn[1]:mn[1] + h, mn[0]:mn[0] + w][m] != 0).any()
    def marque(poly, val=3):
        res = masque_local(poly)
        if res is None: return
        mn, m = res; h, w = m.shape
        sub = OCC[mn[1]:mn[1] + h, mn[0]:mn[0] + w]
        sub[m & (sub == 0)] = val
    def rect(c, t, l, p):
        n = np.array([-t[1], t[0]]); c = np.asarray(c, float)
        return [c - t * l / 2 - n * p / 2, c + t * l / 2 - n * p / 2, c + t * l / 2 + n * p / 2, c - t * l / 2 + n * p / 2]
    def P2(p): return [round(float(p[0]), 2), round(float(p[1]), 2)]

    RUES, BAT, ARBRES, QUAIS, PLACES = [], [], [], [], []
    def ajoute_rue(pts, hw, classe):
        pts = [P2(p) for p in pts]
        if len(pts) >= 2: RUES.append({"hw": round(float(hw), 2), "pts": pts, "classe": classe})
    def dans_poly(pt, poly):
        x, z = pt; ins = False; n = len(poly)
        for i in range(n):
            x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % n]
            if (z1 > z) != (z2 > z) and x < (x2 - x1) * (z - z1) / (z2 - z1 + 1e-12) + x1: ins = not ins
        return ins
    def paver(poly):
        Pp = np.array(poly, float); mn = Pp.min(0) - 2; mx = Pp.max(0) + 2
        for z in np.arange(mn[1] + 2.0, mx[1], 4.0):
            run = []
            for x in np.arange(mn[0], mx[0] + 0.1, 2.0):
                if dans_poly((x, z), poly): run.append((x, z))
                elif run:
                    if len(run) > 1: RUES.append({"hw": 2.6, "pts": [P2(q) for q in run], "classe": "pave"})
                    run = []
            if len(run) > 1: RUES.append({"hw": 2.6, "pts": [P2(q) for q in run], "classe": "pave"})
    def poly_place(c, t, n, a, bb):
        j = lambda: rng.uniform(-0.12, 0.12)
        return [c + t * a * (-1 + j()) + n * bb * (-1 + j()), c + t * a * (1 + j()) + n * bb * (-1 + j()),
                c + t * a * (1 + j()) + n * bb * (1 + j()), c + t * a * (-1 + j()) + n * bb * (1 + j())]
    def ang_of(t): return round(float(math.atan2(t[1], t[0])), 4)

    # ------------------------------------------------ routes du royaume dans la ville
    ENTREES = []
    tdir = None
    for rt in ROUTES:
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
        k = int(np.argmin(np.hypot(q[:, 0] - CX, q[:, 1] - CZ)))
        if tdir is None and len(q) > 3:
            a_, c_ = q[max(k - 3, 0)], q[min(k + 3, len(q) - 1)]
            if np.hypot(*(c_ - a_)) > 1: tdir = (c_ - a_) / np.hypot(*(c_ - a_))
    # ------------------------------------------------ centre, place, grands bâtiments
    CENTRE = np.array([CX, CZ])
    if RIVF:
        QUAI_MUR = RIVF["RW"] + 1.0; QUAI = QUAI_MUR + 5.0
        cx, cz = monde(0.0, QUAI + 70.0); CENTRE = np.array([float(cx), float(cz)])
        t_loc, n_loc = repere(0.0)
    else:
        a0 = alea(lieu["id"], 3) * 2 * math.pi
        t_loc = tdir if tdir is not None else np.array([math.cos(a0), math.sin(a0)])
        n_loc = np.array([-t_loc[1], t_loc[0]])
        # le centre sur la terre ferme la plus proche
        i, j = g(*CENTRE)
        if not (0 <= int(i) < NG and 0 <= int(j) < NG) or OCC[int(j), int(i)] == 1:
            free = np.argwhere(OCC == 0)
            if len(free) == 0: return None
            jj, ii = free[np.argmin(np.hypot(free[:, 0] - j, free[:, 1] - i))]
            CENTRE = np.array([X0 + (ii + 0.5) * PX, Z0 + (jj + 0.5) * PX])
    pa, pb = cfg["place"]
    if pa > 0:
        place = poly_place(CENTRE, t_loc, n_loc, pa, pb)
        remplit(place, 2); PLACES.append([P2(p) for p in place]); paver(place)
        ajoute_rue(place + [place[0]], 2.0, "rue")
        if cfg.get("puits"):
            BAT.append({"type": "puits", "c": P2(CENTRE), "angle": ang_of(t_loc)})
        else:
            BAT.append({"type": "fontaine", "c": P2(CENTRE), "angle": ang_of(t_loc)})
            nst = 2 if pa < 28 else 3
            for row in (-0.55, 0.55):
                for k in range(-nst, nst + 1):
                    if k == 0: continue
                    c = CENTRE + t_loc * (k * pa / (nst + 1)) + n_loc * (row * pb)
                    BAT.append({"type": "etal", "c": P2(c), "l": 3.2, "p": 2.6, "angle": ang_of(t_loc), "toile": int(rng.integers(0, 4))})
    def pose(poly):
        """réserve un emplacement s'il est libre"""
        if not libre(poly): return False
        marque(poly, 3); return True
    def cherche(l, p, dist0, angs=(0.0, 0.5, -0.5, 1.0, -1.0, 1.57, -1.57, 2.4, -2.4, 3.14)):
        """emplacement libre près de la place pour un grand bâtiment (axe le long de t_loc tourné)"""
        for dist in (dist0, dist0 + 15, dist0 + 35):
            for a in angs:
                dirv = n_loc * math.cos(a) + t_loc * math.sin(a)
                c = CENTRE + dirv * dist
                tt = np.array([dirv[1], -dirv[0]])          # sa normale = dirv : la façade (côté -n) regarde la place
                poly = rect(c, tt, l + 2, p + 2)
                if pose(poly): return c, tt, dirv
        return None
    if cfg.get("hotel"):
        c = CENTRE + n_loc * (pb + 2.5 + 10.0)
        if pose(rect(c, t_loc, 36.0, 22.0)):
            BAT.append({"type": "hotel_de_ville", "c": P2(c), "l": 34.0, "p": 20.0, "angle": ang_of(t_loc), "face": 0})
        else:
            # une route du royaume passe là : l'hôtel de ville se met sur un autre côté de la place
            r_ = cherche(36.0, 22.0, pb + 14.0)
            if r_ is not None:
                cc, tc, nc = r_
                BAT.append({"type": "hotel_de_ville", "c": P2(cc), "l": 34.0, "p": 20.0, "angle": ang_of(tc), "face": 0})
    if cfg.get("cathedrale"):
        if RIVF:
            tc, nc = repere(-160.0); cc = np.array(monde(-160.0, QUAI + 105.0), float)
            ok_ = pose(rect(cc + nc * 3.0, tc, 30.0, 82.0))
        else:
            r_ = cherche(30.0, 104.0, pb + 62.0)
            ok_ = r_ is not None
            if ok_: cc, tc, nc = r_[0], r_[1], r_[2]; cc = cc + nc * 0.0
        if ok_:
            # la nef suit nc, façade du côté de la place (-nc) ; parvis devant
            cpar = cc - nc * (37.0 + 11.0)
            par = rect(cpar, tc, 32.0, 22.0)
            remplit(par, 2); PLACES.append([P2(p) for p in par]); paver(par)
            ajoute_rue(par + [par[0]], 2.0, "rue")
            BAT.append({"type": "cathedrale", "c": P2(cc), "l": 28.0, "p": 74.0, "angle": ang_of(tc)})
    if cfg.get("eglise") or cfg.get("chapelle"):
        grand = bool(cfg.get("eglise"))
        L_, W_ = (40.0, 14.0) if grand else (20.0, 9.0)
        r_ = cherche(W_ + 4, L_ + 18, pb + L_ / 2 + 12)
        if r_ is not None:
            cc, tc, nc = r_
            BAT.append({"type": "eglise", "c": P2(cc), "l": W_, "p": L_, "angle": ang_of(tc), "grande": int(grand)})
    if cfg.get("palais"):
        # le palais de l'autre côté de la place (l'hôtel de ville est devant), une esplanade pavée entre les deux
        r_ = cherche(86.0, 64.0, pb + 80.0, angs=(3.14, 2.6, -2.6, 2.0, -2.0, 1.57, -1.57, 1.0, -1.0, 0.0))
        if r_ is not None:
            cc, tc, nc = r_
            BAT.append({"type": "palais", "c": P2(cc), "l": 70.0, "p": 44.0, "angle": ang_of(tc)})
            d0 = float(np.dot(cc - CENTRE, nc))
            a_, b_ = pb - 3.0, d0 - 31.0
            if b_ > a_ + 6.0:
                esp = rect(CENTRE + nc * ((a_ + b_) / 2), tc, 34.0, b_ - a_)
                res = masque_local(esp)
                if res is not None:
                    mn, m = res; hh, ww = m.shape
                    sub = OCC[mn[1]:mn[1] + hh, mn[0]:mn[0] + ww]
                    sub[m & (sub == 0)] = 2
                PLACES.append([P2(p) for p in esp]); paver(esp)
            PALAIS_VUE = (CENTRE - nc * 6.0, cc)
    if cfg.get("guilde"):
        # la maison de la guilde au centre du lieu, sa place devant
        tg, ng = t_loc, n_loc
        gc = CENTRE + ng * 16.5
        pl = rect(CENTRE - ng * 6.0, tg, 40.0, 14.0)
        remplit(pl, 2); PLACES.append([P2(p) for p in pl]); paver(pl)
        ok_ = pose(rect(gc, tg, 44.0, 30.0))
        if not ok_:
            r_ = cherche(44.0, 30.0, 16.5)
            if r_ is not None: gc, tg, ng = r_; ok_ = True
        if ok_:
            BAT.append({"type": "guilde", "c": P2(gc), "l": 38.0, "p": 24.0, "angle": ang_of(tg), "banniere": GUILDES.get(lieu["id"], 0)})
    if cfg.get("guilde_dt") and RIVF:
        tg, ng = repere(330.0)
        gc = np.array(monde(330.0, QUAI + 3.0 + 18.0 + 14.0), float)
        pl = rect(np.array(monde(330.0, QUAI + 3.0 + 9.0), float), tg, 48.0, 18.0)
        remplit(pl, 2); PLACES.append([P2(p) for p in pl]); paver(pl)
        BAT.append({"type": "guilde", "c": P2(gc), "l": 42.0, "p": 28.0, "angle": ang_of(tg), "banniere": 0})
        marque(rect(gc - ng * 1.5, tg, 46.0, 38.0), 3)
    PARC = None
    if cfg.get("parc") and RIVF:
        ps, pd = -40.0, -(QUAI + 75.0)
        tp, npk = repere(ps)
        pc = np.array(monde(ps, pd), float)
        parc = poly_place(pc, tp, npk, 75.0, 52.0)
        remplit(parc, 2)
        PARC = dict(c=pc, t=tp, n=npk)
        ARBRES.append({"c": P2(pc), "v": 0, "echelle": 2.7, "geant": True})
        for k in range(12):
            for _ in range(20):
                off = np.array([rng.uniform(-68, 68), rng.uniform(-46, 46)])
                if math.hypot(off[0], off[1]) < 34: continue
                if abs(off[0] - 6) < 14 and off[1] > 0: continue
                q = pc + tp * off[0] + npk * off[1]
                ARBRES.append({"c": P2(q), "v": int(rng.choice([0, 1, 2, 3, 4, 5])), "echelle": round(float(rng.uniform(0.8, 1.1)), 2)})
                break
        an = np.linspace(0, 2 * math.pi, 64)
        ajoute_rue([pc + tp * math.cos(a) * 32 + npk * math.sin(a) * 26 for a in an], 1.3, "allee")
        ajoute_rue([pc - tp * 74, pc + tp * 74], 1.4, "allee")
        ajoute_rue([pc - npk * 50, pc + npk * 50], 1.4, "allee")
    # ------------------------------------------------ quais et ponts (ville sur une rivière)
    PONTS_S = []
    if RIVF:
        LN = R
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
                    if len(cur) > 2: QUAIS.append({"pts": cur, "cote": sg})
                    cur = []
                else: cur.append([round(float(x), 2), round(float(z), 2), round(float(l), 2)])
            if len(cur) > 2: QUAIS.append({"pts": cur, "cote": sg})
        for s in PONTS_S:
            dd_ = np.arange(-QUAI, QUAI + 0.1, 3.0)
            xp, zp = monde([s] * len(dd_), dd_)
            ajoute_rue(list(zip(xp, zp)), 2.6, "pont")
            trace(list(zip(xp, zp)), 2 * 2.6 + 1.2, 2)
    # ------------------------------------------------ semis, cellules de Voronoï → rues
    def espace(p):
        r = math.hypot(p[0] - CX, p[1] - CZ) / R
        return cfg["rho"][0] + (cfg["rho"][1] - cfg["rho"][0]) * min(r, 1.0) ** 1.4
    seeds = [CENTRE.copy()]
    for _ in range(int(9000 * max(R / 440.0, 0.3))):
        a = rng.uniform(0, 2 * math.pi); r = R * math.sqrt(rng.uniform(0, 1.0)) * 1.05
        p = np.array([CX + math.cos(a) * r, CZ + math.sin(a) * r])
        i, j = g(*p)
        if not (0 <= int(i) < NG and 0 <= int(j) < NG): continue
        if OCC[int(j), int(i)] == 1 and rng.random() < 0.85: continue
        if min(np.hypot(*(np.array(seeds) - p).T)) < espace(p): continue
        seeds.append(p)
    seeds = np.array(seeds)
    if len(seeds) < 4: return None
    far = np.array([[CX + 5 * R * math.cos(a), CZ + 5 * R * math.sin(a)] for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)])
    vor = Voronoi(np.vstack([seeds, far]))
    def dans(p):
        i, j = g(*p)
        return 0 <= int(i) < NG and 0 <= int(j) < NG and OCC[int(j), int(i)] != 1
    aretes = []
    for (v1, v2) in vor.ridge_vertices:
        if v1 < 0 or v2 < 0: continue
        a = vor.vertices[v1]; c = vor.vertices[v2]
        if np.hypot(*(a - c)) < 4.0: continue
        if np.hypot(*(a - CENTRE)) > R * 1.2 and np.hypot(*(c - CENTRE)) > R * 1.2: continue
        aretes.append((v1, v2))
    adj = {}
    for v1, v2 in aretes:
        L = float(np.hypot(*(vor.vertices[v1] - vor.vertices[v2])))
        if not dans((vor.vertices[v1] + vor.vertices[v2]) / 2): L *= 50.0
        adj.setdefault(v1, []).append((v2, L)); adj.setdefault(v2, []).append((v1, L))
    principales = set()
    if adj:
        def plus_proche(p): return min(adj.keys(), key=lambda v: np.hypot(*(vor.vertices[v] - p)))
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
        L = float(np.hypot(*(c - a))); n = max(2, int(L / 6.0) + 1)
        t = np.linspace(0, 1, n)
        nn = np.array([-(c - a)[1], (c - a)[0]]) / max(L, 1e-6)
        ph = rng.uniform(0, math.pi)
        off = amp * L * np.sin(math.pi * t) * (0.7 + 0.3 * np.sin(2 * math.pi * t + ph))
        return [a + (c - a) * tt + nn * oo for tt, oo in zip(t, off)]
    nb = {"principale": 0, "rue": 0, "ruelle": 0, "impasse": 0, "aucune": 0}
    village = lieu["t"] in ("village", "guilde")
    for v1, v2 in aretes:
        a = vor.vertices[v1]; c = vor.vertices[v2]
        key = (min(v1, v2), max(v1, v2))
        rc = np.hypot(*(((a + c) / 2) - CENTRE)) / R
        if key in principales: cl, hw = "principale", (2.6 if not village else 2.0)
        else:
            u = rng.random()
            if u < (0.10 + 0.12 * rc) * (1.6 if village else 1.0): cl = "aucune"
            elif u < 0.45 - 0.1 * rc: cl, hw = "ruelle", float(rng.uniform(1.0, 1.3))
            else: cl, hw = "rue", float(rng.uniform(1.8, 2.2)) * (0.85 if village else 1.0)
        if cl == "aucune": nb[cl] += 1; continue
        pts = courbe(a, c, 0.05 if cl == "principale" else 0.09)
        if cl == "ruelle" and rng.random() < 0.22:
            k = int(len(pts) * rng.uniform(0.45, 0.7)); pts = pts[:max(k, 2)]; cl = "impasse"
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
            ajoute_rue(prt, hw, cl); nb[cl] += 1
    for r in RUES:
        if r["classe"] in ("pave",): continue
        trace(r["pts"], 2 * r["hw"] + (1.2 if r["classe"] in ("principale", "rue", "quai", "pont") else 0.6), 2)
    deg = {}
    for v1, v2 in aretes:
        deg[v1] = deg.get(v1, 0) + 1; deg[v2] = deg.get(v2, 0) + 1
    for v, dg in deg.items():
        p = vor.vertices[v]
        if dg >= 3 and dans(p) and np.hypot(*(p - CENTRE)) > 60 and np.hypot(*(p - CENTRE)) < R * 0.8 and rng.random() < (0.12 if not village else 0.0):
            rad = float(rng.uniform(6.0, 9.5))
            poly = [p + rad * np.array([math.cos(a), math.sin(a)]) * (1 + rng.uniform(-0.15, 0.15)) for a in np.linspace(0, 2 * math.pi, 10, endpoint=False)]
            remplit(poly, 2); ajoute_rue(poly + [poly[0]], 1.5, "place"); paver(poly)
            PLACES.append([P2(q) for q in poly])
    # ------------------------------------------------ maisons le long des rues
    ordre = {"principale": 0, "quai": 1, "place": 2, "rue": 3, "pont": 9, "ruelle": 4, "impasse": 5, "allee": 9, "pave": 9}
    def tire_toit():
        ks = [k for k, _ in sty["toits"]]; ps = np.array([p for _, p in sty["toits"]], float)
        return int(rng.choice(ks, p=ps / ps.sum()))
    nmaisons = 0
    REJ = {"libre": 0, "pente": 0, "petit": 0}
    for r in sorted(RUES, key=lambda r: ordre.get(r["classe"], 9)):
        if ordre.get(r["classe"], 9) >= 9: continue
        Pp = np.array(r["pts"], float)
        seg = np.hypot(*np.diff(Pp, axis=0).T); cum = np.r_[0, np.cumsum(seg)]; Ltot = cum[-1]
        if Ltot < 6: continue
        hw = r["hw"]
        def pos(s):
            s = min(max(s, 0.0), Ltot - 1e-6)
            k = int(np.searchsorted(cum, s, side="right") - 1); k = min(max(k, 0), len(seg) - 1)
            t = (s - cum[k]) / max(seg[k], 1e-6)
            return Pp[k] + (Pp[k + 1] - Pp[k]) * t, (Pp[k + 1] - Pp[k]) / max(seg[k], 1e-6)
        for side in ([1] if r["classe"] == "quai" else [1, -1]):
            s = 0.5
            while s < Ltot - 4.0:
                p, tg = pos(s)
                rc = np.hypot(*(p - CENTRE)) / R
                w = float(rng.uniform(*cfg["larg"])) * (1.0 + 0.35 * rc)
                dpt = float(rng.uniform(*cfg["prof"]))
                if s + w > Ltot: break
                if rng.random() < cfg["trou"] * (0.5 + rc):
                    s += w * rng.uniform(0.6, 1.4); continue
                pm, tm = pos(s + w / 2)
                nside = np.array([-tm[1], tm[0]]) * side
                if r["classe"] == "quai" and RIVF:
                    kq = int(np.argmin(np.hypot(RIVF["AX"][:, 0] - pm[0], RIVF["AX"][:, 1] - pm[1])))
                    nr_ = RIVF["NRM"][kq]; dv_ = float(np.dot(pm - RIVF["AX"][kq], nr_))
                    if np.dot(nside, nr_) * dv_ < 0: nside = -nside
                placed = False
                for (ww_, dp) in [(w, dpt), (w, dpt - 2.0), (w * 0.75, dpt), (w * 0.75, dpt - 3.0), (w, dpt - 3.5)]:
                    if dp < 6.0 or ww_ < 4.5: REJ["petit"] += 1; continue
                    w = ww_
                    recul = hw + 0.95 + float(rng.uniform(0.0, 0.3)) + (float(rng.uniform(0, 2.5)) if village else 0.0)
                    c = pm + nside * (recul + dp / 2)
                    tt = np.array([nside[1], -nside[0]])
                    poly = rect(c, tt, w, dp)
                    if not libre(rect(c, tt, w - 0.5, dp - 0.5)): REJ["libre"] += 1; continue
                    hgs = sol(np.array([q[0] for q in poly]), np.array([q[1] for q in poly]))
                    if hgs.max() - hgs.min() > (0.9 if cfg.get("raide") else (0.75 if cfg["style"] in ("montagne", "nord") else 0.6)) * max(w, dp): REJ["pente"] += 1; continue
                    marque(poly, 3)
                    f = 1.0 - min(rc, 1.0)
                    et = int(np.clip(round(cfg["etages"][0] + cfg["etages"][1] * f + rng.normal(0, 0.55)), 1, 4))
                    if r["classe"] in ("ruelle", "impasse") and rng.random() < 0.5: et = max(1, et - 1)
                    plat = int(rng.random() < sty["plat"])
                    BAT.append({"type": "maison", "c": P2(c), "l": round(w, 2), "p": round(dp, 2), "angle": ang_of(tt), "face": 0,
                                "etages": et, "rdc": int(rng.random() < sty["rdc"]), "colombage": int(rng.random() < sty["colombage"]),
                                "crepi": int(rng.choice(sty["crepi"])), "toit": tire_toit(), "plat": plat,
                                "pignon": int(rng.random() < 0.3), "pente": round(float(rng.uniform(*sty["pente"])), 2),
                                "debord": sty["debord"], "volets": int(rng.integers(0, 4)) if rng.random() < sty["volets"] else 4,
                                "cheminee": int(rng.random() < (0.8 if not plat else 0.0) * (0.0 if cfg["style"] == "jungle" else 1.0)),
                                "porte": round(float(rng.random()), 3), "graine": int(rng.integers(0, 1 << 20))})
                    nmaisons += 1; placed = True
                    break
                s += w if placed else 1.5
    # ------------------------------------------------ jardins : quelques arbres au cœur des îlots
    ess = {"centre": [0, 1, 2, 3, 4, 5, 6], "nord": [9, 10, 11, 5, 6], "montagne": [7, 8, 9, 10, 11], "sud": [0, 1, 12, 13, 14, 15],
           "desert": [12, 13], "jungle": [16, 17, 12, 13], "edoria": [0, 1, 2, 3, 4]}[cfg["style"]]
    dt = ndimage.distance_transform_edt(OCC == 0) * PX
    cand = np.argwhere(dt > (4.2 if cfg["style"] != "desert" else 3.2))
    if len(cand):
        cand = cand[rng.permutation(len(cand))[:40000]]
        nmax = int(nmaisons * (0.3 if cfg["style"] != "desert" else 0.06)) + 2
        prise = set()
        for (j, i) in cand:
            x = X0 + (i + 0.5) * PX; z = Z0 + (j + 0.5) * PX
            k = (int(x // 11.0), int(z // 11.0))
            if any((k[0] + a_, k[1] + b_) in prise for a_ in (-1, 0, 1) for b_ in (-1, 0, 1)): continue
            prise.add(k)
            ARBRES.append({"c": [round(float(x), 2), round(float(z), 2)], "v": int(rng.choice(ess)), "echelle": round(float(rng.uniform(0.55, 0.85)), 2)})
            if len(prise) >= nmax: break
    # ------------------------------------------------ masque de la ville (relief adouci, arbres retirés)
    c8 = np.arange(N) * 8.0 - HALF
    I0 = max(int((CX - W0 - 100 + HALF) / 8), 0); I1 = min(int((CX + W0 + 100 + HALF) / 8), N)
    J0 = max(int((CZ - W0 - 100 + HALF) / 8), 0); J1 = min(int((CZ + W0 + 100 + HALF) / 8), N)
    sx, sz = np.meshgrid(c8[I0:I1], c8[J0:J1])
    fin = (OCC != 1).astype(np.float32)
    mk = ndimage.map_coordinates(fin, [(sz - Z0) / PX, (sx - X0) / PX], order=1, mode="constant", cval=0.0)
    mk = ndimage.gaussian_filter(mk, 2.0)
    M_ = MASK2 if montagne else MASK
    M_[J0:J1, I0:I1] = np.maximum(M_[J0:J1, I0:I1], np.clip(mk * 1.3, 0, 1))
    # ------------------------------------------------ points de vue (captures)
    VUES = {}
    hv = [b for b in BAT if b["type"] == "hotel_de_ville"]
    if hv and pa > 0:
        TH = np.array(hv[0]["c"]); cam = CENTRE + (CENTRE - TH) / np.linalg.norm(CENTRE - TH) * min(22.0, pb)
        VUES["place"] = P2(cam) + [1.8] + P2(TH) + [7.0]
    ca = [b for b in BAT if b["type"] == "cathedrale"]
    if ca:
        a = ca[0]["angle"]; tcv = np.array([math.cos(a), math.sin(a)]); ncv = np.array([-math.sin(a), math.cos(a)])
        fac = np.array(ca[0]["c"]) - ncv * 37.0
        VUES["cathedrale"] = P2(fac - ncv * 20.0 - tcv * 14.0) + [1.7] + P2(fac) + [17.0]
    gu = [b for b in BAT if b["type"] == "guilde"]
    if gu and RIVF:
        VUES["guilde"] = P2(monde(270.0, -(QUAI + 0.5))) + [2.0] + gu[0]["c"] + [9.0]
    elif gu:
        a = gu[0]["angle"]; ncv = np.array([-math.sin(a), math.cos(a)]); tcv = np.array([math.cos(a), math.sin(a)])
        VUES["guilde"] = P2(np.array(gu[0]["c"]) - ncv * 42.0 - tcv * 10.0) + [1.8] + gu[0]["c"] + [8.0]
    eg = [b for b in BAT if b["type"] == "eglise"]
    if eg:
        a = eg[0]["angle"]; tcv = np.array([math.cos(a), math.sin(a)]); ncv = np.array([-math.sin(a), math.cos(a)])
        fac = np.array(eg[0]["c"]) - ncv * (eg[0]["p"] / 2.0)
        VUES["eglise"] = P2(fac - ncv * 19.0 - tcv * 6.0) + [1.7] + P2(fac) + [8.0 if eg[0]["grande"] else 6.0]
    pal = [b for b in BAT if b["type"] == "palais"]
    if pal:
        a = pal[0]["angle"]; ncv = np.array([-math.sin(a), math.cos(a)])
        VUES["palais"] = P2(np.array(pal[0]["c"]) - ncv * 70.0) + [1.8] + pal[0]["c"] + [12.0]
    if RIVF:
        VUES["vue"] = P2(monde(160, -260)) + [70.0] + P2(monde(-20, 120)) + [0.0]
        VUES["quais"] = P2(monde(140, QUAI - 1.5)) + [1.8] + P2(monde(-30, 8.0)) + [3.0]
    else:
        # vue d'ensemble depuis le côté le plus bas
        best = None
        for a in np.linspace(0, 2 * math.pi, 12, endpoint=False):
            c = CENTRE + np.array([math.cos(a), math.sin(a)]) * (R + 90.0)
            hc = float(sol([c[0]], [c[1]])[0])
            if hc < 0.5: continue
            if best is None or hc < best[0]: best = (hc, c)
        if best is not None:
            VUES["vue"] = P2(best[1]) + [max(45.0, R * 0.22)] + P2(CENTRE) + [0.0]
    if PARC:
        VUES["parc"] = P2(PARC["c"] - PARC["n"] * 44.0 + PARC["t"] * 6.0) + [1.8] + P2(PARC["c"]) + [14.0]
    rl = [r for r in RUES if r["classe"] in ("ruelle", "impasse")]
    def lg(r): Pp = np.array(r["pts"]); return np.sum(np.hypot(*np.diff(Pp, axis=0).T))
    rl = sorted([r for r in rl if np.hypot(*(np.array(r["pts"][0]) - CENTRE)) < R * 0.5], key=lambda r: -lg(r))
    if rl:
        Pp = np.array(rl[0]["pts"]); VUES["ruelle"] = P2(Pp[0]) + [1.7] + P2(Pp[min(len(Pp) - 1, 4)]) + [2.2]
    ru = [r for r in RUES if r["classe"] in ("principale", "rue")]
    if ru:
        Pp = np.array(max(ru, key=lambda r: len(r["pts"]))["pts"]); k = len(Pp) // 2
        VUES["rue"] = P2(Pp[k]) + [1.7] + P2(Pp[min(len(Pp) - 1, k + 4)]) + [3.0]
    print("%-28s %-9s R %3.0f m · %4d maisons · %3d arbres · rues %s · refus %s" % (lieu["n"], cfg["style"], R, nmaisons, len(ARBRES), nb, REJ), flush=True)
    os.makedirs("/tmp/plans", exist_ok=True)
    im = np.zeros(OCC.shape + (3,), np.uint8)
    im[OCC == 0] = (90, 140, 70); im[OCC == 1] = (40, 60, 120); im[OCC == 2] = (150, 150, 150); im[OCC == 3] = (180, 70, 50)
    Image.fromarray(im).resize((max(NG // 3, 1), max(NG // 3, 1))).save("/tmp/plans/%s.png" % lieu["id"])
    return {"nom": lieu["n"], "id": lieu["id"], "type": lieu["t"], "style": cfg["style"], "centre": [CX, CZ], "rues": RUES,
            "batiments": BAT, "quais": QUAIS, "arbres": ARBRES, "places": PLACES, "vues": VUES,
            "neige": int(cfg["style"] == "nord" or float(sol(np.array([CX]), np.array([CZ]))[0]) > 1300.0)}

# ---------------------------------------------------------------- toutes les villes
seul = set(A.seulement.split(",")) - {""}
sauf = set(A.sauf.split(",")) - {""}
for f in os.listdir(VILLES):
    if f.endswith(".json") and (not seul or f[:-5] in seul) and f[:-5] not in sauf: os.remove(os.path.join(VILLES, f))
total = 0
for l in LIEUX:
    if seul and l["id"] not in seul: continue
    if l["id"] in sauf: continue
    cfg = config(l)
    if cfg is None: continue
    rng = np.random.default_rng(zlib.crc32(l["id"].encode()) & 0xFFFFFFFF)
    vj = planifier(l, cfg, rng)
    if vj is not None and sum(1 for b in vj["batiments"] if b["type"] == "maison") < 20:
        # trop peu de place (lac, falaise) : la ville s'étend plus loin
        cfg = dict(cfg); cfg["R"] = cfg["R"] * 1.45
        rng = np.random.default_rng((zlib.crc32(l["id"].encode()) + 7) & 0xFFFFFFFF)
        vj = planifier(l, cfg, rng)
    if vj is None:
        print("  (pas de place pour %s)" % l["n"]); continue
    json.dump(vj, open(os.path.join(VILLES, l["id"] + ".json"), "w"), ensure_ascii=False, separators=(",", ":"))
    total += sum(1 for b in vj["batiments"] if b["type"] == "maison")
print("en tout : %d maisons" % total)

# ---------------------------------------------------------------- relief adouci, rochers effacés, arbres retirés, ni forêt ni champs en ville
Hn = H + (H_L1 - H) * MASK + (H_L2 - H) * MASK2 * (1.0 - MASK)
MASK = np.maximum(MASK, MASK2)
np.clip(np.round((Hn - rj["hmin"]) / HS), 0, 65535).astype("<u2").tofile(os.path.join(A.sortie, "relief.r16"))
rug = np.fromfile(os.path.join(A.entree, "rugosite.u8"), np.uint8).reshape(2049, 2049).astype(np.float32)
m16 = np.clip(ndimage.maximum_filter(MASK[::2, ::2], size=3) * 1.4, 0, 1)
np.round(rug * (1.0 - m16)).astype(np.uint8).tofile(os.path.join(A.sortie, "rugosite.u8"))
NC, CASE = 5462, 6.0
arb = np.fromfile(os.path.join(A.entree, "arbres.u8"), np.uint8).reshape(NC, NC)
cxs = -HALF + (np.arange(NC) + 0.5) * CASE
for j0 in range(0, NC, 1024):
    tz_ = cxs[j0:j0 + 1024]
    tx, tz = np.meshgrid(cxs, tz_)
    mt = ndimage.map_coordinates(MASK, [(tz + HALF) / 8.0, (tx + HALF) / 8.0], order=1)
    sub = arb[j0:j0 + 1024]; sub[mt > 0.05] = 0
arb.tofile(os.path.join(A.sortie, "arbres.u8"))
for f in ("macro.png", "carte.jpg"):
    shutil.copyfile(os.path.join(A.entree, f), os.path.join(A.sortie, f))
for f in ("ctl1.png", "ctl2.png"):
    im = np.asarray(Image.open(os.path.join(A.entree, f)).convert("RGBA")).astype(np.float32)
    im[..., 0] *= 1.0 - m16[:im.shape[0], :im.shape[1]]
    Image.fromarray(np.clip(np.round(im), 0, 255).astype(np.uint8), "RGBA").save(os.path.join(CTL_DIR, f), optimize=True)
print("fini")
