"""Marque de la guilde Drakaina Tail (assets/ui/marque.png) : une queue de dragon qui s'enroule,
hérissée de trois piques et terminée en fer de lance, blanche sur fond transparent (teintée dans le jeu)."""
import math, os
from PIL import Image, ImageDraw, ImageFilter
S = 2048
im = Image.new("L", (S, S), 0)
d = ImageDraw.Draw(im)
cx, cy = S * 0.5, S * 0.5
# spirale : rayon qui décroît, épaisseur qui diminue vers le centre
pts_out, pts_in = [], []
N = 400
t0, t1 = 0.0, 2.15 * math.pi
for i in range(N + 1):
    u = i / N
    a = t0 + (t1 - t0) * u
    r = S * (0.33 - 0.22 * u)
    w = S * (0.075 * (1.0 - u) ** 0.8 + 0.012)
    x, y = cx + math.cos(a + 0.6) * r, cy + math.sin(a + 0.6) * r
    nx, ny = math.cos(a + 0.6), math.sin(a + 0.6)
    pts_out.append((x + nx * w, y + ny * w)); pts_in.append((x - nx * w, y - ny * w))
d.polygon(pts_out + pts_in[::-1], fill=255)
# fer de lance au bout extérieur de la queue (au début de la spirale)
a = t0 + 0.6; r = S * 0.33
bx, by = cx + math.cos(a) * r, cy + math.sin(a) * r
tx, ty = -math.sin(a), math.cos(a)            # tangente (sens de la spirale)
nx, ny = math.cos(a), math.sin(a)
L = S * 0.17; W = S * 0.1
tip = (bx - tx * L, by - ty * L)
d.polygon([(bx + nx * W, by + ny * W), tip, (bx - nx * W, by - ny * W), (bx - tx * L * 0.25, by - ty * L * 0.25)], fill=255)
# trois piques sur le dos de la spirale
for u in (0.18, 0.36, 0.54):
    a = t0 + (t1 - t0) * u + 0.6
    r = S * (0.33 - 0.22 * u); w = S * (0.075 * (1.0 - u) ** 0.8 + 0.012)
    x, y = cx + math.cos(a) * (r + w * 0.6), cy + math.sin(a) * (r + w * 0.6)
    nx, ny = math.cos(a), math.sin(a); tx, ty = -math.sin(a), math.cos(a)
    h = S * 0.12 * (1.0 - u * 0.5); b = S * 0.06 * (1.0 - u * 0.4)
    d.polygon([(x + tx * b, y + ty * b), (x + nx * h - tx * b * 0.8, y + ny * h - ty * b * 0.8), (x - tx * b, y - ty * b)], fill=255)
# œil du dragon au cœur de la spirale
d.ellipse([cx - S * 0.045, cy - S * 0.028, cx + S * 0.045, cy + S * 0.028], fill=255)
im = im.filter(ImageFilter.GaussianBlur(2)).resize((512, 512), Image.LANCZOS)
out = Image.new("RGBA", (512, 512), (255, 255, 255, 0))
out.putalpha(im)
os.makedirs(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui"), exist_ok=True)
p = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui", "marque.png")
out.save(p)
print("écrit", os.path.normpath(p))
