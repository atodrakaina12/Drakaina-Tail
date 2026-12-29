#!/usr/bin/env python3
"""Routes, chemins et ponts du royaume de Fiora.

1. Réseau : routes royales entre la capitale, les villes et les ports (arbre couvrant + quelques
   liaisons de plus quand le détour est trop long), routes de terre vers les villages et les guildes,
   sentiers vers les sites isolés. Chaque liaison suit le chemin le moins coûteux sur une grille
   de 16 m (tools/gen/chemins.c) : pentes douces, rivières traversées par des ponts, ni lacs ni mer.
2. Tracé : les cases deviennent des lignes lissées, découpées aux carrefours ; profil en long adouci ;
   ponts là où la route traverse une rivière (tablier au-dessus de l'eau, rampes d'accès).
3. Monde : le sol est aplani sous les routes (déblais, remblais), le relief rocheux effacé, les arbres
   retirés du passage ; carte des routes pour le shader du sol (assets/monde/routes.png), ponts
   (assets/monde/ponts.json), tracés (assets/monde/routes.json), routes sur la carte du jeu.

À lancer après cuire.py, rives.py et foret.py (il modifie relief.r16, rugosite.u8, arbres.u8, macro.png
et assets/ui/carte.jpg ; les originaux sont lus dans --origine) :
  gcc -O3 -march=native -ffast-math tools/gen/chemins.c -o /tmp/chemins -lm
  python3 tools/gen/routes.py --origine /tmp/orig --monde /tmp/monde
"""
import argparse, json, math, os, struct, subprocess, sys, time
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import Delaunay, cKDTree

ap = argparse.ArgumentParser()
ap.add_argument("--projet", default=os.path.join(os.path.dirname(__file__), "..", ".."))
ap.add_argument("--origine", default="/tmp/orig", help="copies d'origine : relief.r16, rugosite.u8, arbres.u8, macro.png, carte.jpg")
ap.add_argument("--monde", default="/tmp/monde", help="sorties du générateur (carte.png, carte_noms.png)")
ap.add_argument("--chemins", default="/tmp/chemins")
ap.add_argument("--travail", default="/tmp/routes_travail")
ap.add_argument("--reprendre", action="store_true", help="réutiliser les chemins déjà calculés")
A = ap.parse_args()
PROJ = os.path.abspath(A.projet)
MONDE = os.path.join(PROJ, "assets", "monde")
os.makedirs(A.travail, exist_ok=True)
T0 = time.time()
def log(*a): print("[%5.1f s]" % (time.time() - T0), *a, flush=True)

N8, HALF, WORLD = 4097, 16384.0, 32768.0
N16 = 2049
rj = json.load(open(os.path.join(MONDE, "relief.json")))
HMIN, HMAX = float(rj["hmin"]), float(rj["hmax"])
HS = (HMAX - HMIN) / 65535.0
raw = np.fromfile(os.path.join(A.origine, "relief.r16"), dtype="<u2").reshape(N8, N8)
H8 = HMIN + raw.astype(np.float64) * HS
H16 = H8[::2, ::2].astype(np.float32)

# ---------------------------------------------------------------- eau : lacs, rivières, mer
b = open(os.path.join(MONDE, "eaux.bin"), "rb").read()
nl, nr = struct.unpack("<II", b[4:12]); o = 12
LAC16 = np.zeros((N16, N16), bool)
for k in range(nl):
    lvl, cnt = struct.unpack("<fI", b[o:o + 8]); o += 8
    xs = np.frombuffer(b, "<u2", cnt, o); o += cnt * 2
    ys = np.frombuffer(b, "<u2", cnt, o); o += cnt * 2
    LAC16[ys, xs] = True
RIV = []
for k in range(nr):
    n, = struct.unpack("<I", b[o:o + 4]); o += 4
    RIV.append(np.frombuffer(b, "<f4", n * 6, o).reshape(n, 6).astype(np.float64)); o += n * 24
# points des rivières tous les 2 m : position, niveau, demi-largeur d'eau, normale
rp, rl, rw, rn, rid = [], [], [], [], []
for ri, r in enumerate(RIV):
    for i in range(len(r) - 1):
        a, c = r[i], r[i + 1]
        d = c[:2] - a[:2]; L = math.hypot(*d)
        if L < 1e-3: continue
        m = max(1, int(L / 2.0))
        t = (np.arange(m) + 0.5) / m
        rp.append(a[None, :2] + d[None] * t[:, None])
        rl.append(a[2] + (c[2] - a[2]) * t)
        rw.append(np.maximum(a[4] + (c[4] - a[4]) * t, a[5] + (c[5] - a[5]) * t))
        rn.append(np.repeat([[-d[1] / L, d[0] / L]], m, 0))
        rid.append(np.full(m, ri))
RP = np.concatenate(rp); RL = np.concatenate(rl); RW = np.concatenate(rw); RN = np.concatenate(rn); RID = np.concatenate(rid)
RTREE = cKDTree(RP)
log("eau :", nl, "lacs,", nr, "rivières,", len(RP), "points")

def grille_xz(n, pas):
    c = np.arange(n) * pas - HALF
    return np.meshgrid(c, c)            # X[j, i], Z[j, i]

def mouille(X, Z, marge=0.0):
    """case dans le lit d'une rivière (distance au fil de l'eau < demi-largeur + marge)"""
    pts = np.stack([X.ravel(), Z.ravel()], 1)
    d, k = RTREE.query(pts, distance_upper_bound=60.0)
    ok = np.isfinite(d)
    w = np.zeros(len(pts), bool)
    w[ok] = d[ok] < RW[k[ok]] + marge
    return w.reshape(X.shape)

X16, Z16 = grille_xz(N16, 16.0)
RIV16 = mouille(X16, Z16, 2.0)
MER16 = (H16 < -0.2) & ~RIV16
EAU16 = np.zeros((N16, N16), np.uint8)
EAU16[RIV16] = 1
EAU16[LAC16 | MER16] = 2
EAU16[[0, -1], :] = 2; EAU16[:, [0, -1]] = 2

# ---------------------------------------------------------------- coût du terrain (×10)
def ctl(nom):
    return np.asarray(Image.open(os.path.join(MONDE, nom)).convert("RGBA"), np.float32) / 255.0
c1, c2, c3 = ctl("ctl1.png"), ctl("ctl2.png"), ctl("ctl3.png")
ter = 10.0 + 4.0 * c1[..., 0] + 9.0 * c1[..., 1] + 4.0 * c1[..., 3] - 1.5 * c2[..., 0] + 6.0 * c2[..., 1] \
      + 16.0 * c2[..., 2] + 7.0 * c3[..., 1] + 9.0 * c3[..., 2]
TER16 = np.clip(ter, 8, 60).astype(np.uint8)
if TER16.shape != (N16, N16):
    TER16 = np.pad(TER16, ((0, N16 - TER16.shape[0]), (0, N16 - TER16.shape[1])), mode="edge")

# ---------------------------------------------------------------- les liaisons
lj = json.load(open(os.path.join(MONDE, "lieux.json")))
LIEUX = lj["lieux"]
def cellule(l):
    i = int(round((l["x"] + HALF) / 16.0)); j = int(round((l["z"] + HALF) / 16.0))
    # sur la terre ferme la plus proche
    if EAU16[j, i] == 2:
        best = None
        for r in range(1, 40):
            for dj in range(-r, r + 1):
                for di in range(-r, r + 1):
                    if max(abs(di), abs(dj)) != r: continue
                    ii, jj = i + di, j + dj
                    if 0 < ii < N16 - 1 and 0 < jj < N16 - 1 and EAU16[jj, ii] != 2:
                        best = (ii, jj); break
                if best: break
            if best: break
        if best: i, j = best
    return i, j

royaux = [l for l in LIEUX if l["t"] in ("capitale", "ville", "port")]
vill = [l for l in LIEUX if l["t"] in ("village", "guilde")]
sites = [l for l in LIEUX if l["t"] == "site"]
for l in LIEUX: l["cell"] = cellule(l)
# terres séparées par la mer ou les lacs (îles) : chaque île a son propre réseau
TERRES, _ = ndimage.label(EAU16 != 2)
for l in LIEUX: l["ile"] = int(TERRES[l["cell"][1], l["cell"][0]])

def lancer(requetes, nom):
    q = os.path.join(A.travail, nom + "_req.txt"); s = os.path.join(A.travail, nom + "_sortie.txt")
    with open(q, "w") as f:
        for r in requetes: f.write("%d %d %d %d %d %d\n" % r)
    if not (A.reprendre and os.path.exists(s)):
        subprocess.run([A.chemins, os.path.join(A.travail, "grille.bin"), q, s, os.path.join(A.travail, "etat.u8")],
                       check=True, stderr=subprocess.DEVNULL)
    out = []
    for ligne in open(s):
        v = list(map(int, ligne.split()))
        n = v[2]
        out.append((v[1], np.array(v[3:3 + 2 * n], np.int32).reshape(n, 2)))
    return out

if not A.reprendre:
    with open(os.path.join(A.travail, "grille.bin"), "wb") as f:
        f.write(struct.pack("<i", N16)); f.write(H16.tobytes()); f.write(EAU16.tobytes()); f.write(TER16.tobytes())
    if os.path.exists(os.path.join(A.travail, "etat.u8")): os.remove(os.path.join(A.travail, "etat.u8"))

CHEMINS = []    # (classe, cases)
pos = np.array([[l["x"], l["z"]] for l in royaux])
tri = Delaunay(pos)
aretes = set()
for s in tri.simplices:
    for a, c in ((s[0], s[1]), (s[1], s[2]), (s[0], s[2])):
        aretes.add((min(a, c), max(a, c)))
aretes = sorted(aretes, key=lambda e: np.linalg.norm(pos[e[0]] - pos[e[1]]))
# 1) arbre couvrant
par = list(range(len(royaux)))
def racine(a):
    while par[a] != a:
        par[a] = par[par[a]]; a = par[a]
    return a
arbre, reste = [], []
aretes = [e for e in aretes if royaux[e[0]]["ile"] == royaux[e[1]]["ile"]]
for e in aretes:
    ra, rc = racine(e[0]), racine(e[1])
    if ra != rc and np.linalg.norm(pos[e[0]] - pos[e[1]]) < 16000: par[ra] = rc; arbre.append(e)
    else: reste.append(e)
def req(e, cl):
    a, c = royaux[e[0]]["cell"], royaux[e[1]]["cell"]
    return (0, cl, a[0], a[1], c[0], c[1])
res = lancer([req(e, 1) for e in arbre], "royal1")
lg = {}
for e, (cl, cs) in zip(arbre, res):
    if len(cs): CHEMINS.append((1, cs)); lg[e] = 16.0 * len(cs)
log("routes royales (arbre) :", len(arbre), "liaisons,", sum(len(c) for _, c in res), "cases, sans chemin :", sum(1 for _, c in res if len(c) == 0))
# 2) liaisons de plus quand le détour par le réseau est trop long
def dist_reseau(a, c):
    import heapq
    G = {}
    for (u, v), L in lg.items():
        G.setdefault(u, []).append((v, L)); G.setdefault(v, []).append((u, L))
    d = {a: 0.0}; h = [(0.0, a)]
    while h:
        du, u = heapq.heappop(h)
        if u == c: return du
        if du > d.get(u, 1e18): continue
        for v, L in G.get(u, []):
            if du + L < d.get(v, 1e18): d[v] = du + L; heapq.heappush(h, (du + L, v))
    return 1e18
extra = []
for e in reste:
    D = np.linalg.norm(pos[e[0]] - pos[e[1]])
    if D > 9000: continue
    if dist_reseau(e[0], e[1]) > 1.55 * D * 1.25:
        extra.append(e); lg[e] = D * 1.25
res = lancer([req(e, 1) for e in extra], "royal2")
for e, (cl, cs) in zip(extra, res):
    if len(cs): CHEMINS.append((1, cs))
log("routes royales (raccourcis) :", len(extra))
# 3) villages et guildes : une route de terre jusqu'au réseau ; sur une île sans ville, les villages
#    sont reliés entre eux
iles_royales = {l["ile"] for l in royaux}
cen = np.array([l["cell"] for l in royaux], float)
v_res = [l for l in vill if l["ile"] in iles_royales]
v_iles = [l for l in vill if l["ile"] not in iles_royales]
iso = []
for ile in sorted({l["ile"] for l in v_iles}):
    g = [l for l in v_iles if l["ile"] == ile]
    for i in range(1, len(g)):
        # chaque village vers le plus proche des précédents (petit arbre)
        k = min(range(i), key=lambda k: math.hypot(g[i]["x"] - g[k]["x"], g[i]["z"] - g[k]["z"]))
        iso.append((g[i], g[k]))
res = lancer([(0, 2, a["cell"][0], a["cell"][1], c["cell"][0], c["cell"][1]) for a, c in iso], "iles")
for (a, c), (cl, cs) in zip(iso, res):
    if len(cs): CHEMINS.append((2, cs))
tailles = np.bincount(TERRES.ravel())
log("villages des îles sans ville :", ", ".join("%s (île %d, %.0f km², ville la plus proche %s)" % (l["n"], l["ile"], tailles[l["ile"]] * 256e-6,
    min(royaux, key=lambda r: math.hypot(r["x"] - l["x"], r["z"] - l["z"]))["n"]) for l in v_iles), "· liaisons :", len(iso))
v_res.sort(key=lambda l: np.min(np.hypot(cen[:, 0] - l["cell"][0], cen[:, 1] - l["cell"][1])))
res = lancer([(1, 2, l["cell"][0], l["cell"][1], 0, 0) for l in v_res], "routes")
for l, (cl, cs) in zip(v_res, res):
    if len(cs): CHEMINS.append((2, cs))
    else: log("  pas de route pour", l["n"])
# 4) sites : un sentier jusqu'au réseau (ou jusqu'au village de l'île)
iles_reseau = iles_royales | {l["ile"] for a, c in iso for l in (a, c)}
s_res = [l for l in sites if l["ile"] in iles_reseau]
s_vil = []
for l in sites:
    if l["ile"] in iles_reseau: continue
    g = [v for v in vill if v["ile"] == l["ile"]]
    if g: s_vil.append((l, min(g, key=lambda v: math.hypot(v["x"] - l["x"], v["z"] - l["z"]))))
    else: log("  pas de sentier pour", l["n"], "(île sans village)")
res = lancer([(1, 3, l["cell"][0], l["cell"][1], 0, 0) for l in s_res] +
             [(0, 3, l["cell"][0], l["cell"][1], v["cell"][0], v["cell"][1]) for l, v in s_vil], "sentiers")
for l, (cl, cs) in zip(s_res + [l for l, v in s_vil], res):
    if len(cs): CHEMINS.append((3, cs))
    else: log("  pas de sentier pour", l["n"])
# 5) sentiers de randonnée entre villages voisins
petits = vill + sites
pp = np.array([[l["x"], l["z"]] for l in petits])
paires = []
for i in range(len(petits)):
    for k in range(i + 1, len(petits)):
        D = np.linalg.norm(pp[i] - pp[k])
        if 1200 < D < 3600 and petits[i]["ile"] == petits[k]["ile"]: paires.append((D, i, k))
paires.sort()
res = lancer([(0, 3, petits[i]["cell"][0], petits[i]["cell"][1], petits[k]["cell"][0], petits[k]["cell"][1]) for D, i, k in paires[:24]], "rando")
for (D, i, k), (cl, cs) in zip(paires[:24], res):
    # seulement s'il ouvre un vrai nouveau passage (pas un doublon des routes)
    if len(cs) and len(cs) * 16.0 < 2.2 * D: CHEMINS.append((3, cs))
log("chemins :", len(CHEMINS))
np.save(os.path.join(A.travail, "chemins.npy"), np.array([(c, cs) for c, cs in CHEMINS], dtype=object), allow_pickle=True)

# ================================================================ 2. tracé
DEMI = {1: 3.0, 2: 2.1, 3: 0.75}           # demi-largeur de la chaussée (m)
NOM_CL = {1: "royale", 2: "route", 3: "sentier"}
aretes_cl = {}
for cl, cs in CHEMINS:
    c = cs[:, 1] * N16 + cs[:, 0]
    for a, d in zip(c[:-1], c[1:]):
        k = (min(a, d), max(a, d))
        aretes_cl[k] = min(aretes_cl.get(k, 9), cl)
voisins = {}
for a, d in aretes_cl:
    voisins.setdefault(a, []).append(d); voisins.setdefault(d, []).append(a)
bouts = {l["cell"][1] * N16 + l["cell"][0] for l in LIEUX}
noeuds = {n for n, v in voisins.items() if len(v) != 2 or n in bouts}
vues = set(); CHAINES = []
def suivre(a, d):
    ch = [a, d]; vues.add((min(a, d), max(a, d)))
    while ch[-1] not in noeuds:
        v = voisins[ch[-1]]
        nx = v[0] if v[0] != ch[-2] else v[1]
        k = (min(ch[-1], nx), max(ch[-1], nx))
        if k in vues: break
        vues.add(k); ch.append(nx)
    return ch
for n in noeuds:
    for d in voisins[n]:
        if (min(n, d), max(n, d)) not in vues: CHAINES.append(suivre(n, d))
for n in voisins:                           # boucles sans carrefour
    for d in voisins[n]:
        if (min(n, d), max(n, d)) not in vues: CHAINES.append(suivre(n, d))
log("tronçons :", len(CHAINES))

_SPL = {}
def bicub(Hg, x, z, pas):
    k = id(Hg)
    if k not in _SPL: _SPL[k] = ndimage.spline_filter(Hg, order=3, mode="nearest")
    return ndimage.map_coordinates(_SPL[k], [(np.asarray(z) + HALF) / pas, (np.asarray(x) + HALF) / pas], order=3, mode="nearest", prefilter=False)

def lisser_ligne(P):
    """escaliers de la grille → courbe douce (extrémités fixes), puis un point tous les 2 m"""
    P = P.astype(np.float64)
    if len(P) > 4:
        Q = P.copy()
        for _ in range(3):
            Q[1:-1] = 0.25 * Q[:-2] + 0.5 * Q[1:-1] + 0.25 * Q[2:]
        P = Q
    for _ in range(3):
        if len(P) < 3: break
        R = [P[0]]
        for a, c in zip(P[:-1], P[1:]):
            R.append(0.75 * a + 0.25 * c); R.append(0.25 * a + 0.75 * c)
        R.append(P[-1]); P = np.array(R)
    d = np.r_[0.0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
    n = max(2, int(d[-1] / 2.0) + 1)
    s = np.linspace(0.0, d[-1], n)
    return np.stack([np.interp(s, d, P[:, 0]), np.interp(s, d, P[:, 1])], 1), s

TR = []      # tronçons : dict(cl, P (n,2), s, h, pont (n,) bool, hw, ville)
PONTS = []
def traiter(P, s, cl, hw, sig_m, ville=False):
    h0 = bicub(H8, P[:, 0], P[:, 1], 8.0)
    sig = sig_m / 2.0
    h = ndimage.gaussian_filter1d(h0, sig, mode="nearest") if len(h0) > 3 else h0.copy()
    # extrémités : la hauteur du sol au carrefour, la même pour tous les tronçons qui s'y rejoignent
    w0 = np.exp(-s / 30.0); w1 = np.exp(-(s[-1] - s) / 30.0)
    h += (h0[0] - h[0]) * w0 + (h0[-1] - h[-1]) * w1
    # rivières traversées : ponts
    dd, kk = RTREE.query(P, distance_upper_bound=80.0)
    ok = np.isfinite(dd)
    kk = np.where(ok, kk, 0)
    wet = ok & (dd < RW[kk] + 0.8)
    side = np.where(ok, np.einsum("ij,ij->i", P - RP[kk], RN[kk]), 0.0)
    pont = np.zeros(len(P), bool)
    i = 0
    while i < len(P):
        if not wet[i]: i += 1; continue
        a = i
        while i < len(P) and wet[i]: i += 1
        b = i - 1
        a0, b0 = max(a - 3, 0), min(b + 3, len(P) - 1)
        if a0 == a or b0 == b: continue                      # au bout du tronçon : laissé tel quel
        if np.sign(side[a0]) == np.sign(side[b0]): continue  # longe la rive sans la traverser
        lvl = float(RL[kk[a:b + 1]].max())
        span = s[b] - s[a]
        cle = (2.4 if span > 14 else 1.5) if cl < 3 else 1.1
        # culées : 3 m de part et d'autre de l'eau
        ia = max(0, a - 2); ib = min(len(P) - 1, b + 2)
        # tablier d'une rive à l'autre (en pente si les rives ne sont pas à la même hauteur),
        # toujours assez haut au-dessus de l'eau
        da = max(lvl + cle, h[ia]); db = max(lvl + cle, h[ib])
        pont[ia:ib + 1] = True
        h[ia:ib + 1] = da + (db - da) * (s[ia:ib + 1] - s[ia]) / max(s[ib] - s[ia], 1e-6)
        # rampes d'accès (le remblai ne fait que monter vers le tablier)
        g = 0.09 if cl < 3 else 0.16
        h[:ia] = np.maximum(h[:ia], da - g * (s[ia] - s[:ia]))
        h[ib + 1:] = np.maximum(h[ib + 1:], db - g * (s[ib + 1:] - s[ib]))
        PONTS.append({"a": [round(P[ia, 0], 2), round(da, 2), round(P[ia, 1], 2)],
                      "b": [round(P[ib, 0], 2), round(db, 2), round(P[ib, 1], 2)],
                      "largeur": round(2 * hw + (1.2 if cl < 3 else 0.6), 2),
                      "type": "pierre" if cl == 1 or (cl == 2 and span > 12.0) else "bois",
                      "eau": round(lvl, 2), "classe": cl})

    TR.append({"cl": cl, "P": P, "s": s, "h": h, "pont": pont, "hw": hw, "ville": ville})

for ch in CHAINES:
    cl = min(aretes_cl[(min(a, d), max(a, d))] for a, d in zip(ch[:-1], ch[1:]))
    ij = np.array([(c % N16, c // N16) for c in ch], np.float64)
    P, s = lisser_ligne(ij * 16.0 - HALF)
    if s[-1] < 4.0: continue
    traiter(P, s, cl, DEMI[cl], {1: 22.0, 2: 15.0, 3: 6.0}[cl])
# rues des villes (assets/villes/*.json) : pavées, profil proche du sol (déjà adouci)
import glob
for fv in sorted(glob.glob(os.path.join(PROJ, "assets", "villes", "*.json"))):
    vj = json.load(open(fv))
    for r in vj.get("rues", []):
        Q = np.array(r["pts"], np.float64)
        d = np.r_[0.0, np.cumsum(np.hypot(*np.diff(Q, axis=0).T))]
        if d[-1] < 3.0: continue
        n = max(2, int(d[-1] / 2.0) + 1)
        sv = np.linspace(0.0, d[-1], n)
        P = np.stack([np.interp(sv, d, Q[:, 0]), np.interp(sv, d, Q[:, 1])], 1)
        traiter(P, sv, 1, float(r["hw"]), 8.0, True)
    log("ville", vj.get("nom"), ":", len(vj.get("rues", [])), "rues")

log("tronçons gardés :", len(TR), "· longueur : %.0f km" % (sum(t["s"][-1] for t in TR) / 1000.0),
    "· ponts :", len(PONTS), "(%d en pierre)" % sum(1 for p in PONTS if p["type"] == "pierre"))
for cl in (1, 2, 3):
    log("  %s : %.0f km" % (NOM_CL[cl], sum(t["s"][-1] for t in TR if t["cl"] == cl) / 1000.0))
import pickle
pickle.dump({"TR": TR, "PONTS": PONTS}, open(os.path.join(A.travail, "trace.pkl"), "wb"))

# ================================================================ 3. le monde
PX = np.concatenate([t["P"][:, 0] for t in TR]); PZ = np.concatenate([t["P"][:, 1] for t in TR])
PH = np.concatenate([t["h"] for t in TR]); PB = np.concatenate([t["pont"] for t in TR])
PC = np.concatenate([np.full(len(t["P"]), t["cl"]) for t in TR])
PW = np.concatenate([np.full(len(t["P"]), t["hw"]) for t in TR])
PT = np.concatenate([np.full(len(t["P"]), k) for k, t in enumerate(TR)])
PTREE = cKDTree(np.stack([PX, PZ], 1))
SUIV = np.r_[np.arange(1, len(PX)), 0]; PREC = np.r_[0, np.arange(len(PX) - 1)]
SUIV[PT[SUIV] != PT] = np.arange(len(PX))[PT[SUIV] != PT]
PREC[PT[PREC] != PT] = np.arange(len(PX))[PT[PREC] != PT]

def proche(X, Z, rmax):
    """point de route le plus proche : décalage vers l'axe (projeté sur le segment), distance,
    hauteur du profil, classe, pont ; inf au-delà de rmax"""
    q = np.stack([X.ravel(), Z.ravel()], 1)
    d, k = PTREE.query(q, distance_upper_bound=rmax, workers=-1)
    ok = np.isfinite(d)
    n = len(q)
    off = np.zeros((n, 2)); dist = np.full(n, np.inf); hh = np.zeros(n); cl = np.zeros(n, np.int8); pb = np.zeros(n, bool)
    global DERNIER_HW
    hwv = np.zeros(n)
    k = k[ok]; qq = q[ok]
    best_off = None; best_d = None; best_h = None
    for o in (SUIV, PREC):
        a = np.stack([PX[k], PZ[k]], 1); c = np.stack([PX[o[k]], PZ[o[k]]], 1)
        ac = c - a; L2 = np.maximum(np.einsum("ij,ij->i", ac, ac), 1e-9)
        t = np.clip(np.einsum("ij,ij->i", qq - a, ac) / L2, 0.0, 1.0)
        pr = a + ac * t[:, None]
        of = pr - qq; dd = np.hypot(of[:, 0], of[:, 1])
        h = PH[k] + (PH[o[k]] - PH[k]) * t
        if best_d is None: best_off, best_d, best_h = of, dd, h
        else:
            m = dd < best_d
            best_off[m] = of[m]; best_d[m] = dd[m]; best_h[m] = h[m]
    off[ok] = best_off; dist[ok] = best_d; hh[ok] = best_h; cl[ok] = PC[k]; pb[ok] = PB[k]
    hwv[ok] = PW[k]
    sh = X.shape
    DERNIER_HW = hwv.reshape(sh)
    return off.reshape(sh + (2,)), dist.reshape(sh), hh.reshape(sh), cl.reshape(sh), pb.reshape(sh)

def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)

# ---- relief : on aplanit sous les routes (pas dans l'eau)
X8, Z8 = grille_xz(N8, 8.0)
off8, d8, h8, c8, b8 = proche(X8, Z8, 44.0)
hw8 = DERNIER_HW.copy()
core = np.choose(np.clip(c8, 0, 3), [0.0, 4.0, 3.0, 1.0])
epaule = np.choose(np.clip(c8, 0, 3), [1.0, 14.0, 10.0, 4.0])
wmax = np.choose(np.clip(c8, 0, 3), [0.0, 1.0, 1.0, 0.85])
wgt = (1.0 - ss(hw8 + core, hw8 + core + epaule, d8)) * wmax
wgt[~np.isfinite(d8)] = 0.0
eau8 = mouille(X8, Z8, 3.0) | (H8 < 0.4) | np.kron(LAC16, np.ones((2, 2), bool))[:N8, :N8]
eau8 = ndimage.binary_dilation(eau8, iterations=1)
wgt[eau8] = 0.0
# déblais et remblais limités (pas de tranchées ni de digues géantes) ; plus près des ponts pour les rampes
lim = np.choose(np.clip(c8, 0, 3), [0.0, 6.0, 6.0, 3.0]) + 3.0 * b8
Hn = H8 + np.clip(h8 - H8, -lim, lim) * wgt
Hn = np.clip(Hn, HMIN, HMAX)
raw_n = np.round((Hn - HMIN) / HS).astype("<u2")
raw_n.tofile(os.path.join(MONDE, "relief.r16"))
dh = np.abs(Hn - H8)
log("relief : %.1f km² modifiés, déblai/remblai max %.1f m, moyen %.2f m" % ((wgt > 0.01).sum() * 64e-6, dh.max(), dh[wgt > 0.5].mean()))

# ---- carte des routes pour les shaders : décalage vers l'axe (±16 m), demi-largeur, revêtement
mat = np.where(d8 < 12.0, c8, 0).astype(np.int32)
mat[eau8 & ~b8] = np.where(mat[eau8 & ~b8] == 3, 3, 0)
# sous les ponts et à leurs bouts : 4 (pas de chaussée au sol, ni herbe ni roseaux qui traversent le tablier)
sous_pont = b8 & (d8 < hw8 + 3.0)
mat[sous_pont] = 4
ofc = off8.copy()
L = np.hypot(ofc[..., 0], ofc[..., 1])
far = ~np.isfinite(d8)
ofc[far] = 16.0
sc = np.where(L > 16.0, 16.0 / np.maximum(L, 1e-6), 1.0)
ofc *= sc[..., None]
img = np.zeros((N8, N8, 4), np.uint8)
img[..., 0] = np.clip(np.round(ofc[..., 0] / 0.125 + 127.5), 0, 255)
img[..., 1] = np.clip(np.round(ofc[..., 1] / 0.125 + 127.5), 0, 255)
img[..., 2] = np.where(np.isfinite(d8), np.clip(np.round(hw8 / 8.0 * 255.0), 0, 255), 0)
img[..., 3] = mat * 40 + 15
Image.fromarray(img, "RGBA").save(os.path.join(MONDE, "routes.png"), optimize=True)
log("routes.png :", (mat > 0).sum(), "points de chaussée")

# ---- relief rocheux : inchangé ici (le jeu l'efface au plus près des routes, d'après routes.png)
import shutil
shutil.copyfile(os.path.join(A.origine, "rugosite.u8"), os.path.join(MONDE, "rugosite.u8"))

# ---- arbres retirés du passage (même hachage que le jeu)
def hachage(ix, iz):
    ix = ix.astype(np.int64) & 0xFFFFFFFF; iz = iz.astype(np.int64) & 0xFFFFFFFF
    hh = (ix * 374761393 + iz * 668265263) & 0xFFFFFFFF
    hh = ((hh ^ (hh >> 13)) * 1274126177) & 0xFFFFFFFF
    hh = hh ^ (hh >> 16)
    return (hh & 65535).astype(np.float64) / 32767.5 - 1.0
NC, CASE = 5462, 6.0
arb = np.fromfile(os.path.join(A.origine, "arbres.u8"), np.uint8).reshape(NC, NC)
cj, ci = np.nonzero(arb)
tx = -HALF + (ci + 0.5) * CASE + hachage(ci + 1013, cj + 77) * 0.42 * CASE
tz = -HALF + (cj + 0.5) * CASE + hachage(ci - 311, cj + 2203) * 0.42 * CASE
dd, kk = PTREE.query(np.stack([tx, tz], 1), distance_upper_bound=12.0, workers=-1)
ok = np.isfinite(dd)
lim = np.zeros(len(dd)); lim[ok] = PW[kk[ok]] + np.choose(PC[kk[ok]], [0.0, 4.0, 2.9, 1.85])
ote = ok & (dd < lim)
# et les arbres qui poussaient dans le lit des rivières
dr, kr = RTREE.query(np.stack([tx, tz], 1), distance_upper_bound=60.0, workers=-1)
okr = np.isfinite(dr)
ote |= okr & (dr < np.where(okr, RW[np.where(okr, kr, 0)], 0.0) + 0.5)
arb[cj[ote], ci[ote]] = 0
arb.tofile(os.path.join(MONDE, "arbres.u8"))
log("arbres retirés :", int(ote.sum()))

# ---- carte « macro » (couleur du sol au loin) : les routes se voient d'avion
mac = np.asarray(Image.open(os.path.join(A.origine, "macro.png")).convert("RGB"), np.float32)
nm = mac.shape[0]
cm = (np.arange(nm) + 0.5) * (WORLD / nm) - HALF
XM, ZM = np.meshgrid(cm, cm)
_, dm, _, cmc, pbm = proche(XM, ZM, 30.0)
hwm = DERNIER_HW.copy()
pix = WORLD / nm
cov = np.clip((2.0 * hwm + 1.0) / pix, 0.0, 0.6) * (1.0 - ss(hwm * 0.5, hwm + pix * 0.7, dm))
cov[~np.isfinite(dm)] = 0.0
coul = np.zeros(mac.shape, np.float32)
coul[cmc == 1] = (150, 140, 124); coul[cmc == 2] = (138, 116, 86); coul[cmc == 3] = (126, 108, 84)
mac = mac * (1.0 - cov[..., None]) + coul * cov[..., None]
Image.fromarray(np.clip(mac, 0, 255).astype(np.uint8)).save(os.path.join(MONDE, "macro.png"), optimize=True)

# ---- ponts et tracés (bouts des ponts posés sur le sol aplani)
for p in PONTS:
    for e in ("a", "b"):
        g = float(bicub(Hn, [p[e][0]], [p[e][2]], 8.0)[0])
        p[e][1] = round(max(p[e][1] if p[e][1] > g + 0.05 and p[e][1] - g < 0.6 else g, p["eau"] + 0.9), 2)
json.dump({"ponts": PONTS}, open(os.path.join(MONDE, "ponts.json"), "w"), ensure_ascii=False, indent=0)
def simplifier(P, tol):
    if len(P) < 3: return P
    a, c = P[0], P[-1]; ac = c - a; L = np.hypot(*ac)
    if L < 1e-9: d = np.hypot(*(P - a).T)
    else: d = np.abs(ac[0] * (P[:, 1] - a[1]) - ac[1] * (P[:, 0] - a[0])) / L
    i = int(np.argmax(d))
    if d[i] <= tol: return np.array([a, c])
    return np.vstack([simplifier(P[:i + 1], tol)[:-1], simplifier(P[i:], tol)])
trj = []
for t in TR:
    Q = np.c_[t["P"], t["h"]]
    S = simplifier(Q[:, [0, 1]], 1.0)
    idx = [int(np.argmin(np.hypot(*(t["P"] - p).T))) for p in S]
    hg = bicub(Hn, t["P"][idx, 0], t["P"][idx, 1], 8.0)
    hg = np.where(t["pont"][idx], t["h"][idx], hg)
    e = {"classe": t["cl"], "points": [[round(float(t["P"][i, 0]), 1), round(float(y), 1), round(float(t["P"][i, 1]), 1)] for i, y in zip(idx, hg)]}
    if t.get("ville"): e["ville"] = True
    trj.append(e)
json.dump({"routes": trj}, open(os.path.join(MONDE, "routes.json"), "w"), ensure_ascii=False, separators=(",", ":"))
# hauteur des lieux après aplanissement
for l in lj["lieux"]:
    l.pop("cell", None); l.pop("ile", None)
    l["y"] = round(float(bicub(Hn, [l["x"]], [l["z"]], 8.0)[0]), 1)
json.dump(lj, open(os.path.join(MONDE, "lieux.json"), "w"), ensure_ascii=False, indent=1)

# ---- carte du jeu (M) : les routes sous les noms
fond = Image.open(os.path.join(A.monde, "carte.png")).convert("RGB")
noms = Image.open(os.path.join(A.monde, "carte_noms.png")).convert("RGB")
K = 2
big = fond.resize((fond.width * K, fond.height * K), Image.BICUBIC)
dr = ImageDraw.Draw(big)
sm = big.width / WORLD
for cl, col, w in ((3, (92, 80, 62), 2), (2, (128, 84, 40), 3), (1, (120, 28, 22), 5)):
    for t in TR:
        if t["cl"] != cl or t.get("ville"): continue
        P = (t["P"] + HALF) * sm
        pts = [tuple(p) for p in P[::3]] + [tuple(P[-1])]
        if cl == 1: dr.line(pts, fill=(236, 214, 170), width=w + 3, joint="curve")
        if cl == 3:
            # pointillés
            for i in range(0, len(pts) - 1, 4): dr.line(pts[i:i + 3], fill=col, width=w)
        else: dr.line(pts, fill=col, width=w, joint="curve")
for t in TR:
    if t.get("ville"):
        P = (t["P"] + HALF) * sm
        dr.line([tuple(p) for p in P[::2]] + [tuple(P[-1])], fill=(70, 62, 56), width=1)
for p in PONTS:
    a = ((p["a"][0] + HALF) * sm, (p["a"][2] + HALF) * sm); c = ((p["b"][0] + HALF) * sm, (p["b"][2] + HALF) * sm)
    dr.line([a, c], fill=(30, 24, 20), width=6)
carte = big.resize(fond.size, Image.LANCZOS)
fa = np.asarray(fond, np.int16); na = np.asarray(noms, np.int16)
masque = (np.abs(na - fa).sum(2) > 24)
masque = ndimage.binary_dilation(masque, iterations=1)
ca = np.asarray(carte).copy(); ca[masque] = np.asarray(noms)[masque]
Image.fromarray(ca).save(os.path.join(PROJ, "assets", "ui", "carte.jpg"), quality=92)
log("fini")
