#!/usr/bin/env python3
"""Magnélia : plan de la ville (rues, places, quais, parcelles, maisons et grands bâtiments).

La ville suit la rivière : des rues parallèles au fil de l'eau (la première est le quai), des rues qui
montent à travers, tous les 60 m environ ; une ville haute au nord, un quartier plus petit au sud,
deux ponts. Les îlots sont bordés de maisons mitoyennes (cour ou jardin au milieu).
Grands bâtiments : place du Marché (fontaine, étals), hôtel de ville, cathédrale Kardéa, maison de
la guilde Drakaina Tail (au bord de l'eau, à l'est), parc de la Porte Sud et son arbre géant.

Écrit assets/villes/magnelia.json, et adoucit le relief de la ville (relief.r16, rugosite.u8 et
arbres.u8 du dossier --sortie, à donner ensuite à routes.py comme --origine).
usage : magnelia.py --entree /tmp/orig2 --sortie /tmp/orig3
"""
import argparse, json, math, os, shutil, struct
import numpy as np
from scipy import ndimage

ap = argparse.ArgumentParser()
ap.add_argument("--projet", default=os.path.join(os.path.dirname(__file__), "..", ".."))
ap.add_argument("--entree", default="/tmp/orig2")
ap.add_argument("--sortie", default="/tmp/orig3")
A = ap.parse_args()
PROJ = os.path.abspath(A.projet)
MONDE = os.path.join(PROJ, "assets", "monde")
os.makedirs(A.sortie, exist_ok=True)
rng = np.random.default_rng(1207)

N, HALF = 4097, 16384.0
rj = json.load(open(os.path.join(MONDE, "relief.json")))
HS = (rj["hmax"] - rj["hmin"]) / 65535.0
H = rj["hmin"] + np.fromfile(os.path.join(A.entree, "relief.r16"), "<u2").reshape(N, N).astype(np.float64) * HS

def sol(x, z):
    return ndimage.map_coordinates(H, [(np.asarray(z) + HALF) / 8.0, (np.asarray(x) + HALF) / 8.0], order=1, mode="nearest")

# ---------------------------------------------------------------- la rivière, axe de la ville
b = open(os.path.join(MONDE, "eaux.bin"), "rb").read()
nl, nr = struct.unpack("<II", b[4:12]); o = 12
for k in range(nl):
    lvl, cnt = struct.unpack("<fI", b[o:o + 8]); o += 8 + cnt * 4
RIV = []
for k in range(nr):
    n, = struct.unpack("<I", b[o:o + 4]); o += 4
    RIV.append(np.frombuffer(b, "<f4", n * 6, o).reshape(n, 6).astype(np.float64)); o += n * 24
lieu = [l for l in json.load(open(os.path.join(MONDE, "lieux.json")))["lieux"] if l["id"] == "magnolia"][0]
best = min(((np.min(np.hypot(r[:, 0] - lieu["x"], r[:, 1] - lieu["z"])), k) for k, r in enumerate(RIV)))
riv = RIV[best[1]]
# axe lissé (les rues ne suivent pas chaque méandre), un point tous les 2 m
P = riv[:, :2]
d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
S = np.arange(0, d[-1], 2.0)
AX = np.stack([np.interp(S, d, P[:, 0]), np.interp(S, d, P[:, 1])], 1)
AX = ndimage.gaussian_filter1d(AX, 30.0, axis=0, mode="nearest")
LVL = ndimage.gaussian_filter1d(np.interp(S, d, riv[:, 2]), 10.0, mode="nearest")
HWR = ndimage.gaussian_filter1d(np.interp(S, d, np.maximum(riv[:, 4], riv[:, 5])), 10.0, mode="nearest")
T = np.gradient(AX, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
NRM = np.stack([-T[:, 1], T[:, 0]], 1)
i0 = int(np.argmin(np.hypot(AX[:, 0] - lieu["x"], AX[:, 1] - lieu["z"])))
if NRM[i0, 1] > 0: NRM = -NRM            # d > 0 : vers le nord (rive de la ville haute)
S0 = S[i0]
RW = float(HWR[i0])                        # demi-largeur de l'eau au centre
print("rivière %d : demi-largeur %.1f m, niveau %.1f m" % (best[1], RW, LVL[i0]))

def monde(s, dd):
    """coordonnées de la ville (le long de la rivière, distance au fil de l'eau) → monde (x, z)"""
    s = np.asarray(s, float) + S0; dd = np.asarray(dd, float)
    x = np.interp(s, S, AX[:, 0]) + np.interp(s, S, NRM[:, 0]) * dd
    z = np.interp(s, S, AX[:, 1]) + np.interp(s, S, NRM[:, 1]) * dd
    return x, z

def rep_local(s):
    """axes locaux au point s : le long de la rivière, vers le nord"""
    s = s + S0
    t = np.array([np.interp(s, S, T[:, 0]), np.interp(s, S, T[:, 1])])
    n = np.array([np.interp(s, S, NRM[:, 0]), np.interp(s, S, NRM[:, 1])])
    return t / np.linalg.norm(t), n / np.linalg.norm(n)

# ---------------------------------------------------------------- les rues
QUAI_MUR = RW + 1.0           # mur du quai (le long de l'eau)
QUAI = QUAI_MUR + 5.0         # axe de la rue du quai
LN, DN = 430.0, 330.0         # ville haute : demi-longueur le long de l'eau, profondeur
SA, SB, DS = -190.0, 230.0, 210.0  # quartier sud

def dedans_nord(s, dd):
    return ((s / LN) ** 2 + ((dd - QUAI) / DN) ** 2) <= 1.0 and dd >= QUAI - 0.1
def dedans_sud(s, dd):
    c = (SA + SB) * 0.5; a = (SB - SA) * 0.5
    return (((s - c) / a) ** 2 + ((-dd - QUAI) / DS) ** 2) <= 1.0 and -dd >= QUAI - 0.1

# rues parallèles à l'eau (d constant) et rues en travers (s constant), un peu irrégulières
d_nord = [QUAI] + [QUAI + 52.0 * k + rng.uniform(-5, 5) for k in range(1, 7)]
d_sud = [-QUAI] + [-(QUAI + 50.0 * k + rng.uniform(-5, 5)) for k in range(1, 5)]
s_tr = [64.0 * k + rng.uniform(-6, 6) for k in range(-7, 8)]
s_tr[7] = 0.0 + 32.0          # la rue qui monte du centre longe la place

RUES = []                     # {"hw", "pts": [[x, z], ...]}
def ajoute_rue(ss, dd, hw, mini=12.0):
    ss = np.asarray(ss); dd = np.asarray(dd)
    if len(ss) < 2: return
    x, z = monde(ss, dd)
    L = np.sum(np.hypot(np.diff(x), np.diff(z)))
    if L < mini: return
    RUES.append({"hw": hw, "pts": [[round(float(a), 2), round(float(c), 2)] for a, c in zip(x, z)]})

def troncons(vals, ok):
    """morceaux consécutifs où ok est vrai"""
    out, cur = [], []
    for v, k in zip(vals, ok):
        if k: cur.append(v)
        elif cur: out.append(cur); cur = []
    if cur: out.append(cur)
    return out

ss = np.arange(-LN - 10, LN + 10, 4.0)
for j, dd in enumerate(d_nord):
    ok = [dedans_nord(s, dd) for s in ss]
    for part in troncons(ss, ok): ajoute_rue(part, [dd] * len(part), 3.0 if j == 0 else (2.4 if j in (1, 3) else 2.0))
ss = np.arange(SA - 10, SB + 10, 4.0)
for j, dd in enumerate(d_sud):
    ok = [dedans_sud(s, dd) for s in ss]
    for part in troncons(ss, ok): ajoute_rue(part, [dd] * len(part), 3.0 if j == 0 else 2.0)
# rues en travers ; deux traversent la rivière (ponts)
PONTS_S = [s_tr[6], s_tr[9]]
for s in s_tr:
    dd = np.arange(QUAI, QUAI + DN + 4, 4.0)
    ok = [dedans_nord(s, v) for v in dd]
    for part in troncons(dd, ok): ajoute_rue([s] * len(part), part, 2.4 if abs(s) < 70 else 2.0)
    dd = np.arange(-QUAI, -(QUAI + DS + 4), -4.0)
    ok = [dedans_sud(s, v) for v in dd]
    for part in troncons(dd, ok): ajoute_rue([s] * len(part), part, 2.0)
for s in PONTS_S:
    dd = np.arange(-QUAI, QUAI + 0.1, 3.0)
    ajoute_rue([s] * len(dd), dd, 2.6)

# ---------------------------------------------------------------- îlots et grands bâtiments
dn = sorted(d_nord); dsud = sorted(d_sud)
ILOTS = []
for a, c in zip(s_tr[:-1], s_tr[1:]):
    for lo, hi in zip(dn[:-1], dn[1:]):
        if all(dedans_nord(s, v) for s in (a, c) for v in (lo, hi)): ILOTS.append((a, c, lo, hi, "n"))
    for lo, hi in zip(dsud[:-1], dsud[1:]):
        if all(dedans_sud(s, v) for s in (a, c) for v in (lo, hi)): ILOTS.append((a, c, lo, hi, "s"))
print("îlots :", len(ILOTS))

def ilot_proche(s, dd):
    return min(ILOTS, key=lambda q: abs((q[0] + q[1]) / 2 - s) + abs((q[2] + q[3]) / 2 - dd))

BAT = []      # bâtiments
PLACES = []   # places pavées : polygones (x, z)
SPECIAL = set()
def reserve(q, role):
    SPECIAL.add(q); return q

def rect_monde(s0, s1, d0, d1):
    """rectangle (s, d) → centre, largeur (le long de s), profondeur (le long de d), angle, dans le monde"""
    sc = (s0 + s1) / 2; dc = (d0 + d1) / 2
    x, z = monde(sc, dc)
    t, n = rep_local(sc)
    ang = math.atan2(t[1], t[0])
    return [round(float(x), 2), round(float(z), 2)], round(s1 - s0, 2), round(d1 - d0, 2), round(ang, 4)

# place du Marché : l'îlot au-dessus du quai, au centre
q_place = reserve(ilot_proche(0.0, dn[1] + 20), "place")
q_hdv = reserve(ilot_proche(0.0, dn[2] + 20), "hotel")
q_cath = reserve(ilot_proche(-150.0, dn[1] + 40), "cathedrale")
q_cath2 = ilot_proche(-150.0, dn[2] + 30)
if q_cath2[2] == q_cath[3]: SPECIAL.add(q_cath2)
q_guilde = reserve(ilot_proche(330.0, dn[0] + 20), "guilde")
q_parc = [q for q in ILOTS if q[4] == "s" and q[0] < 40 and q[1] > -110 and q[2] > dsud[-3] - 1]
for q in q_parc: SPECIAL.add(q)

def place_pavee(q, marge=0.0):
    a, c, lo, hi, _ = q
    PLACES.append({"s": [a, c], "d": [lo, hi]})
    # pavés : des axes serrés qui couvrent l'îlot
    for dd in np.arange(lo + 2.0, hi - 1.0, 4.0):
        ss = np.arange(a, c + 0.1, 4.0)
        ajoute_rue(ss, [dd] * len(ss), 2.6, mini=4.0)

place_pavee(q_place)
a, c, lo, hi, _ = q_place
cen, w, dpt, ang = rect_monde(a, c, lo, hi)
BAT.append({"type": "fontaine", "c": cen, "angle": ang})
# étals du marché, en deux rangées
for row in (0.28, 0.72):
    for k in range(5):
        s = a + (c - a) * (0.18 + 0.16 * k); dd = lo + (hi - lo) * row
        if abs(row - 0.5) < 0.3 and abs(k - 2) < 1: continue
        cc, _, _, an = rect_monde(s - 1.6, s + 1.6, dd - 1.3, dd + 1.3)
        BAT.append({"type": "etal", "c": cc, "l": 3.2, "p": 2.6, "angle": an, "toile": int(rng.integers(0, 4))})
# hôtel de ville : sur le côté nord de la place (dans l'îlot au-dessus), façade vers la place
a, c, lo, hi, _ = q_hdv
cen, w, dpt, ang = rect_monde((a + c) / 2 - 17, (a + c) / 2 + 17, lo + 2.6, lo + 2.6 + 20)
BAT.append({"type": "hotel_de_ville", "c": cen, "l": 34.0, "p": 20.0, "angle": ang, "face": -1})
# cathédrale Kardéa : nef le long de la pente, parvis devant (côté rivière)
a, c, lo, hi, _ = q_cath
hi2 = q_cath2[3] if q_cath2 in SPECIAL and q_cath2 is not q_cath else hi
place_pavee((a, c, lo, lo + 22, "n"))
cen, w, dpt, ang = rect_monde((a + c) / 2 - 14, (a + c) / 2 + 14, lo + 24, min(hi2 - 4, lo + 24 + 74))
BAT.append({"type": "cathedrale", "c": cen, "l": 28.0, "p": round(float(min(hi2 - 4, lo + 24 + 74) - (lo + 24)), 1), "angle": ang})
# maison de la guilde : face à la rivière, sa place devant
a, c, lo, hi, _ = q_guilde
place_pavee((a, c, lo, lo + 18, "n"))
cen, w, dpt, ang = rect_monde((a + c) / 2 - 21, (a + c) / 2 + 21, lo + 20, lo + 20 + 28)
BAT.append({"type": "guilde", "c": cen, "l": 42.0, "p": 28.0, "angle": ang})
# parc de la Porte Sud : allées, pelouse, grands arbres, l'arbre géant au milieu
PARC = {"s": [min(q[0] for q in q_parc), max(q[1] for q in q_parc)], "d": [min(q[2] for q in q_parc), max(q[3] for q in q_parc)]} if q_parc else None
ARBRES = []
if PARC:
    sc = (PARC["s"][0] + PARC["s"][1]) / 2; dc = (PARC["d"][0] + PARC["d"][1]) / 2
    x, z = monde(sc, dc)
    ARBRES.append({"c": [round(float(x), 2), round(float(z), 2)], "v": 0, "echelle": 2.7, "geant": True})
    for k in range(14):
        s = rng.uniform(PARC["s"][0] + 8, PARC["s"][1] - 8); dd = rng.uniform(PARC["d"][0] + 8, PARC["d"][1] - 8)
        if math.hypot(s - sc, dd - dc) < 34: continue
        if abs(s - sc - 6) < 14 and dd > dc: continue
        x, z = monde(s, dd)
        ARBRES.append({"c": [round(float(x), 2), round(float(z), 2)], "v": int(rng.choice([0, 1, 2, 3, 4, 5])), "echelle": round(float(rng.uniform(0.8, 1.1)), 2)})
    # allées en croix et en anneau
    ss = np.arange(PARC["s"][0], PARC["s"][1] + 0.1, 3.0); ajoute_rue(ss, [dc] * len(ss), 1.4, mini=4)
    dd = np.arange(PARC["d"][0], PARC["d"][1] + 0.1, 3.0); ajoute_rue([sc] * len(dd), dd, 1.4, mini=4)
    ang = np.linspace(0, 2 * math.pi, 90)
    ajoute_rue(sc + np.cos(ang) * 30, dc + np.sin(ang) * 26, 1.3, mini=4)

# ---------------------------------------------------------------- maisons tout autour des îlots
# occupation au mètre près (dans le repère de la ville)
OCC = {}
def libre(s0, s1, d0, d1):
    for s in range(int(math.ceil(s0 + 0.3)), int(math.floor(s1 - 0.3)) + 1):
        for dd in range(int(math.ceil(d0 + 0.3)), int(math.floor(d1 - 0.3)) + 1):
            if (s, dd) in OCC: return False
    return True
def occupe(s0, s1, d0, d1):
    for s in range(int(math.ceil(s0 + 0.3)), int(math.floor(s1 - 0.3)) + 1):
        for dd in range(int(math.ceil(d0 + 0.3)), int(math.floor(d1 - 0.3)) + 1): OCC[(s, dd)] = 1
# les routes du royaume qui traversent la ville : pas de maison dessus
from scipy.spatial import cKDTree as _KD
_tr = _KD(AX)
for rt in json.load(open(os.path.join(MONDE, "routes.json")))["routes"]:
    if rt.get("ville"): continue          # les rues de la ville elle-même
    pts = np.array([[p[0], p[2]] for p in rt["points"]])
    if np.min(np.hypot(pts[:, 0] - lieu["x"], pts[:, 1] - lieu["z"])) > 900: continue
    dd0 = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]
    ssm = np.arange(0, dd0[-1], 1.0)
    q = np.stack([np.interp(ssm, dd0, pts[:, 0]), np.interp(ssm, dd0, pts[:, 1])], 1)
    _, kk = _tr.query(q)
    sv = S[kk] - S0; dv = np.einsum("ij,ij->i", q - AX[kk], NRM[kk])
    hwr = {1: 3.0, 2: 2.1, 3: 0.75}[rt["classe"]] + 1.5
    for s_, d_ in zip(sv, dv):
        for a_ in range(int(s_ - hwr), int(s_ + hwr) + 1):
            for b_ in range(int(d_ - hwr), int(d_ + hwr) + 1): OCC[(a_, b_)] = 1

def hw_rue_d(dd):
    return 3.0 if abs(abs(dd) - QUAI) < 1 else 2.4
def maison(s0, s1, d0, d1, face, centre_dist):
    """une maison : rectangle (s, d) ; face = côté de la rue (0 : d0, 1 : d1, 2 : s0, 3 : s1)"""
    if s1 - s0 < 4.5 or d1 - d0 < 4.5 or not libre(s0, s1, d0, d1): return
    cen, w, dpt, ang = rect_monde(s0, s1, d0, d1)
    x, z = cen
    # pente sous la maison
    xs, zs = monde([s0, s1, s0, s1], [d0, d0, d1, d1])
    g = sol(xs, zs)
    if g.max() - g.min() > 0.32 * max(w, dpt): return
    occupe(s0, s1, d0, d1)
    f = 1.0 - min(centre_dist / 420.0, 1.0)
    etages = int(np.clip(round(1.4 + 2.4 * f + rng.normal(0, 0.55)), 1, 4))
    BAT.append({"type": "maison", "c": cen, "l": w, "p": dpt, "angle": ang, "face": face,
                "etages": etages,
                "rdc": int(rng.random() < 0.55 + 0.3 * f),                 # rez-de-chaussée en pierre
                "colombage": int(rng.random() < 0.45),
                "crepi": int(rng.integers(0, 6)),
                "toit": int(rng.integers(0, 4)),
                "pignon": int(rng.random() < 0.35),                        # pignon sur rue
                "pente": round(float(rng.uniform(0.75, 1.15)), 2),
                "volets": int(rng.integers(0, 5)),
                "cheminee": int(rng.random() < 0.8),
                "graine": int(rng.integers(0, 1 << 20))})

for q in ILOTS:
    if q in SPECIAL: continue
    a, c, lo, hi, cote = q
    # bord intérieur des rues (et des quais)
    m = 0.7
    s0 = a + 2.4 + m; s1 = c - 2.4 - m
    d0 = lo + hw_rue_d(lo) + m; d1 = hi - hw_rue_d(hi) - m
    if s1 - s0 < 10 or d1 - d0 < 10: continue
    mid = (a + c) / 2
    cd = math.hypot(mid, (lo + hi) / 2 - QUAI)
    prof = lambda: float(rng.uniform(9.0, 12.5)) if cd < 250 else float(rng.uniform(8.0, 11.0))
    larg = lambda: float(rng.uniform(5.8, 9.5)) if cd < 250 else float(rng.uniform(8.0, 12.0))
    # rangées du bas et du haut (sur toute la longueur)
    p_bas = min(prof(), (d1 - d0) / 2 - 1); p_haut = min(prof(), (d1 - d0) / 2 - 1)
    for (dA, dB, face) in ((d0, d0 + p_bas, 0 if cote == "n" else 1), (d1 - p_haut, d1, 1 if cote == "n" else 0)):
        s = s0
        while s < s1 - 4.5:
            w = min(larg(), s1 - s)
            if s1 - (s + w) < 4.5: w = s1 - s
            if rng.random() < 0.07 and cd > 120: s += w; continue    # un jardin, une ruelle
            maison(s, s + w, dA, dB, face, cd)
            s += w
    # côtés (entre les deux rangées)
    for (sA, face) in ((s0, 2), (s1, 3)):
        dd = d0 + p_bas
        while dd < d1 - p_haut - 4.5:
            w = min(larg(), d1 - p_haut - dd)
            if d1 - p_haut - (dd + w) < 4.5: w = d1 - p_haut - dd
            pp = min(prof(), (s1 - s0) / 2 - 1)
            if face == 2: maison(sA, sA + pp, dd, dd + w, 2, cd)
            else: maison(sA - pp, sA, dd, dd + w, 3, cd)
            dd += w
print("maisons :", sum(1 for b in BAT if b["type"] == "maison"))

# ---------------------------------------------------------------- quais (murs le long de l'eau)
QUAIS = []
for sg, (sa, sb) in ((1, (-LN, LN)), (-1, (SA, SB))):
    ss = np.arange(sa, sb + 0.1, 4.0)
    if sg > 0: ss = ss[[dedans_nord(s, QUAI) for s in ss]]
    else: ss = ss[[dedans_sud(s, -QUAI) for s in ss]]
    for part in troncons(list(ss), [True] * len(ss)):
        # coupé là où les ponts traversent
        segs, cur = [], []
        for s in part:
            if min(abs(s - p) for p in PONTS_S) < 6.0:
                if cur: segs.append(cur); cur = []
            else: cur.append(s)
        if cur: segs.append(cur)
        for sgm in segs:
            if len(sgm) < 2: continue
            x, z = monde(sgm, [sg * QUAI_MUR] * len(sgm))
            lv = np.interp(np.asarray(sgm) + S0, S, LVL)
            QUAIS.append({"pts": [[round(float(a), 2), round(float(c), 2), round(float(l), 2)] for a, c, l in zip(x, z, lv)], "cote": sg})

# ---------------------------------------------------------------- contour de la ville (pour le relief, les arbres)
def contour(fn, s_range, d_range, sg):
    out = []
    for s in np.linspace(*s_range, 60):
        dmax = None
        for dd in np.linspace(*d_range, 80):
            if fn(s, dd): dmax = dd if dmax is None or abs(dd) > abs(dmax) else dmax
        if dmax is not None: out.append((s, dmax))
    return out

vj = {"nom": "Magnélia", "id": "magnolia", "centre": [lieu["x"], lieu["z"]],
      "rues": RUES, "batiments": BAT, "quais": QUAIS, "arbres": ARBRES,
      "riviere": {"niveau": round(float(LVL[i0]), 2), "demi_largeur": round(RW, 2)}}
os.makedirs(os.path.join(PROJ, "assets", "villes"), exist_ok=True)
json.dump(vj, open(os.path.join(PROJ, "assets", "villes", "magnelia.json"), "w"), ensure_ascii=False, separators=(",", ":"))
print("rues :", len(RUES), "· bâtiments :", len(BAT), "· quais :", len(QUAIS), "· arbres du parc :", len(ARBRES))

# ---------------------------------------------------------------- relief de la ville adouci, rochers effacés, arbres retirés
c8 = np.arange(N) * 8.0 - HALF
X8, Z8 = np.meshgrid(c8, c8)
# distance (s, d) de chaque point proche : on passe par l'axe lissé
from scipy.spatial import cKDTree
tr = cKDTree(AX)
box = (np.abs(X8 - lieu["x"]) < 900) & (np.abs(Z8 - lieu["z"]) < 900)
q = np.stack([X8[box], Z8[box]], 1)
dd, kk = tr.query(q)
sv = S[kk] - S0
side = np.einsum("ij,ij->i", q - AX[kk], NRM[kk])
inside = np.zeros(len(q))
for i in range(len(q)):
    s, v = sv[i], side[i]
    if v >= 0: r = (s / (LN + 40)) ** 2 + (max(v - QUAI, 0) / (DN + 40)) ** 2
    else:
        cc = (SA + SB) * 0.5; aa = (SB - SA) * 0.5 + 40
        r = ((s - cc) / aa) ** 2 + (max(-v - QUAI, 0) / (DS + 40)) ** 2
    inside[i] = r
mask = np.zeros(X8.shape)
mv = np.clip((1.15 - np.sqrt(inside)) / 0.15, 0, 1)
mv[np.abs(side) < RW + 0.5] = 0.0             # pas dans l'eau
mask[box] = mv
lisse = ndimage.gaussian_filter(H, 3.0)       # 3 points = 24 m
Hn = H + (lisse - H) * mask
raw = np.clip(np.round((Hn - rj["hmin"]) / HS), 0, 65535).astype("<u2")
raw.tofile(os.path.join(A.sortie, "relief.r16"))
rug = np.fromfile(os.path.join(A.entree, "rugosite.u8"), np.uint8).reshape(2049, 2049).astype(np.float32)
m16 = mask[::2, ::2]
np.round(rug * (1.0 - np.clip(m16 * 1.5, 0, 1))).astype(np.uint8).tofile(os.path.join(A.sortie, "rugosite.u8"))
NC, CASE = 5462, 6.0
arb = np.fromfile(os.path.join(A.entree, "arbres.u8"), np.uint8).reshape(NC, NC)
ci = np.arange(NC)
cxs = -HALF + (ci + 0.5) * CASE
I0 = int((lieu["x"] - 900 + HALF) / CASE); I1 = int((lieu["x"] + 900 + HALF) / CASE)
J0 = int((lieu["z"] - 900 + HALF) / CASE); J1 = int((lieu["z"] + 900 + HALF) / CASE)
sub = arb[J0:J1, I0:I1]
gx, gz = np.meshgrid(cxs[I0:I1], cxs[J0:J1])
mk = ndimage.map_coordinates(mask, [(gz + HALF) / 8.0, (gx + HALF) / 8.0], order=1)
sub[mk > 0.05] = 0
arb[J0:J1, I0:I1] = sub
arb.tofile(os.path.join(A.sortie, "arbres.u8"))
for f in ("macro.png", "carte.jpg"):
    shutil.copyfile(os.path.join(A.entree, f), os.path.join(A.sortie, f))
# pas de forêt (sous-bois, fougères) ni de champs (blé) dans la ville : des jardins, des pelouses
from PIL import Image
m16 = np.clip(ndimage.maximum_filter(mask[::2, ::2], size=3) * 1.4, 0, 1)
for f in ("ctl1.png", "ctl2.png"):
    src = os.path.join(A.entree, f) if os.path.exists(os.path.join(A.entree, f)) else os.path.join(MONDE, f)
    im = np.asarray(Image.open(src).convert("RGBA")).astype(np.float32)
    im[..., 0] *= 1.0 - m16[:im.shape[0], :im.shape[1]]
    Image.fromarray(np.clip(np.round(im), 0, 255).astype(np.uint8), "RGBA").save(os.path.join(MONDE, f), optimize=True)
print("forêts et champs retirés de la ville (ctl1, ctl2)")
print("relief adouci sur %.2f km², arbres de la ville retirés" % ((mask > 0.5).sum() * 64e-6))

# ---------------------------------------------------------------- points de vue pour les captures
def pt(s, dd):
    x, z = monde(s, dd); return [round(float(x), 2), round(float(z), 2)]
fo = [b for b in BAT if b["type"] == "fontaine"][0]
hv = [b for b in BAT if b["type"] == "hotel_de_ville"][0]
ca = [b for b in BAT if b["type"] == "cathedrale"][0]
gu = [b for b in BAT if b["type"] == "guilde"][0]
def avant(b, dist, lat=0.0):
    a = b["angle"]; t = np.array([math.cos(a), math.sin(a)]); n = np.array([-math.sin(a), math.cos(a)])
    c = np.array(b["c"]); f = c - n * (b["p"] / 2 + dist) + t * lat
    return [round(float(f[0]), 2), round(float(f[1]), 2)]
F = np.array(fo["c"]); TH = np.array(hv["c"])
cam_place = F + (F - TH) / np.linalg.norm(F - TH) * 24.0
VUES = {
    "ville_vue": pt(160, -260) + [70.0] + pt(-20, 120) + [0.0],
    "ville_rue": pt(110, d_nord[2]) + [1.7] + pt(40, d_nord[2]) + [2.5],
    "ville_place": [round(float(cam_place[0]), 2), round(float(cam_place[1]), 2), 1.8, TH[0], TH[1], 7.0],
    "ville_cathedrale": avant(ca, 21.0, -17.0) + [1.7] + avant(ca, -3.0) + [17.0],
    "ville_guilde": pt((PONTS_S[0] + PONTS_S[1]) * 0.5 + 330 - 60, -31.0) + [2.0] + gu["c"] + [9.0],
    "ville_quais": pt(140, QUAI - 1.5) + [1.8] + pt(-30, 8.0) + [3.0],
    "ville_parc": pt((PARC["s"][0] + PARC["s"][1]) / 2 + 6, PARC["d"][1] - 3) + [1.8] + ARBRES[0]["c"] + [14.0],
}
vj["vues"] = VUES
json.dump(vj, open(os.path.join(PROJ, "assets", "villes", "magnelia.json"), "w"), ensure_ascii=False, separators=(",", ":"))
print("vues :", list(VUES))
