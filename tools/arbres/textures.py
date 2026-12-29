#!/usr/bin/env python3
"""Textures des arbres : écorces (photos ambientCG via ez-tree, bouleau et palmier dessinés ici),
cartes de feuillage (photos ez-tree, recolorées pour le bouleau et les arbres tropicaux),
palme de palmier dessinée. Écrit dans assets/arbres/ avec leurs fichiers .import."""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(ROOT, "tools", "tex", "src_ez")
OUT = os.path.join(ROOT, "assets", "arbres")

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/arbres/{name}"

[params]

compress/mode=2
compress/high_quality=true
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map={nm}
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage={cov}
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""


def save(im, name, normal=False, alpha_cov=False):
    p = os.path.join(OUT, name)
    im.save(p, optimize=True)
    imp = p + ".import"
    if not os.path.exists(imp):
        with open(imp, "w") as f:
            f.write(IMPORT.format(name=name, nm=1 if normal else 0, cov="true" if alpha_cov else "false"))


def dilate(rgba, thr=0.4):
    a = rgba[..., 3]
    empty = a < thr * 255
    if not empty.any():
        return rgba
    _, (iy, ix) = ndimage.distance_transform_edt(empty, return_indices=True)
    out = rgba.copy()
    out[..., :3] = rgba[iy, ix, :3]
    return out


def wrap_blur(a, s):
    return ndimage.gaussian_filter(a, s, mode="wrap")


def normal_from_height(h, k):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * k
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * k
    n = np.stack([-gx, gy, np.ones_like(h)], -1)        # convention OpenGL (vert vers le haut)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8))


def noise(shape, scale, seed, octaves=4):
    rng = np.random.default_rng(seed)
    acc = np.zeros(shape)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        g = rng.random(shape)
        acc += amp * wrap_blur(g, max(0.6, scale / (2 ** o)))
        tot += amp
        amp *= 0.5
    acc /= tot
    return (acc - acc.min()) / (acc.max() - acc.min() + 1e-9)


# ---------------------------------------------------------------- écorces
def bark_photo(src, name, size=None):
    d = os.path.join(SRC, "bark", src)
    c = Image.open(os.path.join(d, src + "_1K-JPG_Color.jpg")).convert("RGB")
    n = Image.open(os.path.join(d, src + "_1K-JPG_NormalGL.jpg")).convert("RGB")
    if size:
        c = c.resize(size, Image.LANCZOS)
        n = n.resize(size, Image.LANCZOS)
    save(c, "ecorce_%s.png" % name)
    save(n, "ecorce_%s_n.png" % name, normal=True)


def birch_bark():
    W = H = 1024
    rng = np.random.default_rng(7)
    base = np.zeros((H, W, 3))
    n1 = noise((H, W), 40, 1)
    n2 = noise((H, W), 6, 2)
    # blanc crème, bandes grises horizontales légères
    band = wrap_blur(rng.random((H, 1)).repeat(W, 1), (6, 0.1))
    band = (band - band.min()) / (band.max() - band.min())
    lum = 0.84 + 0.08 * n1 - 0.07 * band + 0.04 * (n2 - 0.5)
    base[..., 0] = lum * 0.98
    base[..., 1] = lum * 0.96
    base[..., 2] = lum * 0.9
    ht = 0.6 + 0.1 * n2
    img = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
    hmap = Image.fromarray((ht * 255).astype(np.uint8))
    dr = ImageDraw.Draw(img)
    dh = ImageDraw.Draw(hmap)
    # lenticelles : tirets sombres horizontaux
    for k in range(260):
        x = rng.integers(0, W)
        y = rng.integers(0, H)
        w = int(rng.integers(18, 140))
        h = int(rng.integers(2, 7))
        col = tuple(int(v) for v in (np.array([40, 36, 34]) + rng.integers(0, 30)))
        for ox in (-W, 0, W):
            for oy in (-H, 0, H):
                dr.ellipse([x + ox, y + oy, x + ox + w, y + oy + h], fill=col)
                dh.ellipse([x + ox, y + oy, x + ox + w, y + oy + h], fill=40)
    # plaques sombres irrégulières (vieilles fissures) et « yeux » des anciennes branches
    for k in range(34):
        x = rng.integers(0, W)
        y = rng.integers(0, H)
        n = int(rng.integers(4, 12))
        sx = rng.uniform(10, 46)
        sy = rng.uniform(4, 16)
        g = int(rng.integers(26, 60))
        for m in range(n):
            ex = x + rng.normal(0, sx)
            ey = y + rng.normal(0, sy)
            rw = rng.uniform(4, 16)
            rh = rng.uniform(2, 7)
            for ox in (-W, 0, W):
                for oy in (-H, 0, H):
                    dr.ellipse([ex + ox - rw, ey + oy - rh, ex + ox + rw, ey + oy + rh], fill=(g, g - 2, g - 4))
                    dh.ellipse([ex + ox - rw, ey + oy - rh, ex + ox + rw, ey + oy + rh], fill=25)
    for k in range(8):
        x = rng.integers(0, W)
        y = rng.integers(0, H)
        w = rng.uniform(30, 70)
        for ox in (-W, 0, W):
            for oy in (-H, 0, H):
                dr.line([(x + ox - w, y + oy - w * 0.35), (x + ox, y + oy), (x + ox + w, y + oy - w * 0.35)], fill=(35, 33, 31), width=int(rng.integers(5, 10)))
    # écorce qui pèle : touches rosées / orangées
    a = np.asarray(img).astype(np.float32) / 255
    peel = (noise((H, W), 12, 5) > 0.72).astype(np.float32)
    peel = wrap_blur(peel, 1.2)
    a = a * (1 - 0.25 * peel[..., None]) + peel[..., None] * 0.25 * np.array([0.78, 0.6, 0.5])
    a = np.clip(a * (0.93 + 0.07 * n2[..., None]), 0, 1)
    img = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
    h = wrap_blur(np.asarray(hmap).astype(np.float32) / 255, 1.0)
    save(img, "ecorce_bouleau.png")
    save(normal_from_height(h, 6.0), "ecorce_bouleau_n.png", normal=True)


def palm_bark():
    W = H = 512
    rng = np.random.default_rng(11)
    yy = np.arange(H)[:, None].repeat(W, 1).astype(np.float32)
    n1 = noise((H, W), 3, 3)
    fib = wrap_blur(rng.random((1, W)).repeat(H, 0) + 0.0, (0.1, 1.5))
    fib = (fib - fib.min()) / (fib.max() - fib.min())
    nbands = 8
    ph = (yy / H * nbands) % 1.0
    wob = wrap_blur(rng.random((1, W)), (0.1, 30)).repeat(H, 0)
    ph = (ph + (wob - 0.5) * 0.35 + (n1 - 0.5) * 0.1) % 1.0
    ring = np.exp(-((ph - 0.5) / 0.07) ** 2)           # cicatrice des anciennes palmes
    ht = 0.55 + 0.25 * (1 - ring) * (0.6 + 0.4 * fib) - 0.3 * ring + 0.08 * n1
    lum = 0.44 + 0.07 * fib + 0.12 * n1 - 0.15 * ring
    c = np.stack([lum * 0.98, lum * 0.92, lum * 0.82], -1)
    save(Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)), "ecorce_palmier.png")
    save(normal_from_height(wrap_blur(ht, 0.8), 7.0), "ecorce_palmier_n.png", normal=True)


# ---------------------------------------------------------------- feuillages
def leaf_photo(src, name, recolor=None):
    im = Image.open(os.path.join(SRC, "leaves", src + ".png")).convert("RGBA").resize((512, 512), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    if recolor is not None:
        hue, sat, val = recolor
        rgb = a[..., :3] / 255
        l = (rgb * np.array([0.3, 0.59, 0.11])).sum(-1, keepdims=True)
        tgt = np.array(hue)
        # garde les nuances (lumière, nervures) mais change la teinte
        out = np.clip(l * tgt * val / max(np.dot(tgt, [0.3, 0.59, 0.11]), 1e-3) * sat + l * (1 - sat), 0, 1)
        a[..., :3] = out * 255
    a = dilate(a.astype(np.uint8))
    save(Image.fromarray(a), "feuilles_%s.png" % name, alpha_cov=True)


def palm_frond():
    W, H = 512, 1024
    img = Image.new("RGBA", (W * 2, H * 2), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    rng = np.random.default_rng(3)
    cx = W
    n = 76
    for side in (-1, 1):
        for i in range(n):
            t = (i + 0.5) / n                     # 0 bout (haut), 1 base (bas)
            y0 = int(30 + t * (2 * H - 60))
            L = (1.02 - 0.25 * abs(t - 0.45) ** 1.5) * W * (0.97 + 0.06 * rng.random())
            ang = 0.55 + 0.25 * t                 # pointées vers le bout
            x1 = cx + side * L * np.sin(ang)
            y1 = y0 - L * np.cos(ang) * 0.55 + 40 * t
            g = 0.75 + 0.25 * rng.random()
            col = (int(70 * g + 30 * t), int(118 * g + 20 * t), int(40 * g), 255)
            steps = 14
            for s in range(steps):
                a0 = s / steps
                a1 = (s + 1) / steps
                droop = 26 * a0 * a0
                px0 = cx + (x1 - cx) * a0
                py0 = y0 + (y1 - y0) * a0 + droop
                px1 = cx + (x1 - cx) * a1
                py1 = y0 + (y1 - y0) * a1 + 26 * a1 * a1
                wd = max(3, int(30 * (1 - a0) ** 0.5 * (0.8 + 0.4 * (1 - t))))
                dr.line([(px0, py0), (px1, py1)], fill=col, width=wd)
    # nervure centrale
    dr.line([(cx, 0), (cx, 2 * H)], fill=(120, 116, 60, 255), width=10)
    img = img.resize((W, H), Image.LANCZOS)
    a = dilate(np.asarray(img))
    save(Image.fromarray(a), "feuilles_palmier.png", alpha_cov=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    bark_photo("Bark001", "chene")
    bark_photo("Bark007", "hetre")
    bark_photo("Bark004", "pin")
    bark_photo("Bark014", "pin2")
    bark_photo("Bark002", "sapin")
    bark_photo("Bark012", "acacia")
    bark_photo("Bark006", "tropical")
    birch_bark()
    palm_bark()
    leaf_photo("oak", "chene")
    leaf_photo("ash", "hetre")
    leaf_photo("aspen", "bouleau", recolor=((0.55, 0.74, 0.26), 0.85, 0.95))
    leaf_photo("pine", "pin")
    leaf_photo("ash", "acacia", recolor=((0.5, 0.58, 0.3), 0.7, 0.8))
    leaf_photo("aspen", "tropical", recolor=((0.24, 0.5, 0.16), 0.9, 0.62))
    palm_frond()
    print("textures écrites dans", OUT)


if __name__ == "__main__":
    main()
