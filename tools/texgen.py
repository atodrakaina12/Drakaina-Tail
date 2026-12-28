# Génère les textures du monde (tuilables, libres de droits car créées ici).
# albedo (RGB) + normal (OpenGL) + rugosité/occlusion empaquetées.
import numpy as np, cv2, os, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/dtgodot/assets/tex"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
N = 1024

def fnoise(n, beta, seed, lo=1.0):
    """bruit périodique par spectre en puissance (tuilable)"""
    r = np.random.default_rng(seed)
    fx = np.fft.fftfreq(n)[:, None]; fy = np.fft.fftfreq(n)[None, :]
    f = np.sqrt(fx * fx + fy * fy); f[0, 0] = 1
    amp = 1.0 / (f * n / lo) ** beta
    amp[0, 0] = 0
    ph = r.uniform(0, 2 * np.pi, (n, n))
    sp = amp * np.exp(1j * ph)
    a = np.real(np.fft.ifft2(sp))
    a -= a.min(); a /= a.max() + 1e-9
    return a.astype(np.float32)

def band(n, f0, f1, seed):
    r = np.random.default_rng(seed)
    fx = np.fft.fftfreq(n)[:, None] * n; fy = np.fft.fftfreq(n)[None, :] * n
    f = np.sqrt(fx * fx + fy * fy)
    m = ((f >= f0) & (f <= f1)).astype(np.float32)
    sp = m * np.exp(1j * r.uniform(0, 2 * np.pi, (n, n)))
    a = np.real(np.fft.ifft2(sp)); a -= a.min(); a /= a.max() + 1e-9
    return a.astype(np.float32)

def voronoi(n, cells, seed, jitter=0.85):
    """distance F1, F2 et identifiant de cellule (périodique)"""
    r = np.random.default_rng(seed)
    g = cells
    pts = (np.stack(np.meshgrid(np.arange(g), np.arange(g), indexing="ij"), -1) + 0.5 + r.uniform(-jitter / 2, jitter / 2, (g, g, 2))) / g
    pts = pts.reshape(-1, 2)
    ids = np.arange(len(pts))
    # tuiles voisines pour la périodicité
    off = np.array([[i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)], np.float32)
    P = (pts[None, :, :] + off[:, None, :]).reshape(-1, 2)
    I = np.tile(ids, 9)
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n
    F1 = np.full((n, n), 9.0, np.float32); F2 = np.full((n, n), 9.0, np.float32); ID = np.zeros((n, n), np.int32)
    for k in range(len(P)):
        d = np.sqrt((y - P[k, 0]) ** 2 + (x - P[k, 1]) ** 2)
        m1 = d < F1
        F2 = np.where(m1, F1, np.minimum(F2, d))
        ID = np.where(m1, I[k], ID)
        F1 = np.where(m1, d, F1)
    return F1 * cells, F2 * cells, ID

def normal_from_h(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    nx = -gx * strength; ny = gy * strength  # OpenGL : Y vers le haut
    nz = np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / l, ny / l, nz / l], -1)
    return ((n * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8)

def save(name, albedo, h, rough, nstr=6.0, ao=None):
    h = np.asarray(h, np.float32)
    a = (np.clip(albedo, 0, 1) * 255).astype(np.uint8)
    cv2.imwrite(f"{OUT}/{name}_alb.png", cv2.cvtColor(a, cv2.COLOR_RGB2BGR))
    cv2.imwrite(f"{OUT}/{name}_nrm.png", cv2.cvtColor(normal_from_h(h, nstr), cv2.COLOR_RGB2BGR))
    rough = np.broadcast_to(np.asarray(rough, np.float32), h.shape)
    if ao is None: ao = np.ones_like(rough)
    orm = np.stack([ao, rough, np.zeros_like(rough)], -1)  # R occlusion, G rugosité, B métal
    cv2.imwrite(f"{OUT}/{name}_orm.png", cv2.cvtColor((np.clip(orm, 0, 1) * 255).astype(np.uint8), cv2.COLOR_RGB2BGR))
    print("ok", name)

def lerp(a, b, t): return a + (b - a) * t[..., None]
def col(*c): return np.array(c, np.float32) / 255.0

# ---------- herbe (sol) ----------
def grass():
    big = fnoise(N, 1.1, 1); mid = band(N, 20, 60, 2); fine = band(N, 150, 400, 3); blades = band(N, 280, 512, 4)
    t = np.clip(big * 0.6 + mid * 0.5 - 0.1, 0, 1)
    c = lerp(col(64, 92, 38), col(104, 128, 52), t)
    c = lerp(c, col(128, 136, 70), np.clip((mid - 0.62) * 3, 0, 1) * 0.5)
    c *= (0.72 + 0.45 * blades[..., None]) * (0.9 + 0.2 * fine[..., None])
    soil = np.clip((band(N, 40, 120, 5) - 0.78) * 6, 0, 1) * 0.55
    c = lerp(c, col(92, 74, 52), soil)
    h = blades * 0.6 + fine * 0.3 + mid * 0.1
    save("grass", c, h, 0.85 + 0.1 * fine, 5)

# ---------- terre / chemin ----------
def dirt():
    big = fnoise(N, 1.0, 11); mid = band(N, 25, 80, 12); fine = band(N, 200, 512, 13)
    F1, F2, ID = voronoi(N, 48, 14)
    peb = np.clip(1 - F1 * 2.2, 0, 1) * (np.random.default_rng(15).uniform(0, 1, ID.max() + 1)[ID] > 0.72)
    c = lerp(col(98, 76, 54), col(132, 106, 76), np.clip(big * 0.7 + mid * 0.4 - 0.1, 0, 1))
    c *= (0.85 + 0.25 * fine[..., None])
    c = lerp(c, col(150, 140, 126), peb * 0.8)
    h = mid * 0.3 + fine * 0.3 + peb * 0.9
    save("dirt", c, h, 0.92 - 0.25 * peb, 7, ao=1 - 0.3 * np.clip(peb - 0.1, 0, 1))

# ---------- sable ----------
def sand():
    big = fnoise(N, 1.0, 21); rip = band(N, 30, 50, 22); fine = band(N, 300, 512, 23)
    c = lerp(col(176, 160, 124), col(204, 188, 150), np.clip(big * 0.8 + rip * 0.3 - 0.1, 0, 1))
    c *= (0.9 + 0.18 * fine[..., None])
    save("sand", c, rip * 0.5 + fine * 0.5, 0.9 + 0.05 * fine, 3)

# ---------- roche ----------
def rock():
    big = fnoise(N, 1.3, 31); mid = band(N, 10, 40, 32); fine = band(N, 120, 512, 33)
    F1, F2, ID = voronoi(N, 10, 34, 0.9)
    crack = np.clip(1 - (F2 - F1) * 7, 0, 1) ** 2
    h = big * 0.5 + mid * 0.3 + fine * 0.2 - crack * 0.6
    c = lerp(col(96, 94, 90), col(150, 146, 138), np.clip(h * 1.2, 0, 1))
    lich = np.clip((band(N, 30, 90, 35) - 0.7) * 5, 0, 1) * 0.5
    c = lerp(c, col(118, 128, 84), lich)
    save("rock", c, h, 0.8 + 0.15 * fine, 9, ao=1 - 0.5 * crack)

# ---------- pavés ----------
def cobble():
    F1, F2, ID = voronoi(N, 22, 41, 0.75)
    edge = F2 - F1
    stone = np.clip(edge * 4.0, 0, 1)
    dome = np.sqrt(np.clip(stone, 0, 1))
    fine = band(N, 160, 512, 42); mid = band(N, 30, 90, 43)
    r = np.random.default_rng(44); tint = r.uniform(0, 1, ID.max() + 1)[ID]
    base = lerp(col(112, 106, 98), col(160, 150, 136), tint)
    base = lerp(base, col(134, 120, 104), np.clip(r.uniform(0, 1, ID.max() + 1)[ID] - 0.6, 0, 1) * 2)
    base *= (0.85 + 0.25 * fine[..., None]) * (0.92 + 0.12 * mid[..., None])
    mortar = col(70, 64, 56) * (0.8 + 0.3 * fine[..., None])
    m = np.clip((stone - 0.08) * 6, 0, 1)
    c = lerp(mortar, base, m)
    h = dome * 0.9 + fine * 0.08
    save("cobble", c, h, 0.75 + 0.2 * (1 - m) + 0.05 * fine, 10, ao=0.55 + 0.45 * m)

# ---------- tuiles de toit (en niveaux clairs, teintées dans le shader) ----------
def roof():
    rows, cols_ = 16, 12
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    ry = (y * rows) % 1.0; row = np.floor(y * rows)
    xs = (x * cols_ + (row % 2) * 0.5) % 1.0
    tid = (np.floor(x * cols_ + (row % 2) * 0.5) % cols_ + row * cols_).astype(np.int32)
    r = np.random.default_rng(51); tv = r.uniform(0, 1, rows * cols_ + 1)[tid]
    # tuile : bombée sur la largeur, épaisse en bas
    bulge = np.sin(xs * np.pi) ** 0.6
    lip = np.clip((ry - 0.08) * 1.2, 0, 1)
    h = bulge * 0.6 + lip * 0.5
    gap = np.clip(np.minimum(xs, 1 - xs) * 30, 0, 1)
    shade = np.clip(1 - (1 - ry) ** 6 * 0.8, 0, 1)
    fine = band(N, 150, 512, 52); moss = np.clip((band(N, 20, 70, 53) - 0.72) * 5, 0, 1)
    v = (0.72 + 0.28 * tv) * (0.85 + 0.2 * fine) * shade * (0.55 + 0.45 * gap)
    c = np.stack([v, v * 0.97, v * 0.94], -1)
    c = lerp(c, col(120, 128, 90) * 1.3, moss * 0.35)
    h = h * gap - (1 - shade) * 0.4
    save("roof", c, h, 0.7 + 0.2 * fine, 8, ao=0.6 + 0.4 * shade)

# ---------- enduit (murs, teinté dans le shader) ----------
def plaster():
    big = fnoise(N, 1.2, 61); mid = band(N, 20, 80, 62); fine = band(N, 200, 512, 63)
    stain = np.clip((fnoise(N, 1.5, 64) - 0.55) * 2.5, 0, 1)
    v = 0.86 + 0.08 * mid + 0.06 * fine - 0.12 * stain * (np.mgrid[0:N, 0:N][0] / N)
    c = np.stack([v, v * 0.985, v * 0.96], -1)
    save("plaster", c, mid * 0.4 + fine * 0.6, 0.9, 2.5)

# ---------- pierre de taille (soubassements, ponts, quais) ----------
def ashlar():
    rows = 8
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    row = np.floor(y * rows); ry = (y * rows) % 1
    r = np.random.default_rng(71)
    # largeur de pierre variable par rangée : décalage + 3 à 5 pierres
    widths = r.integers(3, 6, rows)
    off = r.uniform(0, 1, rows)
    xr = (x * widths[row.astype(int)] + off[row.astype(int)])
    xs = xr % 1; sid = (np.floor(xr) + row * 10).astype(np.int32) % 997
    tv = r.uniform(0, 1, 1000)[sid]
    ex = np.minimum(xs, 1 - xs) * 2 / widths[row.astype(int)] * 4; ey = np.minimum(ry, 1 - ry) * 2
    e = np.clip(np.minimum(ex * 14, ey * 9), 0, 1)
    fine = band(N, 150, 512, 72); mid = band(N, 20, 80, 73)
    base = lerp(col(128, 120, 108), col(176, 166, 148), tv) * (0.85 + 0.2 * fine[..., None]) * (0.9 + 0.15 * mid[..., None])
    c = lerp(col(80, 74, 66), base, e)
    h = np.sqrt(e) * 0.8 + fine * 0.15 + mid * 0.1
    save("ashlar", c, h, 0.8 + 0.15 * fine, 9, ao=0.6 + 0.4 * e)

# ---------- bois (planches) ----------
def wood():
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    planks = 6
    px = (x * planks) % 1; pid = np.floor(x * planks).astype(int)
    r = np.random.default_rng(81)
    grain = band(N, 4, 10, 82)
    g2 = np.sin((x * 220 + grain * 30 + pid[..., ] * 3.1) ) * 0.5 + 0.5
    fine = band(N, 200, 512, 83)
    tv = r.uniform(0.75, 1.1, planks)[pid]
    v = (0.75 + 0.25 * g2 * 0.6 + 0.1 * fine) * tv
    gap = np.clip(np.minimum(px, 1 - px) * 60, 0, 1)
    c = np.stack([v * 0.62, v * 0.44, v * 0.28], -1) * (0.4 + 0.6 * gap[..., None])
    save("wood", c, g2 * 0.3 + gap * 0.7, 0.75, 5, ao=0.5 + 0.5 * gap)

# ---------- écorce ----------
def bark():
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    w = band(N, 3, 8, 91)
    ridges = np.abs(np.sin((x * 14 + w * 1.2) * np.pi))
    fine = band(N, 100, 400, 92); cr = band(N, 8, 24, 93)
    h = ridges ** 0.5 * 0.7 + fine * 0.2 + cr * 0.2
    c = lerp(col(52, 40, 30), col(110, 92, 74), np.clip(h, 0, 1))
    save("bark", c, h, 0.95, 10, ao=0.5 + 0.5 * h)

def bark_birch():
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    fine = band(N, 100, 400, 101)
    lent = np.clip((band(N, 6, 20, 102) - 0.75) * 6, 0, 1)
    marks = np.clip((np.sin(y * 60 + band(N, 2, 6, 103) * 8) - 0.85) * 6, 0, 1) * (band(N, 4, 12, 104) > 0.6)
    v = 0.86 + 0.1 * fine
    c = np.stack([v, v * 0.98, v * 0.94], -1)
    c = lerp(c, col(40, 36, 32), np.clip(lent + marks, 0, 1))
    save("birch", c, fine * 0.3 - lent * 0.5, 0.8, 4)

# ---------- feuillages (atlas RGBA 2x2 : feuillu, bouleau, aiguilles, buisson fleuri) ----------
def leaves():
    S = 1024; H = S // 2
    img = np.zeros((S, S, 4), np.float32)
    r = np.random.default_rng(111)
    def leaf_shape(cell, n, size, colA, colB, elong, needle=False, flowers=False, seed=0):
        rr = np.random.default_rng(seed)
        acc = np.zeros((H, H, 4), np.float32)
        for k in range(n):
            # répartit les feuilles dans un disque (cluster)
            a = rr.uniform(0, 2 * np.pi); d = np.sqrt(rr.uniform(0, 1)) * H * 0.40
            cx, cy = H / 2 + np.cos(a) * d, H / 2 + np.sin(a) * d
            ang = rr.uniform(0, 180)
            L = size * rr.uniform(0.7, 1.2); Wd = L / elong
            c = lerp(np.array(colA), np.array(colB), np.array(rr.uniform(0, 1)))
            shade = 0.75 + 0.45 * (1 - d / (H * 0.45))
            m = np.zeros((H, H), np.uint8)
            if needle:
                p1 = (int(cx - np.cos(np.radians(ang)) * L), int(cy - np.sin(np.radians(ang)) * L))
                p2 = (int(cx + np.cos(np.radians(ang)) * L), int(cy + np.sin(np.radians(ang)) * L))
                cv2.line(m, p1, p2, 255, max(1, int(Wd)), cv2.LINE_AA)
            else:
                cv2.ellipse(m, (int(cx), int(cy)), (int(L), int(max(2, Wd))), ang, 0, 360, 255, -1, cv2.LINE_AA)
            mf = m.astype(np.float32) / 255
            # nervure : un peu plus clair au centre
            vein = np.zeros((H, H), np.uint8)
            if not needle:
                p1 = (int(cx - np.cos(np.radians(ang)) * L * 0.9), int(cy - np.sin(np.radians(ang)) * L * 0.9))
                p2 = (int(cx + np.cos(np.radians(ang)) * L * 0.9), int(cy + np.sin(np.radians(ang)) * L * 0.9))
                cv2.line(vein, p1, p2, 255, 1, cv2.LINE_AA)
            vf = vein.astype(np.float32) / 255 * mf
            colr = np.array(c) * shade * (1 + 0.25 * vf[..., None])
            acc[..., :3] = acc[..., :3] * (1 - mf[..., None]) + colr * mf[..., None]
            acc[..., 3] = np.maximum(acc[..., 3], mf)
        if flowers:
            for k in range(70):
                a = rr.uniform(0, 2 * np.pi); d = np.sqrt(rr.uniform(0, 1)) * H * 0.38
                cx, cy = H / 2 + np.cos(a) * d, H / 2 + np.sin(a) * d
                fc = [col(236, 238, 246), col(238, 168, 196), col(250, 214, 92)][k % 3]
                m = np.zeros((H, H), np.uint8); cv2.circle(m, (int(cx), int(cy)), int(rr.uniform(5, 9)), 255, -1, cv2.LINE_AA)
                mf = m.astype(np.float32) / 255
                acc[..., :3] = acc[..., :3] * (1 - mf[..., None]) + fc * mf[..., None]
                acc[..., 3] = np.maximum(acc[..., 3], mf)
        img[cell[1] * H:(cell[1] + 1) * H, cell[0] * H:(cell[0] + 1) * H] = acc
    leaf_shape((0, 0), 260, 22, col(46, 82, 30), col(96, 132, 48), 2.2, seed=1)
    leaf_shape((1, 0), 300, 14, col(80, 120, 40), col(150, 168, 62), 1.5, seed=2)
    leaf_shape((0, 1), 900, 26, col(26, 56, 34), col(58, 92, 50), 9, needle=True, seed=3)
    leaf_shape((1, 1), 320, 16, col(40, 78, 34), col(84, 120, 46), 1.8, flowers=True, seed=4)
    # bords : on étend la couleur sous l'alpha pour éviter les liserés noirs
    rgb = img[..., :3]; a = img[..., 3]
    blur = cv2.GaussianBlur(rgb * a[..., None], (0, 0), 6); ab = cv2.GaussianBlur(a, (0, 0), 6)
    fill = blur / np.maximum(ab[..., None], 1e-4)
    rgb = np.where(a[..., None] > 0.02, rgb, fill)
    out = np.dstack([np.clip(rgb, 0, 1), a])
    cv2.imwrite(f"{OUT}/leaves.png", cv2.cvtColor((out * 255).astype(np.uint8), cv2.COLOR_RGBA2BGRA))
    print("ok leaves")

# ---------- normales d'eau ----------
def water():
    h = band(N, 6, 20, 121) * 0.5 + band(N, 20, 60, 122) * 0.35 + band(N, 60, 160, 123) * 0.15
    cv2.imwrite(f"{OUT}/water_nrm.png", cv2.cvtColor(normal_from_h(h, 18), cv2.COLOR_RGB2BGR))
    f = band(N, 30, 120, 124)
    cv2.imwrite(f"{OUT}/foam.png", (np.clip((f - 0.45) * 3, 0, 1) * 255).astype(np.uint8))
    print("ok water")

# ---------- nuages (bruit tuilable pour le ciel) ----------
def clouds():
    a = fnoise(512, 1.15, 131); b = band(512, 8, 40, 132)
    c = np.clip(a * 0.75 + b * 0.35, 0, 1)
    cv2.imwrite(f"{OUT}/clouds.png", (c * 255).astype(np.uint8))
    print("ok clouds")

which = sys.argv[2:] or ["grass", "dirt", "sand", "rock", "cobble", "roof", "plaster", "ashlar", "wood", "bark", "bark_birch", "leaves", "water", "clouds"]
for w in which: globals()[w]()
