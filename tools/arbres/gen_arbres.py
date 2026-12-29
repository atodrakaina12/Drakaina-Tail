#!/usr/bin/env python3
"""Arbres de Fiora : maillages des arbres (2 niveaux de détail) et leurs dimensions.

Les feuillus et les résineux suivent l'algorithme de croissance d'ez-tree
(© Daniel Greenheck, licence MIT, github.com/dgreenheck/ez-tree) : un tronc découpé
en sections, qui se tord un peu (« gnarliness »), tourne sur lui-même, se redresse vers
la lumière, et porte des branches réparties en hauteur et autour du tronc, puis des
cartes de feuilles. Le palmier et l'acacia ont leur propre construction.

Sortie (tools/arbres/out) : <nom>_l0.bin, <nom>_l1.bin, arbres.json.
Fichier .bin : 'ARB1', nombre de surfaces, puis pour chaque surface : nombre de sommets,
nombre d'indices, positions (3 f32), normales (3 f32), uv (2 f32), couleurs (4 u8),
uv2 (2 f32), indices (u32). Surface 0 = écorce, surface 1 = feuillage.
Couleur des sommets : r = souplesse (0 au tronc, 1 au bout des branches), g = frémissement
(feuilles : 0 à la base de la carte, 1 au bout), b = phase du vent, a = occlusion.
uv2 : x = hauteur relative dans l'arbre (0 pied, 1 cime), y = sorte (0 écorce,
1 feuille, 2 feuille morte).
"""
import json
import math
import os
import struct
import sys

import numpy as np

X = np.array([1.0, 0.0, 0.0])
Y = np.array([0.0, 1.0, 0.0])
Z = np.array([0.0, 0.0, 1.0])
QID = np.array([1.0, 0.0, 0.0, 0.0])


# ------------------------------------------------------------------ quaternions (w, x, y, z)
def qm(a, b):
    aw, ax, ay, az = a
    bw, bx, by, bz = b
    return np.array([aw * bw - ax * bx - ay * by - az * bz,
                     aw * bx + ax * bw + ay * bz - az * by,
                     aw * by - ax * bz + ay * bw + az * bx,
                     aw * bz + ax * by - ay * bx + az * bw])


def qa(axis, ang):
    axis = np.asarray(axis, float)
    axis = axis / np.linalg.norm(axis)
    s = math.sin(ang * 0.5)
    return np.array([math.cos(ang * 0.5), axis[0] * s, axis[1] * s, axis[2] * s])


def qv(q, v):
    w, x, y, z = q
    u = np.array([x, y, z])
    v = np.asarray(v, float)
    t = 2.0 * np.cross(u, v)
    return v + w * t + np.cross(u, t)


def qn(q):
    return q / np.linalg.norm(q)


def qs(a, b, t):
    d = float(np.dot(a, b))
    if d < 0.0:
        b = -b
        d = -d
    if d > 0.9995:
        return qn(a + (b - a) * t)
    th = math.acos(min(1.0, d))
    s = math.sin(th)
    return (a * math.sin((1 - t) * th) + b * math.sin(t * th)) / s


def nrm(v):
    n = np.linalg.norm(v)
    return v / n if n > 1e-12 else v


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


class Rng:
    def __init__(self, seed):
        self.g = np.random.default_rng(seed)

    def r(self, hi=1.0, lo=0.0):
        return lo + (hi - lo) * float(self.g.random())

    def perm(self, n):
        return list(self.g.permutation(n))


# ------------------------------------------------------------------ croissance (ez-tree)
class Branch:
    __slots__ = ("o", "q", "length", "radius", "level", "sections", "segments", "flex0", "phase", "trunk")

    def __init__(self, o, q, length, radius, level, sections, segments, flex0, phase, trunk):
        self.o = np.array(o, float)
        self.q = np.array(q, float)
        self.length = length
        self.radius = radius
        self.level = level
        self.sections = sections
        self.segments = segments
        self.flex0 = flex0
        self.phase = phase
        self.trunk = trunk


def grow(P, seed):
    """Squelette : liste de branches (sections = [(origine, orientation, rayon, souplesse)]) et feuilles."""
    rng = Rng(seed)
    levels = P["levels"]
    decid = P["type"] == "deciduous"
    br_out, leaves = [], []
    fdir = nrm(np.array(P.get("force_dir", (0.0, 1.0, 0.0)), float))
    L0 = P["level"][0]
    queue = [Branch((0, 0, 0), QID, L0["length"], L0["radius"], 0, L0["sections"], L0["segments"], 0.0, rng.r(), True)]

    def leaf(o, q, flex, phase):
        size = P["leaf_size"] * (1.0 + rng.r(P["leaf_var"], -P["leaf_var"]))
        leaves.append((o.copy(), q.copy(), size, flex, phase))

    def along(sections, t):
        n = len(sections)
        i = int(math.floor(t * (n - 1)))
        i = min(max(i, 0), n - 1)
        a = sections[i]
        b = sections[min(i + 1, n - 1)]
        al = (t - i / (n - 1)) * (n - 1)
        o = a[0] + (b[0] - a[0]) * al
        q = qs(a[1], b[1], al)
        r = a[2] + (b[2] - a[2]) * al
        fl = a[3] + (b[3] - a[3]) * al
        return o, q, r, fl

    while queue:
        b = queue.pop(0)
        L = P["level"][b.level]
        sl = b.length / b.sections / ((levels - 1) if (decid and levels > 1) else 1)
        o = b.o.copy()
        q = b.q.copy()
        secs = []
        for i in range(b.sections + 1):
            r = b.radius
            if i == b.sections and b.level == levels:
                r = 0.001
            elif decid:
                r *= 1.0 - L["taper"] * (i / b.sections)
            else:
                r *= 1.0 - (i / b.sections)
            r = max(r, 0.0008)
            flex = 0.0 if b.trunk else b.flex0 + i * sl
            secs.append((o.copy(), q.copy(), r, flex))
            o = o + qv(q, (0.0, sl, 0.0))
            g = max(1.0, 1.0 / math.sqrt(max(r, 0.02))) * L["gnarl"]
            q = qm(q, qa(X, rng.r(g, -g)))
            q = qm(q, qa(Z, rng.r(g, -g)))
            q = qm(q, qa(Y, L["twist"]))
            up = qv(q, Y)
            ax = np.cross(up, fdir)
            s = np.linalg.norm(ax)
            if s > 1e-6:
                full = math.atan2(s, float(np.dot(up, fdir)))
                step = P["force"] / max(r, 0.02)
                c = max(-full, min(full, step))
                q = qm(qa(ax / s, c), q)
            q = qn(q)
        br_out.append({"secs": secs, "level": b.level, "segs": b.segments, "r0": b.radius, "phase": b.phase})

        if decid:
            last = secs[-1]
            if b.level < levels:
                queue.append(Branch(last[0], last[1], P["level"][b.level + 1]["length"], last[2], b.level + 1,
                                    b.sections, b.segments, last[3], b.phase, b.trunk))
            else:
                leaf(last[0], last[1], last[3], b.phase)

        if b.level == levels:
            cnt = P["leaf_count"]
            off = rng.r()
            st = P["leaf_start"]
            hs = (1.0 - st) / cnt
            slots = rng.perm(cnt)
            for i in range(cnt):
                t = st + (i + rng.r()) * hs
                lo, lq, _, lf = along(secs, t)
                ang = 2.0 * math.pi * (off + (slots[i] + rng.r(0.5, -0.5)) / cnt)
                lq = qm(qm(lq, qa(Y, ang)), qa(X, math.radians(P["leaf_angle"])))
                leaf(lo, lq, lf, b.phase)
        elif b.level < levels:
            C = P["level"][b.level + 1]
            cnt = C["children"]
            if cnt <= 0:
                continue
            off = rng.r()
            st = C["start"]
            hs = (1.0 - st) / cnt
            slots = rng.perm(cnt)
            for i in range(cnt):
                t = st + (i + rng.r()) * hs
                co, cq, cr, cf = along(secs, t)
                ang = 2.0 * math.pi * (off + (slots[i] + rng.r(0.5, -0.5)) / cnt)
                cq = qm(qm(cq, qa(Y, ang)), qa(X, math.radians(C["angle"] + rng.r(C.get("angle_var", 0.0), -C.get("angle_var", 0.0)))))
                ln = C["length"] * ((1.0 - t) if not decid else 1.0) * (1.0 + rng.r(C.get("len_var", 0.0), -C.get("len_var", 0.0)))
                queue.append(Branch(co, cq, ln, C["radius"] * cr, b.level + 1, C["sections"], C["segments"],
                                    cf, rng.r(), False))
    return br_out, leaves


# ------------------------------------------------------------------ maillage
class Buf:
    def __init__(self):
        self.p, self.n, self.uv, self.c, self.uv2, self.i = [], [], [], [], [], []

    def add(self, p, n, uv, c, uv2):
        self.p.append(p)
        self.n.append(n)
        self.uv.append(uv)
        self.c.append(c)
        self.uv2.append(uv2)
        return len(self.p) - 1

    def arrays(self):
        return (np.array(self.p, np.float32).reshape(-1, 3), np.array(self.n, np.float32).reshape(-1, 3),
                np.array(self.uv, np.float32).reshape(-1, 2), np.array(self.c, np.float32).reshape(-1, 4),
                np.array(self.uv2, np.float32).reshape(-1, 2), np.array(self.i, np.uint32))


def mesh_bark(branches, H, tex_m, stride=1, segf=1.0, max_level=99, min_r=0.0):
    """Écorce : un tube par branche (u autour, v le long, texels à peu près carrés)."""
    B = Buf()
    for br in branches:
        if br["level"] > max_level:
            continue
        secs = br["secs"]
        if secs[0][2] < min_r:
            continue
        segs = max(3, int(round(br["segs"] * segf)))
        idx = list(range(0, len(secs), stride))
        if idx[-1] != len(secs) - 1:
            idx.append(len(secs) - 1)
        r0 = secs[0][2]
        wraps = max(1, int(round(2.0 * math.pi * r0 / tex_m)))
        vscale = wraps / max(2.0 * math.pi * r0, 1e-4)      # tours de texture par mètre le long
        vacc = 0.0
        prev = None
        base = len(B.p)
        for k, si in enumerate(idx):
            o, q, r, fl = secs[si]
            if prev is not None:
                vacc += np.linalg.norm(o - prev) * vscale
            prev = o
            for j in range(segs + 1):
                a = 2.0 * math.pi * j / segs
                d = qv(q, (math.cos(a), 0.0, math.sin(a)))
                B.add(o + d * r, d, (j / segs * wraps, vacc), (fl, 0.0, br["phase"], 1.0), (max(o[1], 0.0) / H, 0.0))
        N = segs + 1
        for k in range(len(idx) - 1):
            for j in range(segs):
                v1 = base + k * N + j
                v2 = v1 + 1
                v3 = v1 + N
                v4 = v2 + N
                B.i += [v1, v3, v2, v2, v3, v4]
    return B


def mesh_leaves(leaves, H, crown, stride=1, scale=1.0, double=True, aspect=1.0, kind=1.0):
    """Cartes de feuillage : normales arrondies sur la couronne (lumière douce d'un houppier)."""
    B = Buf()
    C, ax = crown
    for li in range(0, len(leaves), stride):
        o, q, size, fl, ph = leaves[li]
        W = size * scale
        Lh = size * scale * aspect
        rots = (0.0, math.pi * 0.5) if double else (0.0,)
        rad = nrm((o - C) / (ax * ax))
        for rot in rots:
            qq = qm(q, qa(Y, rot))
            cn = qv(qq, Z)
            if np.dot(cn, rad) < 0:
                cn = -cn
            pts = [(-W / 2, Lh), (-W / 2, 0.0), (W / 2, 0.0), (W / 2, Lh)]
            uvs = [(0.0, 0.0), (0.0, 1.0), (1.0, 1.0), (1.0, 0.0)]
            base = len(B.p)
            for (px, py), uv in zip(pts, uvs):
                p = o + qv(qq, (px, py, 0.0))
                rr = nrm((p - C) / (ax * ax))
                n = nrm(0.3 * cn + 0.7 * rr)
                fw = py / max(Lh, 1e-4)
                B.add(p, n, uv, (fl, fw, ph, 1.0), (max(p[1], 0.0) / H, kind))
            B.i += [base, base + 1, base + 2, base, base + 2, base + 3]
    return B


def crown_of(leaves):
    P = np.array([l[0] for l in leaves])
    C = P.mean(0)
    ax = np.maximum(np.percentile(np.abs(P - C), 92, axis=0), 0.3)
    return C, ax


def apply_ao(B, crown, H, trunk_ao=True):
    """Occlusion : sombre au cœur du houppier et au pied, claire en surface et en haut."""
    if not B.p:
        return
    P = np.array(B.p)
    C, ax = crown
    rho = np.sqrt((((P - C) / ax) ** 2).sum(1))
    ao = 0.42 + 0.58 * smooth(0.1, 1.05, rho)
    ao *= 0.86 + 0.14 * np.clip((P[:, 1] - (C[1] - ax[1])) / (2 * ax[1]), 0, 1)
    if trunk_ao:
        low = P[:, 1] < (C[1] - ax[1])
        ao = np.where(low, 0.78 + 0.18 * np.clip(P[:, 1] / max(C[1] - ax[1], 0.5), 0, 1), ao)
    for k in range(len(B.c)):
        c = B.c[k]
        B.c[k] = (c[0], c[1], c[2], float(np.clip(ao[k], 0.2, 1.0)))


def scale_skel(branches, leaves, s):
    for br in branches:
        br["secs"] = [(o * s, q, r * s, fl * s) for (o, q, r, fl) in br["secs"]]
        br["r0"] *= s
    return [(o * s, q, sz * s, fl * s, ph) for (o, q, sz, fl, ph) in leaves]


def finish_flex(B, fmax):
    for k in range(len(B.c)):
        c = B.c[k]
        B.c[k] = (min(1.0, c[0] / max(fmax, 1e-3)), c[1], c[2], c[3])


# ------------------------------------------------------------------ palmier
def palm(seed, H):
    rng = Rng(seed)
    bark = Buf()
    fr = Buf()
    lean = rng.r(0.16, 0.05) * H
    az = rng.r(2 * math.pi)
    dirh = np.array([math.cos(az), 0.0, math.sin(az)])
    r0 = rng.r(0.26, 0.2)
    nsec, segs = 18, 10

    def tp(t):
        return dirh * lean * (t * t) + Y * (H * t)

    # tronc : anneaux (texture d'anneaux, v en mètres / 0,9)
    vacc = 0.0
    prev = None
    for k in range(nsec + 1):
        t = k / nsec
        p = tp(t)
        d = nrm(tp(min(1, t + 0.01)) - tp(max(0, t - 0.01)))
        r = r0 * (1.0 - 0.18 * t + 0.45 * (1.0 - smooth(0.0, 0.08, t)))
        side = nrm(np.cross(d, Z if abs(d[2]) < 0.9 else X))
        side2 = np.cross(d, side)
        if prev is not None:
            vacc += np.linalg.norm(p - prev) / 0.9
        prev = p
        for j in range(segs + 1):
            a = 2 * math.pi * j / segs
            n = side * math.cos(a) + side2 * math.sin(a)
            bark.add(p + n * r, n, (j / segs * 1.0, vacc), (0.0, 0.0, 0.3, 1.0), (t, 0.0))
    N = segs + 1
    for k in range(nsec):
        for j in range(segs):
            v1 = k * N + j
            bark.i += [v1, v1 + N, v1 + 1, v1 + 1, v1 + N, v1 + 1 + N]
    top = tp(1.0)
    # palmes
    nf = 21 + int(rng.r(6))
    golden = math.pi * (3 - math.sqrt(5))
    for f in range(nf):
        phi = f * golden + rng.r(0.3, -0.3)
        age = f / nf                               # 0 jeune (dressée), 1 vieille (retombante)
        dead = age > 0.9 and rng.r() < 0.35
        el = math.radians(65 - 95 * age + rng.r(12, -12))
        if dead:
            el = math.radians(-70 + rng.r(10, -10))
        L = rng.r(4.6, 3.6) * (0.75 if dead else 1.0) * (0.8 + 0.25 * (1 - abs(age - 0.45)))
        d0 = np.array([math.cos(el) * math.cos(phi), math.sin(el), math.cos(el) * math.sin(phi)])
        droop = rng.r(0.16, 0.08) * (1.4 if age > 0.5 else 1.0)
        nseg = 12
        W = rng.r(1.2, 0.95)
        ph = rng.r()
        side = nrm(np.cross(Y, d0)) if abs(d0[1]) < 0.98 else X
        fold = math.radians(40)
        base = len(fr.p)
        pts = []
        for k in range(nseg + 1):
            s = k / nseg
            p = top + d0 * (L * s) - Y * (droop * (L * s) ** 2 / L * 1.6)
            pts.append(p)
        for k in range(nseg + 1):
            s = k / nseg
            p = pts[k]
            tdir = nrm(pts[min(k + 1, nseg)] - pts[max(k - 1, 0)])
            sd = nrm(side - tdir * np.dot(side, tdir))
            upn = nrm(np.cross(sd, tdir))
            if upn[1] < 0:
                upn = -upn
            w = W * (math.sin(math.pi * min(1.0, 0.12 + s * 0.95)) ** 0.7) * (0.6 if dead else 1.0)
            # deux moitiés repliées vers le bas (palme en V renversé)
            left = p + (-sd * math.cos(fold) - upn * math.sin(fold)) * w
            right = p + (sd * math.cos(fold) - upn * math.sin(fold)) * w
            nl = nrm(upn * math.cos(fold) - sd * math.sin(fold) + 0.4 * Y)
            nr = nrm(upn * math.cos(fold) + sd * math.sin(fold) + 0.4 * Y)
            kind = 2.0 if dead else 1.0
            fr.add(left, nl, (0.0, 1.0 - s), (s, s, ph, 1.0), (p[1] / H, kind))
            fr.add(p, nrm(upn + 0.3 * Y), (0.5, 1.0 - s), (s, s * 0.6, ph, 1.0), (p[1] / H, kind))
            fr.add(right, nr, (1.0, 1.0 - s), (s, s, ph, 1.0), (p[1] / H, kind))
        for k in range(nseg):
            a = base + k * 3
            b2 = a + 3
            fr.i += [a, b2, a + 1, a + 1, b2, b2 + 1, a + 1, b2 + 1, a + 2, a + 2, b2 + 1, b2 + 2]
    # occlusion simple : dessous des palmes plus sombre
    for k in range(len(fr.c)):
        c = fr.c[k]
        fr.c[k] = (c[0], c[1], c[2], 0.7 + 0.3 * (1 - c[0] * 0.5))
    for k in range(len(bark.c)):
        t = bark.uv2[k][0]
        bark.c[k] = (0.0, 0.0, 0.3, 0.6 + 0.35 * t)
    return bark, fr, top, r0


# ------------------------------------------------------------------ espèces
def lv(**kw):
    d = {"angle": 45.0, "children": 0, "gnarl": 0.05, "length": 10.0, "radius": 0.7, "sections": 6,
         "segments": 4, "start": 0.3, "taper": 0.7, "twist": 0.0}
    d.update(kw)
    return d


def oak(var):
    big = var != 2
    return {
        "type": "deciduous", "levels": 3, "force": 0.02,
        "level": [lv(gnarl=-0.04, length=47.7 if big else 37.0, radius=1.55 if big else 1.15, sections=14, segments=11, taper=0.73, twist=-0.23),
                  lv(angle=54 if var == 0 else 60, children=7 if big else 6, gnarl=0.16, length=29.4 if big else 22.0, radius=0.69, sections=7, segments=5, start=0.35 if var == 0 else 0.42, taper=0.42, twist=0.42, angle_var=6, len_var=0.15),
                  lv(angle=43, children=4, gnarl=-0.06, length=17.6, radius=0.69, sections=5, segments=3, start=0.1, taper=0.69, angle_var=8, len_var=0.2),
                  lv(angle=32, children=3, gnarl=0.09, length=7.2, radius=1.19, sections=2, segments=3, start=0.0, taper=0.75)],
        "leaf_count": 6, "leaf_start": 0.16, "leaf_angle": 36, "leaf_size": 5.0, "leaf_var": 0.35,
    }


def ash(var):
    return {
        "type": "deciduous", "levels": 3, "force": 0.01,
        "level": [lv(gnarl=-0.05, length=45.0 + 6 * var, radius=1.15, sections=12, segments=10, taper=0.7, twist=0.09),
                  lv(angle=39 if var != 1 else 33, children=8, gnarl=0.2, length=29.4, radius=0.53, sections=7, segments=5, start=0.32 + 0.05 * var, taper=0.62, twist=-0.07, angle_var=6, len_var=0.15),
                  lv(angle=39, children=4, gnarl=0.16, length=15.3, radius=0.79, sections=5, segments=3, start=0.34, taper=0.76, angle_var=8, len_var=0.2),
                  lv(angle=51, children=3, gnarl=0.05, length=4.6, radius=1.11, sections=2, segments=3, start=0.0, taper=0.0)],
        "leaf_count": 6, "leaf_start": 0.01, "leaf_angle": 30, "leaf_size": 5.1, "leaf_var": 0.35,
    }


def birch(var):
    return {
        "type": "deciduous", "levels": 2, "force": 0.02,
        "level": [lv(gnarl=0.05, length=69.6 - 8 * var, radius=1.0, sections=14, segments=9, taper=0.7),
                  lv(angle=42 + 4 * var, children=12, gnarl=-0.03, length=19.0, radius=0.55, sections=8, segments=4, start=0.5 - 0.04 * var, taper=0.13, angle_var=8, len_var=0.25),
                  lv(angle=63, children=5, gnarl=0.12, length=11.2, radius=0.7, sections=5, segments=3, start=0.05, taper=0.7, angle_var=10, len_var=0.25)],
        "leaf_count": 19, "leaf_start": 0.15, "leaf_angle": 36, "leaf_size": 3.9, "leaf_var": 0.35,
        "force_dir": (0.0, 1.0, 0.0),
    }


def scots_pine(var):
    # pin sylvestre : long fût nu, couronne irrégulière en haut, rameaux en touffes d'aiguilles
    return {
        "type": "deciduous", "levels": 3, "force": 0.012,
        "level": [lv(gnarl=0.04, length=64.0, radius=0.95, sections=14, segments=10, taper=0.72, twist=0.05),
                  lv(angle=62 + 6 * var, children=8 + var, gnarl=0.18, length=20.0, radius=0.5, sections=7, segments=5, start=0.62 - 0.04 * var, taper=0.55, angle_var=10, len_var=0.3),
                  lv(angle=50, children=3, gnarl=0.2, length=9.0, radius=0.7, sections=4, segments=3, start=0.25, taper=0.7, angle_var=10, len_var=0.2),
                  lv(angle=45, children=3, gnarl=0.1, length=3.5, radius=0.8, sections=2, segments=3, start=0.1, taper=0.7)],
        "leaf_count": 6, "leaf_start": 0.2, "leaf_angle": 40, "leaf_size": 3.0, "leaf_var": 0.25,
    }


def spruce(var):
    big = var != 2
    return {
        "type": "evergreen", "levels": 1, "force": 0.009 if big else -0.003,
        "level": [lv(gnarl=0.05, length=65.0 if big else 50.0, radius=1.27 if big else 1.05, sections=14, segments=8),
                  lv(angle=116 if var == 0 else 106, children=84 if big else 72, gnarl=0.08, length=21.0 if var == 0 else 18.0, radius=0.37, sections=7, segments=4, start=0.07, angle_var=6, len_var=0.12)],
        "leaf_count": 24, "leaf_start": 0.08, "leaf_angle": 32, "leaf_size": 3.2, "leaf_var": 0.2,
    }


def acacia(var):
    return {
        "type": "deciduous", "levels": 3, "force": 0.004,
        "level": [lv(gnarl=0.08, length=26.0, radius=0.8, sections=8, segments=9, taper=0.6, twist=0.2),
                  lv(angle=38 + 8 * var, children=4, gnarl=0.12, length=26.0, radius=0.62, sections=8, segments=6, start=0.55, taper=0.5, angle_var=8, len_var=0.2),
                  lv(angle=55, children=5, gnarl=0.15, length=14.0, radius=0.6, sections=5, segments=3, start=0.3, taper=0.6, angle_var=10, len_var=0.25),
                  lv(angle=60, children=4, gnarl=0.1, length=5.0, radius=0.8, sections=2, segments=3, start=0.1, taper=0.7)],
        "leaf_count": 6, "leaf_start": 0.2, "leaf_angle": 70, "leaf_size": 3.5, "leaf_var": 0.3,
        "flatten": (0.5, 0.34, 1.4),
    }


def tropical(var):
    return {
        "type": "deciduous", "levels": 3, "force": 0.012,
        "level": [lv(gnarl=-0.03, length=70.0, radius=1.3, sections=14, segments=11, taper=0.72, twist=0.05),
                  lv(angle=52 + 6 * var, children=7, gnarl=0.14, length=30.0, radius=0.6, sections=9, segments=6, start=0.6, taper=0.5, angle_var=8, len_var=0.2),
                  lv(angle=48, children=5, gnarl=0.12, length=15.0, radius=0.7, sections=5, segments=3, start=0.15, taper=0.7, angle_var=10, len_var=0.2),
                  lv(angle=40, children=3, gnarl=0.08, length=6.0, radius=1.0, sections=2, segments=3, start=0.0, taper=0.75)],
        "leaf_count": 6, "leaf_start": 0.1, "leaf_angle": 40, "leaf_size": 5.7, "leaf_var": 0.3,
        "flatten": (0.62, 0.6, 1.1),
    }


# nom : (fabrique, variantes [(graine, hauteur m)], taille d'un motif d'écorce (m), rapport h/l des cartes)
SPECIES = [
    ("chene", oak, [(23399, 19.0), (4410, 21.0), (771, 15.5)], 0.75, 1.0),
    ("hetre", ash, [(9123, 24.0), (515, 26.5)], 0.9, 1.0),
    ("bouleau", birch, [(2024, 17.0), (88, 15.0)], 0.7, 1.0),
    ("pin", scots_pine, [(1789, 22.0), (97, 24.5)], 0.8, 1.0),
    ("sapin", spruce, [(1312, 27.0), (777, 23.0), (4242, 15.0)], 0.7, 1.0),
    ("palmier", None, [(5, 11.5), (29, 13.5)], 0.9, 1.0),
    ("acacia", acacia, [(4071, 11.5), (650, 10.0)], 0.6, 1.0),
    ("tropical", tropical, [(2718, 30.0), (1618, 26.0)], 0.9, 1.0),
]


def flatten(branches, leaves, H, fl):
    """Acacia, arbres tropicaux : couronne en parasol (aplatie au-dessus de y0, élargie)."""
    y0f, k, spread = fl
    y0 = y0f * H

    def f(p):
        p = p.copy()
        if p[1] > y0:
            t = smooth(y0, H, p[1])
            p[1] = y0 + (p[1] - y0) * k
            p[0] *= 1.0 + (spread - 1.0) * t
            p[2] *= 1.0 + (spread - 1.0) * t
        return p

    for br in branches:
        br["secs"] = [(f(o), q, r, fl2) for (o, q, r, fl2) in br["secs"]]
    return [(f(o), q, sz, fl2, ph) for (o, q, sz, fl2, ph) in leaves]


def build(name, fab, seed, Ht, tex_m, var):
    if fab is None:
        bark, fol, top, r0 = palm(seed, Ht)
        H = float(np.array(fol.p)[:, 1].max()) if fol.p else Ht
        crown = (top, np.array([3.0, 1.5, 3.0]))
        trunk_r = r0 * 1.2
        lods = {0: (bark, fol)}
        # niveau 1 : même palmier, tronc plus simple (le feuillage est déjà léger)
        bark1, fol1, _, _ = palm(seed, Ht)
        lods[1] = (decimate_tube(bark1, 10, 6), fol1)
        return lods, H, crown, trunk_r, 0.55 * H

    P = fab(var)
    branches, leaves = grow(P, seed)
    pts = np.array([s[0] for br in branches for s in br["secs"]] + [l[0] for l in leaves])
    Hraw = pts[:, 1].max()
    s = Ht * 0.93 / Hraw          # les cartes dépassent un peu au-dessus
    leaves = scale_skel(branches, leaves, s)
    if "flatten" in P:
        leaves = flatten(branches, leaves, Ht, P["flatten"])
    crown = crown_of(leaves)
    allp = np.array([s2[0] for br in branches for s2 in br["secs"]] + [l[0] for l in leaves])
    H = float(allp[:, 1].max())
    fmax = max([s2[3] for br in branches for s2 in br["secs"]] + [l[3] for l in leaves] + [1e-3])
    trunk_r = branches[0]["secs"][0][2]
    # le pied s'enfonce dans le sol : on prolonge le tronc vers le bas
    o, q, r, fl = branches[0]["secs"][0]
    branches[0]["secs"].insert(0, (o - Y * 0.8, q, r * 1.08, fl))
    decid = P["type"] == "deciduous"
    L0b = mesh_bark(branches, H, tex_m, min_r=0.022)
    L0l = mesh_leaves(leaves, H, crown)
    L1b = mesh_bark(branches, H, tex_m, stride=3, segf=0.5, max_level=P["levels"] - (1 if P["levels"] >= 2 else 0), min_r=0.07)
    L1l = mesh_leaves(leaves, H, crown, stride=3, scale=1.55, double=True)
    for B in (L0b, L0l, L1b, L1l):
        finish_flex(B, fmax)
        apply_ao(B, crown, H)
    crown_base = float(crown[0][1] - crown[1][1])
    return {0: (L0b, L0l), 1: (L1b, L1l)}, H, crown, trunk_r, crown_base


def decimate_tube(B, segs_old, segs_new):
    return B   # le tronc du palmier est déjà léger


def write_bin(path, surfaces):
    with open(path, "wb") as f:
        f.write(b"ARB1")
        f.write(struct.pack("<I", len(surfaces)))
        for B in surfaces:
            p, n, uv, c, uv2, idx = B.arrays()
            f.write(struct.pack("<II", len(p), len(idx)))
            f.write(p.astype("<f4").tobytes())
            f.write(n.astype("<f4").tobytes())
            f.write(uv.astype("<f4").tobytes())
            f.write((np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8).tobytes())
            f.write(uv2.astype("<f4").tobytes())
            f.write(idx.astype("<u4").tobytes())


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "out")
    os.makedirs(out, exist_ok=True)
    meta = {"especes": [], "variantes": []}
    for si, (name, fab, vars_, tex_m, aspect) in enumerate(SPECIES):
        meta["especes"].append({"nom": name, "premiere": len(meta["variantes"]), "nb": len(vars_)})
        for vi, (seed, Ht) in enumerate(vars_):
            lods, H, crown, trunk_r, cb = build(name, fab, seed, Ht, tex_m, vi)
            vn = "%s_%d" % (name, vi)
            pts = np.concatenate([np.array(lods[0][0].p), np.array(lods[0][1].p)])
            lo = pts.min(0)
            hi = pts.max(0)
            cen = (lo + hi) * 0.5
            R = float(np.sqrt(((pts - cen) ** 2).sum(1)).max())
            for l in (0, 1):
                write_bin(os.path.join(out, "%s_l%d.bin" % (vn, l)), lods[l])
            tri0 = (len(lods[0][0].i) + len(lods[0][1].i)) // 3
            tri1 = (len(lods[1][0].i) + len(lods[1][1].i)) // 3
            meta["variantes"].append({"nom": vn, "espece": si, "h": round(H, 3), "centre": [round(float(v), 3) for v in cen],
                                      "rayon": round(R, 3), "tronc": round(float(trunk_r), 3), "base_couronne": round(cb, 2),
                                      "larg": round(float(max(hi[0] - lo[0], hi[2] - lo[2])), 2), "tri0": tri0, "tri1": tri1})
            print("%-10s h %5.1f m  larg %5.1f m  tronc r %.2f  R %.1f  triangles %6d / %5d" % (vn, H, max(hi[0] - lo[0], hi[2] - lo[2]), trunk_r, R, tri0, tri1))
    with open(os.path.join(out, "arbres.json"), "w") as f:
        json.dump(meta, f, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
