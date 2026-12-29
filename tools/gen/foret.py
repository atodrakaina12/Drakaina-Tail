#!/usr/bin/env python3
"""Carte des arbres de Fiora : une case de 6 m sur toute la carte (5462 x 5462 cases),
un octet par case : 0 = pas d'arbre, sinon 1 + ((espèce * 4 + variante) * 7 + taille).

Le jeu lit la même carte sur le processeur (arbres proches, en vrais maillages, et troncs
solides) et sur la carte graphique (arbres lointains) : les deux tombent exactement au même
endroit. La place précise dans la case, l'orientation et la nuance viennent d'un hachage
entier identique des deux côtés (WD._hash / hash2).

usage : foret.py <assets/monde> <arbres.json des maillages> [aperçu.png]
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

S = 6.0
HALF = 16384.0
NC = int(math.ceil(32768.0 / S))          # 5462
ESPECES = ["chene", "hetre", "bouleau", "pin", "sapin", "palmier", "acacia", "tropical"]
TAILLES = 7


def hash2(qx, qy):
    qx = (np.asarray(qx).astype(np.int64) & 0xFFFFFFFF).astype(np.uint32)
    qy = (np.asarray(qy).astype(np.int64) & 0xFFFFFFFF).astype(np.uint32)
    with np.errstate(over="ignore"):
        h = qx * np.uint32(374761393) + qy * np.uint32(668265263)
        h = (h ^ (h >> np.uint32(13))) * np.uint32(1274126177)
        h = h ^ (h >> np.uint32(16))
    return (h & np.uint32(65535)).astype(np.float32) / np.float32(32767.5) - np.float32(1.0)


def vn(px, pz):
    ix = np.floor(px)
    iz = np.floor(pz)
    fx = px - ix
    fz = pz - iz
    ux = fx * fx * (3 - 2 * fx)
    uz = fz * fz * (3 - 2 * fz)
    ix = ix.astype(np.int64)
    iz = iz.astype(np.int64)
    a = hash2(ix, iz)
    b = hash2(ix + 1, iz)
    c = hash2(ix, iz + 1)
    d = hash2(ix + 1, iz + 1)
    return (a + (b - a) * ux) * (1 - uz) + (c + (d - c) * ux) * uz


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def bilin(img, fx, fz):
    """img : tableau (n, n[, c]) dont la case i a son centre en f = i."""
    n = img.shape[0]
    ix = np.clip(np.floor(fx).astype(np.int64), 0, n - 2)
    iz = np.clip(np.floor(fz).astype(np.int64), 0, n - 2)
    tx = np.clip(fx - ix, 0, 1)
    tz = np.clip(fz - iz, 0, 1)
    if img.ndim == 3:
        tx = tx[..., None]
        tz = tz[..., None]
    a = img[iz, ix]
    b = img[iz, ix + 1]
    c = img[iz + 1, ix]
    d = img[iz + 1, ix + 1]
    return (a + (b - a) * tx) * (1 - tz) + (c + (d - c) * tx) * tz


def field_border(x, z, bruit):
    """Même calcul que field_info (terrain_commun) : 1 au milieu des parcelles, 0 sur les bords."""
    u = (x / 3500.0 + 0.11) % 1.0
    v = (z / 3500.0 + 0.83) % 1.0
    n = bruit.shape[0]
    fx = u * n - 0.5
    fz = v * n - 0.5
    ix = np.floor(fx).astype(np.int64)
    iz = np.floor(fz).astype(np.int64)
    tx = fx - ix
    tz = fz - iz
    i0 = ix % n
    i1 = (ix + 1) % n
    j0 = iz % n
    j1 = (iz + 1) % n
    nv = (bruit[j0, i0] * (1 - tx) + bruit[j0, i1] * tx) * (1 - tz) + (bruit[j1, i0] * (1 - tx) + bruit[j1, i1] * tx) * tz
    fa = 0.35 + 0.55 * np.round((nv - 0.5) * 6.0)
    cs, sn = np.cos(fa), np.sin(fa)
    # mat2(vec2(cos, -sin), vec2(sin, cos)) * xz  (colonnes)  ->  (cos*x + sin*z, -sin*x + cos*z)
    frx = cs * x + sn * z
    frz = -sn * x + cs * z
    gx = frx / 140.0 + fa * 7.0
    gz = frz / 95.0 + fa * 3.0
    cfx = gx - np.floor(gx)
    cfz = gz - np.floor(gz)
    m = np.minimum(np.minimum(cfx, 1 - cfx), np.minimum(cfz, 1 - cfz) * 1.47)
    return ss(0.0, 0.03, m)


def main():
    monde = sys.argv[1]
    meta = json.load(open(sys.argv[2]))
    apercu = sys.argv[3] if len(sys.argv) > 3 else None
    nvar = [e["nb"] for e in meta["especes"]]
    assert [e["nom"] for e in meta["especes"]] == ESPECES

    def ctl(n):
        return np.asarray(Image.open(os.path.join(monde, "ctl%d.png" % n)).convert("RGBA")).astype(np.float32) / 255.0

    c1, c2, c3, c4 = ctl(1), ctl(2), ctl(3), ctl(4)
    rj = json.load(open(os.path.join(monde, "relief.json")))
    rel = np.fromfile(os.path.join(monde, "relief.r16"), dtype="<u2").reshape(4097, 4097).astype(np.float32)
    rel = rj["hmin"] + rel * ((rj["hmax"] - rj["hmin"]) / 65535.0)
    gz, gx = np.gradient(rel, 8.0)
    from scipy import ndimage
    dmer = ndimage.distance_transform_edt(rel > 0.0).astype(np.float32) * 8.0     # distance à la mer (m)
    slope = 1.0 - 1.0 / np.sqrt(1.0 + gx * gx + gz * gz)
    bruit = np.asarray(Image.open(os.path.join(os.path.dirname(monde.rstrip("/")), "terrain", "bruit.png")).convert("RGBA")).astype(np.float32)[..., 0] / 255.0
    lieux = json.load(open(os.path.join(monde, "lieux.json")))["lieux"]
    villes = [(l["x"], l["z"], {"ville": 300.0, "village": 140.0}.get(l.get("t", ""), 45.0)) for l in lieux]

    out = np.zeros((NC, NC), np.uint8)
    B = 256
    counts = np.zeros(len(ESPECES), np.int64)
    for j0 in range(0, NC, B):
        j1 = min(NC, j0 + B)
        jj, ii = np.mgrid[j0:j1, 0:NC]
        # place exacte de l'arbre dans sa case (même hachage que le jeu)
        jx = hash2(ii + 1013, jj + 77) * 0.42 * S
        jz = hash2(ii - 311, jj + 2203) * 0.42 * S
        x = -HALF + (ii + 0.5) * S + jx
        z = -HALF + (jj + 0.5) * S + jz
        fx = (x + HALF) / 16.0
        fz = (z + HALF) / 16.0
        a = bilin(c1, fx, fz)
        b = bilin(c2, fx, fz)
        c = bilin(c3, fx, fz)
        d = bilin(c4, fx, fz)
        forest, snow, desert, canyon = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
        farm, beach, marsh, moist = b[..., 0], b[..., 1], b[..., 2], b[..., 3]
        conif, jungle, erg, temp = c[..., 0], c[..., 1], c[..., 2], c[..., 3]
        water = d[..., 0]
        hx = (x + HALF) / 8.0
        hz = (z + HALF) / 8.0
        h = bilin(rel, hx, hz)
        sl = bilin(slope, hx, hz)

        nA = vn(x / 170.0, z / 170.0)
        nB = vn(x / 45.0 + 3.1, z / 45.0 - 7.7)
        # forêts : lisières irrégulières, clairières
        fd = ss(0.06, 0.5, forest + 0.16 * nA + 0.06 * nB)
        fd = fd * ss(-0.8, -0.5, vn(x / 95.0 + 17.0, z / 95.0 - 4.0))
        d_forest = fd * (0.58 + 0.27 * conif + 0.18 * jungle)
        # arbres isolés des prés, arbres des haies
        d_iso = 0.012 * ss(0.3, 0.6, moist) * (0.4 + 0.6 * ss(-0.3, 0.6, nA))
        border = np.ones_like(x)
        fm = farm > 0.04
        if fm.any():
            border[fm] = field_border(x[fm], z[fm], bruit)
        d_haie = 0.24 * ss(0.1, 0.35, farm) * (1.0 - ss(0.0, 0.5, border)) * ss(-0.25, 0.25, vn(x / 60.0 + 5.0, z / 60.0 + 9.0))
        # savane : acacias épars ; plages chaudes : palmiers
        sav = ss(0.03, 0.12, desert) * (1.0 - ss(0.25, 0.5, desert))
        d_sav = 0.05 * sav * (0.6 + 0.4 * ss(-0.5, 0.5, nB))
        warm = ss(0.58, 0.68, temp)
        dm = bilin(dmer, hx, hz)
        coast = ss(140.0, 50.0, dm) * ss(1.5, 3.0, h) * (1.0 - ss(0.25, 0.6, farm)) * (1.0 - ss(0.25, 0.4, sl))
        d_palm = 0.16 * np.maximum(ss(0.03, 0.2, beach), 0.7 * coast) * warm
        dens = np.maximum.reduce([d_forest, d_iso, d_haie, d_sav, d_palm])
        # ce qui empêche les arbres
        dens *= 1.0 - ss(0.30, 0.42, sl)
        dens *= 1.0 - ss(0.06, 0.25, water)
        dens *= 1.0 - ss(0.25, 0.5, canyon)
        dens *= 1.0 - ss(0.3, 0.55, desert) * (1.0 - ss(0.0, 0.1, d_palm))
        dens *= 1.0 - ss(0.3, 0.7, erg)
        dens *= ss(0.03, 0.1, temp)
        dens *= 1.0 - 0.7 * ss(0.2, 0.6, marsh)
        dens *= (h > 1.2)
        for (vx, vz, r) in villes:
            if vz + r + 80.0 < z.min() or vz - r - 80.0 > z.max():
                continue
            dd = np.sqrt((x - vx) ** 2 + (z - vz) ** 2)
            dens *= ss(r, r + 70.0, dd)
        keep = (hash2(ii + 4441, jj - 5003) * 0.5 + 0.5) < dens

        # espèce : peuplements (bruit lent) + hasard de la case
        r1 = np.clip(0.5 + 0.55 * vn(x / 70.0 + 11.0, z / 70.0 + 23.0) + 0.18 * hash2(ii + 77, jj + 1999), 0, 0.9999)
        r2 = np.clip(0.5 + 0.5 * vn(x / 55.0 - 31.0, z / 55.0 + 2.0) + 0.22 * hash2(ii - 909, jj + 313), 0, 0.9999)
        sp = np.zeros(x.shape, np.int64)
        p_conif = np.clip(conif * 1.1 - 0.05, 0, 1)
        is_conif = r1 < p_conif
        p_pin = np.clip(0.22 + 0.45 * ss(0.3, 0.6, temp) - 0.25 * ss(0.4, 0.9, snow) + 0.2 * ss(0.65, 0.8, temp), 0.05, 0.95)
        edge = 1.0 - ss(0.3, 0.8, fd)
        p_bou = np.clip(0.1 + 0.35 * (1.0 - ss(0.25, 0.5, temp)) + 0.15 * edge, 0, 0.8)
        p_che = np.clip(0.45 + 0.25 * (1.0 - ss(0.62, 0.8, moist)) + 0.2 * ss(0.6, 0.75, temp), 0, 1)
        dec = np.where(r2 < p_bou, 2, np.where((r2 - p_bou) / np.maximum(1 - p_bou, 1e-3) < p_che, 0, 1))
        con = np.where(r2 < p_pin, 3, 4)
        sp = np.where(is_conif, con, dec)
        # haies et prés : surtout des chênes et des frênes
        open_land = (d_forest < np.maximum(d_iso, d_haie))
        sp = np.where(open_land & ~is_conif, np.where(r2 < 0.65, 0, 1), sp)
        # jungle, savane, plages
        is_jun = (jungle > 0.3) & (r1 < ss(0.3, 0.7, jungle) * 0.95)
        sp = np.where(is_jun, np.where(r2 < 0.72, 7, 5), sp)
        sav_dom = d_sav >= np.maximum(d_forest, d_palm)
        sp = np.where(sav_dom & (d_sav > 0.002), np.where(r2 < 0.9, 6, 5), sp)
        palm_dom = d_palm > np.maximum.reduce([d_forest, d_sav, d_iso * 0.5])
        sp = np.where(palm_dom & (d_palm > 0.002), 5, sp)
        # méditerranéen chaud et sec : pins et chênes
        hot = (temp > 0.74) & (moist < 0.6) & ~is_jun & ~palm_dom & ~sav_dom
        sp = np.where(hot, np.where(r2 < 0.55, 3, 0), sp)

        # taille : plus grands au cœur des forêts, plus petits en lisière et vers la limite des arbres
        sz = 0.48 + 0.38 * fd + 0.14 * nB + 0.22 * (hash2(ii + 3, jj - 8) * 0.5 + 0.5)
        sz = sz + 0.18 * open_land.astype(np.float32)
        sz = sz * (0.6 + 0.4 * ss(0.03, 0.22, temp))
        szc = np.clip(np.floor(sz * TAILLES), 0, TAILLES - 1).astype(np.int64)
        nv = np.array(nvar)[sp]
        var = np.minimum(np.floor((hash2(ii + 5, jj + 5) * 0.5 + 0.5) * nv), nv - 1).astype(np.int64)
        code = 1 + (sp * 4 + var) * TAILLES + szc
        out[j0:j1] = np.where(keep, code, 0).astype(np.uint8)
        for s in range(len(ESPECES)):
            counts[s] += int((keep & (sp == s)).sum())
    out.tofile(os.path.join(monde, "arbres.u8"))
    tot = int(counts.sum())
    print("arbres : %d (%.1f par hectare de terre en moyenne)" % (tot, tot / (32768.0 ** 2 / 1e4)))
    for s, n in enumerate(counts):
        print("  %-9s %9d  %4.1f %%" % (ESPECES[s], n, 100.0 * n / max(tot, 1)))
    if apercu:
        cols = np.array([[0, 0, 0], [60, 120, 40], [90, 150, 50], [200, 230, 160], [150, 110, 50],
                         [20, 80, 60], [240, 200, 60], [200, 120, 40], [30, 170, 90]], np.uint8)
        k = np.where(out > 0, (out.astype(np.int64) - 1) // (4 * TAILLES) + 1, 0)
        small = k[::4, ::4]
        Image.fromarray(cols[small]).save(apercu)


if __name__ == "__main__":
    main()
