#!/usr/bin/env python3
"""Prépare les sons et les musiques de la Refonte (étape 13).

Sources (toutes libres, voir assets/sons/CREDITS.txt) :
  - Kenney (CC0) : github.com/ETdoFresh/kenney.nl (impact sounds, RPG audio, interface sounds)
  - CC-Sounds (sons de freesound.org, CC0 / CC BY, un crédit par fichier) : github.com/Fris0uman/CDDA-Soundpacks
  - Sound Pack for Minetest (sons de freesound.org, CC0 / CC BY) : github.com/AntumMT/mod-sounds
  - noixer (sons de freesound.org, CC0) : github.com/abetusk/noixer
  - Ambience Redo (gouttes d'eau CC0, plouf CC0, chauves-souris CC0) : github.com/minetest-mirrors/ambience
  - Musiques : Tanner Helland (CC BY 4.0) : github.com/tannerhelland/free-music

Usage : python3 tools/sons/preparer.py <dossier des sources> <dossier du projet>
Les fichiers sont coupés, nettoyés (début et fin), égalisés en niveau, bouclés sans raccord audible
(fondu enchaîné de la fin sur le début) et encodés en Ogg Vorbis.
"""
import subprocess, sys, os, json, re
import numpy as np
from scipy import signal

SR = 44100
SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/sons_src"
DST = sys.argv[2] if len(sys.argv) > 2 else "."
MUS = sys.argv[3] if len(sys.argv) > 3 else "/tmp/musique_src/free-music"

def charge(p, canaux=1, t0=0.0, duree=None):
    cmd = ["ffmpeg", "-v", "quiet", "-ss", str(t0)]
    if duree: cmd += ["-t", str(duree)]
    cmd += ["-i", p, "-ac", str(canaux), "-ar", str(SR), "-f", "f32le", "-"]
    r = subprocess.run(cmd, capture_output=True, check=True)
    x = np.frombuffer(r.stdout, dtype=np.float32).astype(np.float64)
    return x.reshape(-1, canaux) if canaux > 1 else x

def ecrit(x, chemin, q=5):
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    x = np.asarray(x, dtype=np.float32)
    canaux = 1 if x.ndim == 1 else x.shape[1]
    raw = np.clip(x, -1.0, 1.0).astype(np.float32).tobytes()
    subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(canaux), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(q), chemin], input=raw, check=True)

def sos(kind, f, ordre=2):
    return signal.butter(ordre, f, btype=kind, fs=SR, output="sos")

def filtre(x, kind, f, ordre=2):
    return signal.sosfiltfilt(sos(kind, f, ordre), x, axis=0)

def rms_actif(x, seuil_db=-30.0):
    m = x if x.ndim == 1 else x.mean(1)
    n = 1024
    if len(m) < n: return float(np.sqrt((m ** 2).mean()) + 1e-9)
    fr = np.lib.stride_tricks.sliding_window_view(m, n)[::256]
    e = np.sqrt((fr ** 2).mean(1))
    ok = e > e.max() * 10 ** (seuil_db / 20.0)
    return float(np.sqrt((e[ok] ** 2).mean()) + 1e-9)

def lufs(x):
    """niveau intégré EBU R128 mesuré par ffmpeg"""
    x = np.asarray(x, dtype=np.float32)
    canaux = 1 if x.ndim == 1 else x.shape[1]
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", str(SR), "-ac", str(canaux), "-i", "-",
                        "-af", "ebur128", "-f", "null", "-"], input=x.tobytes(), capture_output=True)
    m = re.findall(r"I:\s+(-?[\d.]+) LUFS", r.stderr.decode())
    return float(m[-1]) if m else -70.0

def a_lufs(x, cible):
    g = 10 ** ((cible - lufs(x)) / 20.0)
    y = x * g
    pk = np.abs(y).max()
    if pk > 0.95: y *= 0.95 / pk      # jamais d'écrêtage
    return y

def coupe_silence(x, seuil_db=-45.0, marge=0.004):
    m = np.abs(x if x.ndim == 1 else x.mean(1))
    s = m.max() * 10 ** (seuil_db / 20.0)
    idx = np.where(m > s)[0]
    if len(idx) == 0: return x
    a = max(0, idx[0] - int(marge * SR)); b = min(len(x), idx[-1] + int(0.02 * SR))
    return x[a:b]

def enveloppe(x, fin=0.03, debut=0.003):
    x = x.copy(); n = len(x)
    a = min(int(debut * SR), n // 4); b = min(int(fin * SR), n // 2)
    if a > 0:
        w = np.linspace(0, 1, a); x[:a] = (x[:a].T * w).T
    if b > 0:
        w = np.linspace(1, 0, b) ** 2; x[n - b:] = (x[n - b:].T * w).T
    return x

def boucle(x, fondu=3.0):
    """boucle sans couture : la fin se fond (puissance constante) dans le début"""
    F = int(fondu * SR)
    n = len(x)
    y = x[: n - F].copy()
    t = np.linspace(0, 1, F)
    fi = np.sin(t * np.pi / 2); fo = np.cos(t * np.pi / 2)
    if x.ndim == 2: fi = fi[:, None]; fo = fo[:, None]
    y[:F] = x[:F] * fi + x[n - F:] * fo
    return y

def stereo(x):
    """une prise mono en stéréo large : la voie droite est la même boucle décalée de moitié"""
    if x.ndim == 2: return x
    return np.stack([x, np.roll(x, len(x) // 2)], 1)

credits = []
def credit(fichier, titre, auteur, licence, lien, modif="coupé, niveau égalisé, réencodé"):
    credits.append({"fichier": fichier, "titre": titre, "auteur": auteur, "licence": licence, "lien": lien, "modif": modif})

K = SRC + "/kenney"
KI = K + "/kenney_impactsounds/Audio/"
KR = K + "/kenney_rpgaudio/Audio/"
KF = K + "/kenney_interfacesounds/Audio/"
CC = SRC + "/ccs/sound/CC-Sounds/"
MS = SRC + "/mod-sounds/"
NX = SRC + "/noixer/assets/"
AM = SRC + "/ambience/sounds/"
OUT = DST + "/assets/sons/"

# ------------------------------------------------------------------ pas
def pas(nom, fichiers, cible_rms=-20.0, traite=None):
    k = 0
    for f in fichiers:
        x = charge(f)
        x = coupe_silence(x)
        if traite: x = traite(x)
        x = filtre(x, "highpass", 45.0)
        x = x * (10 ** (cible_rms / 20.0) / rms_actif(x))
        pk = np.abs(x).max()
        if pk > 0.89: x *= 0.89 / pk
        x = enveloppe(x[: int(0.9 * SR)])
        ecrit(x, OUT + "pas/%s_%02d.ogg" % (nom, k), q=5)
        k += 1
    return k

n = {}
n["herbe"] = pas("herbe", [KI + "footstep_grass_%03d.ogg" % i for i in range(5)] + [CC + "plmove/walk_grass/walk_grass_%d.ogg" % i for i in (3, 4, 5, 6)])
credit("pas/herbe_00 à 04", "footstep_grass (Impact Sounds)", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds")
credit("pas/herbe_05 à 08", "pas dans l'herbe 151228, 151229, 151230, 151235", "Ashe Kirk", "CC0", "https://freesound.org/s/151229/")
n["terre"] = pas("terre", [KR + "footstep%02d.ogg" % i for i in range(10)], traite=lambda x: filtre(x, "lowpass", 6000.0))
credit("pas/terre_00 à 09", "footstep00-09 (RPG Audio)", "Kenney", "CC0", "https://www.kenney.nl/assets/rpg-audio", "coupé, adouci (passe-bas), niveau égalisé")
n["gravier"] = pas("gravier", [CC + "plmove/walk_t_gravel_%d.ogg" % i for i in range(1, 11)])
credit("pas/gravier_00 à 09", "pas sur le gravier 384871 à 384880", "ali_6868", "CC0", "https://freesound.org/s/384871/")
n["pierre"] = pas("pierre", [KI + "footstep_concrete_%03d.ogg" % i for i in range(5)] + [CC + "plmove/walk_t_rock_floor_%d.ogg" % i for i in (1, 2, 3, 4)], cible_rms=-19.0)
credit("pas/pierre_00 à 04", "footstep_concrete (Impact Sounds)", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds")
credit("pas/pierre_05 à 08", "pas sur la roche 197778 à 197781", "samulis", "CC0", "https://freesound.org/s/197781/")
n["bois"] = pas("bois", [KI + "footstep_wood_%03d.ogg" % i for i in range(5)] + [CC + "plmove/walk_t_floor/walk_t_floor_%d.ogg" % i for i in (4, 5, 6)])
credit("pas/bois_00 à 04", "footstep_wood (Impact Sounds)", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds")
credit("pas/bois_05 à 07", "pas sur un plancher 406747 à 406749", "kretopi", "CC0", "https://freesound.org/s/406749/")
n["sable"] = pas("sable", [MS + "sounds/sounds_node_step_sand.%d.ogg" % i for i in (1, 2, 3)] + [KI + "footstep_snow_%03d.ogg" % i for i in (1, 3)], traite=lambda x: filtre(x, "lowpass", 5200.0))
credit("pas/sable_00 à 02", "pas dans le sable 319224", "worthahep88", "CC0", "https://freesound.org/s/319224/")
credit("pas/sable_03 à 04", "footstep_snow (Impact Sounds), adouci", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds")
n["neige"] = pas("neige", [KI + "footstep_snow_%03d.ogg" % i for i in range(5)] + [MS + "sounds/sounds_node_step_snow.%d.ogg" % i for i in (1, 2, 3, 4, 5)])
credit("pas/neige_00 à 04", "footstep_snow (Impact Sounds)", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds")
credit("pas/neige_05 à 09", "pas dans la neige 94337", "Ryding", "CC0", "https://freesound.org/s/94337/")
n["eau"] = pas("eau", [CC + "plmove/walk_water_%d.ogg" % i for i in range(1, 11)] + [CC + "plmove/walk_t_water_sh_1.ogg"], cible_rms=-21.0)
credit("pas/eau_00 à 09", "pas dans l'eau 372518", "dawidwmika", "CC0", "https://freesound.org/s/372518/")
credit("pas/eau_10", "pas dans l'eau peu profonde 145242", "nathanaelj83", "CC0", "https://freesound.org/s/145242/")

# feuilles mortes : un pas dans l'herbe et un froissement de feuilles (deux prises CC0 mêlées)
fe = [charge(MS + "sounds_src/sounds_leaves_01.flac"), charge(MS + "sounds_src/sounds_leaves_02.flac")]
rng = np.random.default_rng(7)
k = 0
for i in range(8):
    g = coupe_silence(charge(KI + "footstep_grass_%03d.ogg" % (i % 5)))
    src = fe[i % 2]
    a = int(rng.uniform(0.05, max(0.06, len(src) / SR - 0.5)) * SR)
    f = src[a: a + int(0.42 * SR)].copy()
    f = f * np.exp(-np.linspace(0, 5.0, len(f)))
    L = max(len(g), len(f))
    m = np.zeros(L); m[:len(g)] += g / rms_actif(g) * 0.7; m[:len(f)] += f / rms_actif(f) * 0.55
    m = filtre(m, "highpass", 60.0)
    m = m * (10 ** (-20.0 / 20.0) / rms_actif(m)); pk = np.abs(m).max()
    if pk > 0.89: m *= 0.89 / pk
    ecrit(enveloppe(m), OUT + "pas/feuilles_%02d.ogg" % k); k += 1
n["feuilles"] = k
credit("pas/feuilles_00 à 07", "footstep_grass (Kenney, CC0) mêlé à « leaves » 362253 (DSOADigital, CC0)", "Kenney ; DSOADigital", "CC0", "https://freesound.org/s/362253/", "deux prises mêlées")

# boue : pas sur la terre et un petit bruit d'eau
w = coupe_silence(charge(CC + "plmove/walk_t_water_sh_1.ogg"))
k = 0
for i in range(6):
    g = coupe_silence(charge(KR + "footstep%02d.ogg" % (i * 1 + 2)))
    g = filtre(g, "lowpass", 3000.0)
    ww = filtre(w, "lowpass", 2500.0)
    L = max(len(g), len(ww) + 800)
    m = np.zeros(L); m[:len(g)] += g / rms_actif(g); m[600:600 + len(ww)] += ww / rms_actif(ww) * 0.5
    m = m * (10 ** (-21.0 / 20.0) / rms_actif(m)); pk = np.abs(m).max()
    if pk > 0.89: m *= 0.89 / pk
    ecrit(enveloppe(m), OUT + "pas/boue_%02d.ogg" % k); k += 1
n["boue"] = k
credit("pas/boue_00 à 05", "footstep (Kenney, CC0) et pas dans l'eau 145242 (nathanaelj83, CC0)", "Kenney ; nathanaelj83", "CC0", "https://freesound.org/s/145242/", "deux prises mêlées, passe-bas")

# ------------------------------------------------------------------ sabots (cheval) : coups isolés tirés de deux galops
def coups(f):
    x = charge(f)
    hop = 128; nn = 512
    fr = np.lib.stride_tricks.sliding_window_view(x, nn)[::hop]
    e = 20 * np.log10(np.sqrt((fr ** 2).mean(1)) + 1e-7)
    pk = e.max(); res = []; last = -1e9
    for i in range(4, len(e)):
        if e[i] > pk - 20 and e[i] - e[i - 4] > 8 and (i - last) * hop / SR > 0.1:
            res.append(i * hop); last = i
    out = []
    for a in res:
        s = max(0, a - int(0.008 * SR)); b = min(len(x), s + int(0.16 * SR))
        c = x[s:b].copy()
        if len(c) < int(0.1 * SR): continue
        out.append(c)
    return out
hits = coups(MS + "sounds/sounds_gallop_01.ogg") + coups(MS + "sounds/sounds_gallop_02.ogg")
hits = sorted(hits, key=lambda c: -rms_actif(c))[:12]
k = 0
for c in hits:
    c = filtre(c, "highpass", 50.0)
    c = c * (10 ** (-18.0 / 20.0) / rms_actif(c)); pk = np.abs(c).max()
    if pk > 0.89: c *= 0.89 / pk
    ecrit(enveloppe(c, fin=0.05), OUT + "sabots/mou_%02d.ogg" % k); k += 1
n["sabots_mou"] = k
credit("sabots/mou_00 à %02d" % (k - 1), "Horse Gallop 403025, 403026 (coups isolés)", "Alan McKinney (alanmcki)", "CC BY 3.0", "https://freesound.org/s/403026/", "coups de sabot découpés dans le galop, niveau égalisé")
# sur la pierre et le bois : chocs secs, plus graves (sabot ferré)
k = 0
for i in range(5):
    x = coupe_silence(charge(KI + "footstep_concrete_%03d.ogg" % i))
    for vit in (0.78, 0.9):
        y = signal.resample(x, int(len(x) / vit))
        y = filtre(y, "lowpass", 5000.0)
        y = y * (10 ** (-17.0 / 20.0) / rms_actif(y)); pk = np.abs(y).max()
        if pk > 0.89: y *= 0.89 / pk
        ecrit(enveloppe(y, fin=0.04), OUT + "sabots/dur_%02d.ogg" % k); k += 1
n["sabots_dur"] = k
credit("sabots/dur_00 à 09", "footstep_concrete (Impact Sounds), ralenti (plus grave)", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds", "ralenti, passe-bas")
k = 0
for i in range(5):
    x = coupe_silence(charge(KI + "impactPlank_medium_%03d.ogg" % i))
    y = signal.resample(x, int(len(x) / 0.85))
    y = y * (10 ** (-18.0 / 20.0) / rms_actif(y)); pk = np.abs(y).max()
    if pk > 0.89: y *= 0.89 / pk
    ecrit(enveloppe(y[: int(0.3 * SR)], fin=0.05), OUT + "sabots/bois_%02d.ogg" % k); k += 1
n["sabots_bois"] = k
credit("sabots/bois_00 à 04", "impactPlank_medium (Impact Sounds), ralenti", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds", "ralenti")

# ------------------------------------------------------------------ ambiances (boucles)
def amb(nom, f, cible, t0=0.0, duree=None, fondu=3.0, traite=None, mono=False, q=4):
    x = charge(f, 1 if mono else 2, t0, duree)
    if mono: x = stereo(x)
    if traite: x = traite(x)
    x = filtre(x, "highpass", 30.0)
    x = boucle(x, fondu)
    x = a_lufs(x, cible)
    ecrit(x.astype(np.float32), OUT + "ambiances/%s.ogg" % nom, q=q)
    return round(len(x) / SR, 1)

d = {}
d["jour"] = amb("jour", NX + "517042__sonidosreales245__forestday-bw-66.mp3", -26.0, 2.0, 140.0)
credit("ambiances/jour", "Forest day 517042 (oiseaux de la forêt)", "sonidosreales245", "CC0", "https://freesound.org/s/517042/", "bouclé, niveau égalisé")
d["nuit"] = amb("nuit", CC + "environment/weather/night/clear_night_1.ogg", -28.0, 0.5, 50.0, mono=True)
credit("ambiances/nuit", "Night ambience 275595 (insectes de la nuit)", "rsn267", "CC0", "https://freesound.org/s/275595/", "bouclé, élargi en stéréo, niveau égalisé")
d["nuit_eau"] = amb("nuit_eau", NX + "32655__greysound__frogsandcrickets-excerptb-jma-24bit-48k.mp3", -28.0, 0.5, 80.0)
credit("ambiances/nuit_eau", "Frogs and crickets 32655 (grenouilles et grillons)", "greysound", "CC0", "https://freesound.org/s/32655/", "bouclé, niveau égalisé")
# grillons : la prise de 6 s, répétée et doublée d'un second grillon un peu plus aigu (18 s, moins de redites)
def grillons():
    x = charge(MS + "sounds_src/sounds_cricket.flac")
    rng = np.random.default_rng(3)
    L = int(18.0 * SR)
    y = np.zeros((L, 2))
    for voie, (hauteur, gain, decal) in enumerate(((1.0, 1.0, 0.0), (1.035, 0.6, 2.7))):
        z = signal.resample(x, int(len(x) / hauteur))
        pos = int(decal * SR)
        while pos < L:
            n = min(len(z), L - pos)
            g = gain * rng.uniform(0.8, 1.1)
            w = np.ones(n); f = min(int(0.4 * SR), n // 2)
            w[:f] = np.linspace(0, 1, f); w[n - f:] = np.linspace(1, 0, f)
            y[pos:pos + n, voie] += z[:n] * w * g
            y[pos:pos + n, 1 - voie] += z[:n] * w * g * 0.55
            pos += n - f
    return y
x = boucle(grillons(), 1.0)
x = a_lufs(filtre(x, "highpass", 200.0), -27.0)
ecrit(x.astype(np.float32), OUT + "ambiances/grillons.ogg", q=4)
d["grillons"] = round(len(x) / SR, 1)
credit("ambiances/grillons", "Cricket 530477", "GB01", "CC0", "https://freesound.org/s/530477/", "répété, doublé d'une copie plus aiguë, bouclé")
d["vent"] = amb("vent", CC + "environment/weather/flurries.ogg", -27.0, 0.3, 34.5, mono=True)
credit("ambiances/vent", "Flurries 453167 (vent léger)", "florianreichelt", "CC0", "https://freesound.org/s/453167/", "bouclé, élargi en stéréo, niveau égalisé")
d["vent_fort"] = amb("vent_fort", CC + "environment/weather/WEATHER_SNOWSTORM.ogg", -24.0, 0.2, 28.0, mono=True)
credit("ambiances/vent_fort", "Snowstorm 473815 (vent fort)", "guyburns", "CC0", "https://freesound.org/s/473815/", "bouclé, élargi en stéréo, niveau égalisé")
d["vent_hurle"] = amb("vent_hurle", MS + "sounds_src/sounds_wind.flac", -25.0, 0.0, None, fondu=2.0)
credit("ambiances/vent_hurle", "Wind (bouclable) — OpenGameArt node 101110", "Jonathan Shaw (InspectorJ)", "CC BY 3.0", "https://opengameart.org/node/101110", "bouclé, niveau égalisé")
d["riviere"] = amb("riviere", NX + "155940__ali-k__small-waterfall-pentalofos-salonika-21-33-30-04.mp3", -24.0, 20.0, 64.0)
credit("ambiances/riviere", "Small waterfall 155940 (ruisseau)", "ali_k", "CC0", "https://freesound.org/s/155940/", "extrait bouclé, niveau égalisé")
d["fontaine"] = amb("fontaine", NX + "155940__ali-k__small-waterfall-pentalofos-salonika-21-33-30-04.mp3", -24.0, 120.0, 30.0, traite=lambda x: filtre(filtre(x, "highpass", 600.0), "lowpass", 7000.0))
credit("ambiances/fontaine", "Small waterfall 155940, filtré (filet d'eau)", "ali_k", "CC0", "https://freesound.org/s/155940/", "extrait bouclé, filtré")
d["mer"] = amb("mer", NX + "450755__florianreichelt__waves-of-hawaii.mp3", -24.0, 1.0, 90.0, fondu=4.0)
credit("ambiances/mer", "Waves of Hawaii 450755 (vagues)", "florianreichelt", "CC0", "https://freesound.org/s/450755/", "bouclé, niveau égalisé")
d["lac"] = amb("lac", NX + "450755__florianreichelt__waves-of-hawaii.mp3", -28.0, 30.0, 50.0, fondu=4.0, traite=lambda x: filtre(x, "lowpass", 900.0) * 1.0)
credit("ambiances/lac", "Waves of Hawaii 450755, très adouci (clapotis)", "florianreichelt", "CC0", "https://freesound.org/s/450755/", "extrait bouclé, passe-bas")
d["feu"] = amb("feu", NX + "433783__cagancelik__campfire.mp3", -24.0, 3.0, 40.0, fondu=2.0)
credit("ambiances/feu", "Campfire 433783 (feu de camp, braseros)", "cagancelik", "CC0", "https://freesound.org/s/433783/", "extrait bouclé, niveau égalisé")
d["torche"] = amb("torche", MS + "sounds_src/sounds_fire_crackle.flac", -24.0, 0.0, None, fondu=1.5, mono=True)
credit("ambiances/torche", "Fire crackle 499032", "16FThumaF", "CC0", "https://freesound.org/s/499032/", "bouclé")
d["grotte"] = amb("grotte", CC + "environment/ambient/underground.ogg", -27.0, 0.3, 34.0, mono=True)
credit("ambiances/grotte", "Underground ambience 421826", "Kinoton", "CC0", "https://freesound.org/s/421826/", "bouclé, élargi en stéréo, niveau égalisé")
d["foule"] = amb("foule", NX + "394290__epicwizard__bar-crowd-in-belgrade.mp3", -30.0, 1.0, 58.0, traite=lambda x: filtre(filtre(x, "lowpass", 2200.0), "highpass", 150.0))
credit("ambiances/foule", "Bar crowd in Belgrade 394290, filtré (rumeur lointaine)", "epicwizard", "CC0", "https://freesound.org/s/394290/", "bouclé, filtré pour n'en garder qu'une rumeur")
# cigales : quatre prises courtes enchaînées (fondus), en désordre, avec des variations de force (24 s)
def cigales():
    prises = [charge(MS + "sounds_src/sounds_cicada_%02d.flac" % i) for i in (3, 4, 6, 7)]
    rng = np.random.default_rng(5)
    L = int(24.0 * SR); y = np.zeros((L, 2)); pos = 0; voie = 0
    while pos < L:
        z = prises[rng.integers(0, 4)]
        n = min(len(z), L - pos); f = min(int(0.6 * SR), n // 2)
        w = np.ones(n); w[:f] = np.sin(np.linspace(0, np.pi / 2, f)); w[n - f:] = np.cos(np.linspace(0, np.pi / 2, f))
        g = rng.uniform(0.7, 1.05)
        y[pos:pos + n, voie] += z[:n] * w * g; y[pos:pos + n, 1 - voie] += z[:n] * w * g * 0.6
        pos += n - f; voie = 1 - voie
    return y
x = boucle(cigales(), 1.0)
x = a_lufs(filtre(x, "highpass", 300.0), -28.0)
ecrit(x.astype(np.float32), OUT + "ambiances/cigales.ogg", q=4)
d["cigales"] = round(len(x) / SR, 1)
credit("ambiances/cigales", "Cicadas 554120 (beau_rl), 321591 (macdaddyno1), 434330 (Ian Davies), 396809 (Jedo)", "beau_rl ; macdaddyno1 ; Ian Davies ; Jedo", "CC0", "https://freesound.org/s/434330/", "quatre prises enchaînées et bouclées")

# ------------------------------------------------------------------ bruits ponctuels
def pct(nom, f, cible_pk=-3.0, t0=0.0, duree=None, traite=None, seuil=-50.0):
    x = charge(f, 1, t0, duree)
    x = coupe_silence(x, seuil)
    if traite: x = traite(x)
    x = filtre(x, "highpass", 40.0)
    x = x * (10 ** (cible_pk / 20.0) / (np.abs(x).max() + 1e-9))
    ecrit(enveloppe(x, fin=0.08), OUT + "ponctuels/%s.ogg" % nom, q=4)

for i in (1, 2, 3):
    pct("oiseau_%d" % i, MS + "sounds_src/sounds_bird_%02d.flac" % i, -6.0)
credit("ponctuels/oiseau_1 à 3", "Bird Song (soundbible 340)", "Jc Guan", "CC0", "https://soundbible.com/340-Bird-Song.html")
for i in (1, 2, 3):
    pct("serin_%d" % i, MS + "sounds_src/sounds_canary_%02d.flac" % i, -8.0)
credit("ponctuels/serin_1 à 3", "Canary (MediaCollege)", "MediaCollege.com", "CC0", "https://www.mediacollege.com/downloads/sound-effects/animals/bird/")
pct("pic", MS + "sounds_src/sounds_woodpecker_peck.flac", -6.0)
credit("ponctuels/pic", "Woodpecker 66955", "Benboncan", "CC BY 3.0", "https://freesound.org/s/66955/")
pct("chouette", MS + "sounds_src/sounds_owl_hoot.flac", -5.0)
credit("ponctuels/chouette", "Owl hoot 398734", "Anthousai", "CC0", "https://freesound.org/s/398734/")
pct("loup", MS + "sounds_src/sounds_wolf_howl.flac", -4.0)
credit("ponctuels/loup", "Wolf howl 395192", "killyourpepe", "CC0", "https://freesound.org/s/395192/")
pct("coq", MS + "sounds_src/sounds_rooster.flac", -4.0)
credit("ponctuels/coq", "Rooster 269496", "poorenglishjuggler", "CC0", "https://freesound.org/s/269496/")
pct("chien", MS + "sounds_src/sounds_dog_bark.flac", -5.0)
credit("ponctuels/chien", "Dog bark 328730", "ivolipa", "CC0", "https://freesound.org/s/328730/")
pct("pigeon", MS + "sounds_src/sounds_pigeon.flac", -6.0)
credit("ponctuels/pigeon", "Pigeon 524345", "JavierSerrat", "CC0", "https://freesound.org/s/524345/")
pct("mouette_1", MS + "sounds_src/sounds_seagull_01.flac", -5.0)
pct("mouette_2", MS + "sounds_src/sounds_seagull_02.flac", -5.0)
credit("ponctuels/mouette_1 et 2", "Seagull 353416", "squashy555", "CC0", "https://freesound.org/s/353416/")
pct("mouettes", MS + "sounds_src/sounds_seagulls.flac", -5.0)
credit("ponctuels/mouettes", "Seagulls 462462", "Soojay", "CC0", "https://freesound.org/s/462462/")
pct("mouton", MS + "sounds_src/sounds_sheep_baa.flac", -5.0)
credit("ponctuels/mouton", "Sheep 414342", "mikewest", "CC0", "https://freesound.org/s/414342/")
pct("vache_1", MS + "sounds_src/sounds_cow_moo_01.flac", -5.0)
pct("vache_2", MS + "sounds_src/sounds_cow_moo_02.flac", -5.0)
credit("ponctuels/vache_1 et 2", "Cow moo 177253", "JosephSardin", "CC0", "https://freesound.org/s/177253/")
pct("chevre_1", MS + "sounds_src/sounds_goat_bleat_01.flac", -5.0)
pct("chevre_2", MS + "sounds_src/sounds_goat_bleat_02.flac", -5.0)
credit("ponctuels/chevre_1 et 2", "Ziegengatter (pdsounds)", "Stephan", "CC0", "https://pdsounds.org/")
pct("agneau", MS + "sounds_src/sounds_lamb.flac", -6.0)
credit("ponctuels/agneau", "Lamb 182509", "swiftoid", "CC0", "https://freesound.org/s/182509/")
pct("grenouille", MS + "sounds_src/sounds_frog.flac", -6.0)
credit("ponctuels/grenouille", "Frog 251495", "kayceemixer", "CC0", "https://freesound.org/s/251495/")
pct("arbre", MS + "sounds_src/sounds_tree_creak.flac", -6.0)
credit("ponctuels/arbre", "Tree creak 95262", "Department64", "CC0", "https://freesound.org/s/95262/")
pct("cloches", CC + "environment/ambient/church_bells.ogg", -3.0)
credit("ponctuels/cloches", "Church bells 563885", "Nox_Sound", "CC0", "https://freesound.org/s/563885/")
pct("cloche", MS + "sounds_src/sounds_church_bells_01.flac", -3.0, seuil=-60.0)
credit("ponctuels/cloche", "Church bells 371267", "Jonathan Shaw (InspectorJ)", "CC BY 3.0", "https://freesound.org/s/371267/")
for i in (1, 2):
    pct("goutte_%d" % i, AM + "drippingwater%d.ogg" % i, -6.0)
credit("ponctuels/goutte_1 et 2", "drippingwater (mod Dripping Water)", "kddekadenz", "CC0", "https://github.com/minetest-mirrors/ambience")
pct("chauves_souris", AM + "bats.ogg", -8.0)
credit("ponctuels/chauves_souris", "Bats in cave 616219", "SaloSensei", "CC0", "https://freesound.org/s/616219/")
pct("plouf", AM + "big_splash.ogg", -4.0)
credit("ponctuels/plouf", "big splash 442773", "qubodup", "CC0", "https://freesound.org/s/442773/")
pct("hennit", MS + "sounds/sounds_horse_neigh_02.ogg", -4.0)
credit("ponctuels/hennit", "Horse neigh 149024", "foxen10", "CC0", "https://freesound.org/s/149024/")
pct("ebroue_1", MS + "sounds/sounds_horse_snort_01.ogg", -6.0)
credit("ponctuels/ebroue_1", "Horse snort 184503", "madklown", "CC0", "https://freesound.org/s/184503/")
pct("ebroue_2", MS + "sounds/sounds_horse_snort_02.ogg", -6.0)
credit("ponctuels/ebroue_2", "Horse snort 475480", "0_ciz", "CC0", "https://freesound.org/s/475480/")
for i in (1, 2, 3):
    pct("grince_%d" % i, KR + "creak%d.ogg" % i, -8.0)
credit("ponctuels/grince_1 à 3", "creak (RPG Audio)", "Kenney", "CC0", "https://www.kenney.nl/assets/rpg-audio")
for i, j in enumerate((2, 4, 6, 8)):
    pct("brasse_%d" % (i + 1), CC + "plmove/walk_water_%d.ogg" % j, -6.0)
credit("ponctuels/brasse_1 à 4", "pas dans l'eau 372518 (brasses, remous de la barque)", "dawidwmika", "CC0", "https://freesound.org/s/372518/")
for nm, f in (("page", KR + "bookFlip1.ogg"), ("livre", KR + "bookOpen.ogg"), ("pieces", KR + "handleCoins.ogg"), ("porte_ouvre", KR + "doorOpen_1.ogg"), ("porte_ferme", KR + "doorClose_1.ogg"), ("tissu", KR + "cloth1.ogg")):
    pct(nm, f, -6.0)
credit("ponctuels/page, livre, pieces, porte_ouvre, porte_ferme, tissu", "RPG Audio", "Kenney", "CC0", "https://www.kenney.nl/assets/rpg-audio")
for i in (1, 2, 3):
    pct("forge_%d" % i, KI + "impactMetal_heavy_%03d.ogg" % i, -9.0)
credit("ponctuels/forge_1 à 3", "impactMetal_heavy (Impact Sounds)", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds")

# ------------------------------------------------------------------ interface
for nm, f, pk in (("clic", KF + "click_002.ogg", -8.0), ("survol", KF + "tick_002.ogg", -16.0), ("ouvrir", KF + "open_002.ogg", -9.0),
                  ("fermer", KF + "close_002.ogg", -9.0), ("valider", KF + "confirmation_002.ogg", -8.0), ("suite", KF + "select_002.ogg", -12.0)):
    pct(nm, f, pk, seuil=-60.0)
    os.replace(OUT + "ponctuels/%s.ogg" % nm, OUT + "interface/%s.ogg" % nm) if os.path.isdir(OUT + "interface") else (os.makedirs(OUT + "interface"), os.replace(OUT + "ponctuels/%s.ogg" % nm, OUT + "interface/%s.ogg" % nm))
credit("interface/*", "Interface Sounds", "Kenney", "CC0", "https://www.kenney.nl/assets/interface-sounds")

# ------------------------------------------------------------------ musiques
MUSIQUES = [
    ("titre", "ogg/Destiny.ogg", "Destiny", -19.0),
    ("campagne_1", "ogg/Familiar Roads.ogg", "Familiar Roads", -21.0),
    ("campagne_2", "ogg/The Forest Awakes.ogg", "The Forest Awakes", -21.0),
    ("campagne_3", "ogg/Crossroads.ogg", "Crossroads", -21.0),
    ("ville_1", "mp3/Home.mp3", "Home", -21.0),
    ("ville_2", "ogg/A Memory Away.ogg", "A Memory Away", -21.0),
    ("nuit_1", "mp3/Remember.mp3", "Remember", -23.0),
    ("donjon_1", "ogg/Deeper.ogg", "Deeper", -22.0),
    ("donjon_2", "mp3/The Haunting.mp3", "The Haunting", -22.0),
    ("mer_1", "mp3/Wild Waters.mp3", "Wild Waters", -21.0),
    ("mer_2", "mp3/Lost Islands.mp3", "Lost Islands", -21.0),
]
durees = {}
for nom, f, titre, cible in MUSIQUES:
    x = charge(MUS + "/" + f, 2)
    x = coupe_silence(x, -60.0)
    x = a_lufs(x, cible)
    x = enveloppe(x, fin=1.5, debut=0.01)
    ecrit(x.astype(np.float32), DST + "/assets/musique/%s.ogg" % nom, q=4)
    durees[nom] = round(len(x) / SR, 1)
    credit("musique/%s" % nom, "« %s »" % titre, "Tanner Helland", "CC BY 4.0", "https://github.com/tannerhelland/free-music", "niveau égalisé, réencodé")

# ------------------------------------------------------------------ inventaire et crédits
inv = {"pas": {k: v for k, v in n.items() if not k.startswith("sabots")},
       "sabots": {"mou": n["sabots_mou"], "dur": n["sabots_dur"], "bois": n["sabots_bois"]},
       "ambiances": d, "musiques": durees}
json.dump(inv, open(OUT + "sons.json", "w"), indent=1, ensure_ascii=False)
L = ["SONS ET MUSIQUES DE DRAKAINA TAIL (LA REFONTE)", "",
     "Tous les sons et toutes les musiques du jeu sont libres : domaine public (CC0) ou licence",
     "Creative Commons Attribution (CC BY), qui permet de les partager à condition de citer leurs auteurs.",
     "Merci à eux. Les fichiers ont été coupés, égalisés en niveau, bouclés et réencodés en Ogg Vorbis.", "",
     "Licences : CC0 1.0 https://creativecommons.org/publicdomain/zero/1.0/",
     "           CC BY 3.0 https://creativecommons.org/licenses/by/3.0/",
     "           CC BY 4.0 https://creativecommons.org/licenses/by/4.0/", ""]
for groupe, titre in (("musique", "MUSIQUES"), ("ambiances", "AMBIANCES"), ("pas", "PAS"), ("sabots", "SABOTS"), ("ponctuels", "BRUITS"), ("interface", "INTERFACE")):
    L.append("== " + titre)
    for c in credits:
        if c["fichier"].startswith(groupe):
            L.append("%s : %s, par %s (%s) — %s ; %s" % (c["fichier"], c["titre"], c["auteur"], c["licence"], c["lien"], c["modif"]))
    L.append("")
L += ["Sources des fichiers : Kenney (kenney.nl, CC0) ; Freesound (freesound.org) par les paquets libres",
      "CC-Sounds (github.com/Fris0uman/CDDA-Soundpacks), Sound Pack for Minetest (github.com/AntumMT/mod-sounds),",
      "noixer (github.com/abetusk/noixer) et Ambience Redo (github.com/minetest-mirrors/ambience), qui donnent",
      "l'auteur et la licence de chaque son ; musiques de Tanner Helland (tannerhelland.com/music, CC BY 4.0)."]
open(OUT + "CREDITS.txt", "w").write("\n".join(L) + "\n")
print(json.dumps(inv, ensure_ascii=False))
