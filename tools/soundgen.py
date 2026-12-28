# Sons d'ambiance et d'interface synthétisés (libres de droits car créés ici).
import numpy as np, subprocess, os, sys
from scipy import signal
OUT = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/dtgodot/assets/snd"
os.makedirs(OUT, exist_ok=True)
SR = 44100
rng = np.random.default_rng(11)

def write(name, x, stereo=None, q=5):
    x = np.asarray(x, np.float32)
    if stereo is not None:
        x = np.stack([x, stereo], -1)
    m = np.max(np.abs(x)) + 1e-9
    x = x / m * 0.89
    raw = (x * 32767).astype("<i2").tobytes()
    ch = 2 if stereo is not None else 1
    p = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(ch), "-i", "-",
                        "-c:a", "libvorbis", "-q:a", str(q), f"{OUT}/{name}.ogg"], input=raw)
    print("ok", name, p.returncode)

def loopify(x, fade=1.5):
    """boucle sans couture : fondu enchaîné fin -> début"""
    n = int(fade * SR)
    a = x[:n].copy(); b = x[-n:].copy()
    t = np.linspace(0, 1, n)
    y = x[n:].copy()
    y[-n:] = b * np.cos(t * np.pi / 2) + a * np.sin(t * np.pi / 2)
    return y

def noise(sec): return rng.standard_normal(int(sec * SR)).astype(np.float32)
def lp(x, f, o=2): b, a = signal.butter(o, f / (SR / 2)); return signal.lfilter(b, a, x)
def hp(x, f, o=2): b, a = signal.butter(o, f / (SR / 2), "high"); return signal.lfilter(b, a, x)
def bp(x, f0, f1, o=2): b, a = signal.butter(o, [f0 / (SR / 2), f1 / (SR / 2)], "band"); return signal.lfilter(b, a, x)
def env_slow(sec, rate, lo, hi, seed):
    r = np.random.default_rng(seed)
    k = int(sec * rate) + 4
    pts = r.uniform(lo, hi, k)
    t = np.linspace(0, k - 1, int(sec * SR))
    return np.interp(t, np.arange(k), pts)

# vent doux : bruit filtré, rafales lentes
def wind():
    S = 32
    l = lp(noise(S + 2), 520) * env_slow(S + 2, 0.35, 0.25, 1.0, 1)
    r = lp(noise(S + 2), 560) * env_slow(S + 2, 0.33, 0.25, 1.0, 2)
    whist = bp(noise(S + 2), 700, 1100) * env_slow(S + 2, 0.5, 0.0, 0.25, 3)
    write("vent", loopify(l + whist), loopify(r + whist * 0.8))

# fleuve : écoulement + clapotis
def river():
    S = 24
    base = lp(noise(S + 2), 900) * 0.6 + bp(noise(S + 2), 300, 2500) * 0.35
    bub = np.zeros(int((S + 2) * SR), np.float32)
    for i in range(int(S * 28)):
        p = rng.integers(0, len(bub) - 4000)
        f = rng.uniform(500, 1800); d = rng.uniform(0.01, 0.04)
        n = int(d * SR); t = np.arange(n) / SR
        bub[p:p + n] += np.sin(2 * np.pi * f * (1 + t * rng.uniform(4, 14)) * t) * np.exp(-t / (d * 0.35)) * rng.uniform(0.1, 0.35)
    x = base + bub
    write("fleuve", loopify(x), loopify(np.roll(x, SR // 3) * 0.95))

# fontaine : jet + éclaboussures
def fountain():
    S = 12
    x = hp(noise(S + 2), 1500) * 0.5 * env_slow(S + 2, 3, 0.6, 1.0, 4) + bp(noise(S + 2), 400, 3000) * 0.4
    write("fontaine", loopify(x, 1.0))

# oiseaux : trilles et sifflements synthétisés
def birds():
    S = 40
    L = np.zeros(int((S + 2) * SR), np.float32); R = np.zeros_like(L)
    t0 = 0.0
    while t0 < S:
        kind = rng.integers(0, 4)
        pan = rng.uniform(0.15, 0.85)
        vol = rng.uniform(0.25, 1.0)
        out = []
        if kind == 0:   # trille rapide
            f0 = rng.uniform(3200, 5200)
            for k in range(rng.integers(5, 14)):
                d = rng.uniform(0.04, 0.07); n = int(d * SR); t = np.arange(n) / SR
                f = f0 * (1 + 0.25 * np.sin(np.pi * t / d)) * rng.uniform(0.97, 1.03)
                out.append(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 2)
                out.append(np.zeros(int(rng.uniform(0.01, 0.03) * SR)))
        elif kind == 1:  # sifflement descendant (merle)
            for k in range(rng.integers(2, 5)):
                d = rng.uniform(0.15, 0.32); n = int(d * SR); t = np.arange(n) / SR
                f = np.linspace(rng.uniform(2400, 3200), rng.uniform(1500, 2200), n) + 90 * np.sin(2 * np.pi * 28 * t)
                out.append(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 1.5)
                out.append(np.zeros(int(rng.uniform(0.05, 0.15) * SR)))
        elif kind == 2:  # pépiements
            for k in range(rng.integers(3, 7)):
                d = rng.uniform(0.03, 0.05); n = int(d * SR); t = np.arange(n) / SR
                f = np.linspace(rng.uniform(4500, 6500), rng.uniform(3000, 4000), n)
                out.append(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d))
                out.append(np.zeros(int(rng.uniform(0.06, 0.14) * SR)))
        else:  # coucou lointain
            for k in range(2):
                for fq in (760, 620):
                    d = 0.22; n = int(d * SR); t = np.arange(n) / SR
                    out.append(np.sin(2 * np.pi * fq * t) * np.sin(np.pi * t / d) ** 2 * 0.6)
                    out.append(np.zeros(int(0.08 * SR)))
                out.append(np.zeros(int(0.5 * SR)))
            vol *= 0.4
        s = np.concatenate(out) * vol
        p = int(t0 * SR)
        e = min(len(L), p + len(s))
        L[p:e] += s[:e - p] * (1 - pan); R[p:e] += s[:e - p] * pan
        t0 += rng.uniform(0.4, 2.6)
    amb = lp(noise(S + 2), 300) * 0.02
    write("oiseaux", loopify(L + amb), loopify(R + amb))

# grillons et chouette (nuit)
def night():
    S = 36
    L = np.zeros(int((S + 2) * SR), np.float32); R = np.zeros_like(L)
    for c in range(9):
        f = rng.uniform(3800, 4800); rate = rng.uniform(14, 22); pan = rng.uniform(0, 1)
        t = np.arange(len(L)) / SR
        chirp_env = (np.sin(2 * np.pi * rate * t) > 0.3).astype(np.float32)
        burst = (np.sin(2 * np.pi * rng.uniform(0.25, 0.6) * t + rng.uniform(0, 6)) > rng.uniform(-0.2, 0.4)).astype(np.float32)
        s = np.sin(2 * np.pi * f * t) * lp(chirp_env * burst, 60) * rng.uniform(0.08, 0.22)
        L += s * (1 - pan); R += s * pan
    for k in range(4):
        p = int(rng.uniform(2, S - 4) * SR)
        for j, (fq, d) in enumerate([(420, 0.35), (0, 0.25), (400, 0.18), (395, 0.18), (380, 0.5)]):
            n = int(d * SR)
            if fq:
                t = np.arange(n) / SR
                s = np.sin(2 * np.pi * fq * t * (1 - 0.04 * t)) * np.sin(np.pi * t / d) ** 2 * 0.35
                L[p:p + n] += s * 0.6; R[p:p + n] += s * 0.4
            p += n
    amb = lp(noise(S + 2), 250) * 0.015
    write("nuit", loopify(L + amb), loopify(R + amb))

# rumeur de la ville (lointaine) : murmures formantiques
def town():
    S = 30
    x = np.zeros(int((S + 2) * SR), np.float32)
    for v in range(14):
        src = noise(S + 2)
        f1 = rng.uniform(450, 800)
        syl = env_slow(S + 2, rng.uniform(3, 6), 0.0, 1.0, 100 + v) ** 3
        voc = bp(src, f1 * 0.7, f1 * 1.6) + bp(src, f1 * 2.2, f1 * 3.0) * 0.5
        x += voc * syl * env_slow(S + 2, 0.15, 0.0, 1.0, 200 + v)
    x = lp(x, 2200)
    write("ville", loopify(x), loopify(np.roll(x, SR) * 0.9))

# pas : pierre et herbe (plusieurs variantes dans un même fichier court chacune)
def steps():
    for kind in ("pierre", "herbe", "bois"):
        for i in range(4):
            n = int(0.18 * SR); t = np.arange(n) / SR
            if kind == "pierre":
                s = bp(noise(0.18), 300, 4000)[:n] * np.exp(-t / 0.018) + np.sin(2 * np.pi * rng.uniform(90, 140) * t) * np.exp(-t / 0.03) * 0.6
            elif kind == "herbe":
                s = hp(noise(0.18), 1800)[:n] * np.exp(-((t - 0.04) / 0.035) ** 2) * 0.6 + bp(noise(0.18), 200, 900)[:n] * np.exp(-t / 0.03) * 0.3
            else:
                s = bp(noise(0.18), 150, 1500)[:n] * np.exp(-t / 0.03) + np.sin(2 * np.pi * rng.uniform(140, 200) * t) * np.exp(-t / 0.05) * 0.8
            write(f"pas_{kind}_{i}", s)

# interface : clic, quête acceptée, quête terminée, niveau
def ui():
    def tone(f, d, a=0.004, rel=0.25, shape="sine"):
        n = int(d * SR); t = np.arange(n) / SR
        w = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)
        e = np.minimum(1, t / a) * np.exp(-t / rel)
        return w * e
    def seq(notes, gap):
        parts = [tone(f, d) for f, d in notes]
        out = np.zeros(max(int(i * gap * SR) + len(s) for i, s in enumerate(parts)) + 10)
        for i, s in enumerate(parts):
            p = int(i * gap * SR); out[p:p + len(s)] += s
        return out
    write("clic", tone(880, 0.08, rel=0.03) * 0.6)
    write("ouvrir", seq([(660, 0.25), (880, 0.3)], 0.07))
    write("quete", seq([(523, 0.5), (659, 0.5), (784, 0.7)], 0.11))
    write("quete_finie", seq([(523, 0.4), (659, 0.4), (784, 0.4), (1047, 1.0), (784, 0.3), (1047, 1.2)], 0.12))
    write("niveau", seq([(392, 0.3), (523, 0.3), (659, 0.3), (784, 0.3), (1047, 1.4)], 0.09))
    write("ramasser", seq([(988, 0.2), (1319, 0.5)], 0.06))
    # babillage de secours pour les voix (si pas de voix française sur le PC)
    for i, base in enumerate([180, 260]):
        n = int(0.11 * SR); t = np.arange(n) / SR
        f = base * (1 + 0.15 * np.sin(2 * np.pi * 7 * t))
        s = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR)
        s = bp(s, base * 2.5, base * 9) * np.sin(np.pi * t / 0.11) ** 1.2
        write(f"babil_{i}", s)

which = sys.argv[2:] or ["wind", "river", "fountain", "birds", "night", "town", "steps", "ui"]
for w in which: globals()[w]()
