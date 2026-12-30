"""Lieux remarquables et donjons du royaume de Fiora (étape 10 de la Refonte).

Écrit assets/sites/sites.json : chaque site (ruines, manoir, tours, cimetière des dragons, cube de Tartare,
sanctuaire, tombe…) avec sa position, son orientation (sa façade regarde le chemin qui y mène), sa taille,
et les donjons dont il garde l'entrée. Retire les arbres sous les sites (assets/monde/arbres.u8).
À lancer après routes.py :  python3 tools/sites/sites.py
"""
import argparse, json, math, os, zlib
import numpy as np
from scipy import ndimage

ap = argparse.ArgumentParser()
ap.add_argument("--projet", default=os.path.join(os.path.dirname(__file__), "..", ".."))
A = ap.parse_args()
MONDE = os.path.join(A.projet, "assets", "monde")
N, HALF = 4097, 16384.0
rj = json.load(open(os.path.join(MONDE, "relief.json")))
HS = (rj["hmax"] - rj["hmin"]) / 65535.0
H = rj["hmin"] + np.fromfile(os.path.join(MONDE, "relief.r16"), "<u2").reshape(N, N).astype(np.float64) * HS
GZ, GX = np.gradient(H, 8.0)
PENTE = np.hypot(GX, GZ)
def _ij(x, z): return [[(z + HALF) / 8.0], [(x + HALF) / 8.0]]
def sol(x, z): return float(ndimage.map_coordinates(H, _ij(x, z), order=1)[0])
def pente(x, z): return float(ndimage.map_coordinates(PENTE, _ij(x, z), order=1)[0])
LIEUX = {l["id"]: l for l in json.load(open(os.path.join(MONDE, "lieux.json")))["lieux"]}
ROUTES = json.load(open(os.path.join(MONDE, "routes.json")))["routes"]
RPTS = np.array([[p[0], p[2]] for rt in ROUTES if not rt.get("ville") for p in rt["points"]])

def vers_chemin(x, z):
    """direction (unitaire) du site vers le chemin le plus proche"""
    d = np.hypot(RPTS[:, 0] - x, RPTS[:, 1] - z)
    k = int(np.argmin(d))
    v = RPTS[k] - np.array([x, z])
    L = float(np.hypot(*v))
    return (v / L if L > 1 else np.array([0.0, -1.0])), float(d[k])

def angle_face(dvec):
    # villes.gd : t = (cos a, sin a), n = (-sin a, cos a) ; la façade est du côté -n, vers le chemin
    return round(math.atan2(float(dvec[0]), -float(dvec[1])), 4)

def pres_de(lid, dmin, dmax, cherche="plat"):
    """un endroit à dmin..dmax du lieu : le plus plat (temple) ou un flanc de colline (grotte)"""
    l = LIEUX[lid]; best = None
    for r in np.arange(dmin, dmax + 1, 20.0):
        for k in range(24):
            a = k * 2 * math.pi / 24
            x = l["x"] + math.cos(a) * r; z = l["z"] + math.sin(a) * r
            h = sol(x, z); p = pente(x, z)
            if h < 3.0: continue
            if any(math.hypot(x - o["x"], z - o["z"]) < 150 for o in LIEUX.values() if o["id"] != lid and o["t"] != "site"): continue
            s = p if cherche == "plat" else abs(p - 0.4) + (0.0 if p < 0.55 else 5.0)
            if best is None or s < best[0]: best = (s, x, z)
    return best[1], best[2]

def graine(s): return zlib.crc32(s.encode()) & 0x7FFFFFFF

SITES = []
def site(id_, typ, x, z, R, nom, **kw):
    dv, dist = vers_chemin(x, z)
    e = {"id": id_, "type": typ, "nom": nom, "x": round(x, 2), "z": round(z, 2), "y": round(sol(x, z), 2),
         "angle": angle_face(dv), "R": R, "graine": graine(id_)}
    e.update(kw); SITES.append(e)
    return e

L = LIEUX
site("oakruines", "ruine_guilde", L["oakruines"]["x"], L["oakruines"]["z"], 40, "Ancienne guilde d'Oaklen",
     donjon={"id": "caveau", "nom": "Caveau de l'ancienne guilde", "theme": "crypte", "salles": 5})
site("refuge", "refuge", L["refuge"]["x"], L["refuge"]["z"], 20, "Refuge du mont Hakoré")
site("manoir", "manoir", L["manoir"]["x"], L["manoir"]["z"], 58, "Manoir abandonné",
     donjon={"id": "manoir", "nom": "Manoir abandonné", "theme": "manoir", "salles": 8})
site("ruines", "ruines", L["ruines"]["x"], L["ruines"]["z"], 45, "Ruines du sud")
site("nirvanis", "nirvanis", L["nirvanis"]["x"], L["nirvanis"]["z"], 150, "Cité de Nirvanis",
     donjon={"id": "nirvanis", "nom": "Cité de Nirvanis", "theme": "nirvanis", "salles": 10})
site("dragons", "dragons", L["dragons"]["x"], L["dragons"]["z"], 120, "Cimetière des Dragons")
site("tour", "tour_paradis", L["tour"]["x"], L["tour"]["z"], 60, "Tour du Paradis",
     donjon={"id": "paradis", "nom": "Tour du Paradis", "theme": "tour", "salles": 9})
site("tombe", "tombe", L["tombe"]["x"], L["tombe"]["z"], 26, "Tombe du premier maître")
site("corbeau", "tour_corbeau", L["corbeau"]["x"], L["corbeau"]["z"], 46, "Tour de la Queue du Corbeau",
     donjon={"id": "corbeau", "nom": "Tour de la Queue du Corbeau", "theme": "corbeau", "salles": 6})
site("tartare", "cube", L["tartare"]["x"], L["tartare"]["z"], 100, "Cube de Tartare",
     donjon={"id": "tartare", "nom": "Cube de Tartare", "theme": "cube", "salles": 10})
site("aurores", "sanctuaire", L["aurores"]["x"], L["aurores"]["z"], 36, "Sanctuaire des Aurores",
     donjon={"id": "abysses", "nom": "Abysses de Cristal", "theme": "cristal", "salles": 10})
x, z = pres_de("galuna", 170, 300, "plat")
site("lune", "temple_lune", x, z, 46, "Temple de la Lune",
     donjon={"id": "lune", "nom": "Temple de la Lune", "theme": "lune", "salles": 8})
x, z = pres_de("camptenro", 160, 320, "pente")
e = site("tenrya", "grotte", x, z, 26, "Grande grotte de Tenrya",
         donjon={"id": "tenrya", "nom": "Grande grotte de Tenrya", "theme": "grotte", "salles": 9})
# l'entrée de la grotte regarde vers le bas de la pente
gx = float(ndimage.map_coordinates(GX, _ij(e["x"], e["z"]), order=1)[0]); gz = float(ndimage.map_coordinates(GZ, _ij(e["x"], e["z"]), order=1)[0])
if math.hypot(gx, gz) > 0.05: e["angle"] = angle_face(-np.array([gx, gz]) / math.hypot(gx, gz))

os.makedirs(os.path.join(A.projet, "assets", "sites"), exist_ok=True)
json.dump({"sites": SITES}, open(os.path.join(A.projet, "assets", "sites", "sites.json"), "w"), ensure_ascii=False, indent=1)

# ---------------------------------------------------------------- pas d'arbres sur les sites
NC, CASE = 5462, 6.0
arb = np.fromfile(os.path.join(MONDE, "arbres.u8"), np.uint8).reshape(NC, NC)
retires = 0
for s in SITES:
    R = s["R"] + 6.0
    i0 = int((s["x"] - R + HALF) / CASE); i1 = int((s["x"] + R + HALF) / CASE) + 1
    j0 = int((s["z"] - R + HALF) / CASE); j1 = int((s["z"] + R + HALF) / CASE) + 1
    ii, jj = np.meshgrid(np.arange(i0, i1), np.arange(j0, j1))
    cx = -HALF + (ii + 0.5) * CASE; cz = -HALF + (jj + 0.5) * CASE
    m = np.hypot(cx - s["x"], cz - s["z"]) < R
    sub = arb[j0:j1, i0:i1]
    retires += int(np.count_nonzero(sub[m])); sub[m] = 0
arb.tofile(os.path.join(MONDE, "arbres.u8"))
# ---------------------------------------------------------------- ni sous-bois ni champs sur les sites : une prairie
from PIL import Image
NG = 2049
c16 = -HALF + np.arange(NG) * 16.0
gx16, gz16 = np.meshgrid(c16, c16)
masque = np.zeros((NG, NG), np.float32)
for s in SITES:
    R = s["R"] + 10.0
    d = np.hypot(gx16 - s["x"], gz16 - s["z"])
    masque = np.maximum(masque, np.clip((R + 24.0 - d) / 24.0, 0.0, 1.0))
for f in ("ctl1.png", "ctl2.png"):
    im = np.asarray(Image.open(os.path.join(MONDE, f)).convert("RGBA")).astype(np.float32)
    im[..., 0] *= 1.0 - masque[:im.shape[0], :im.shape[1]]
    Image.fromarray(np.clip(np.round(im), 0, 255).astype(np.uint8), "RGBA").save(os.path.join(MONDE, f), optimize=True)
for s in SITES:
    print("%-30s %-13s (%7.0f, %7.0f)  sol %6.1f m  pente %.2f  %s" % (s["nom"], s["type"], s["x"], s["z"], s["y"], pente(s["x"], s["z"]),
          ("donjon : " + s["donjon"]["nom"]) if "donjon" in s else ""))
print("arbres retirés :", retires)
