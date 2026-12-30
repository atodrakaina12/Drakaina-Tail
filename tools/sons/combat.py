#!/usr/bin/env python3
"""Sons et musiques du combat (étape 14), à lancer après preparer.py :
  python3 tools/sons/combat.py <dossier des sources> <dossier du projet> <dossier des musiques>
Sources libres : Sound Pack for Minetest (AntumMT, sons CC0 de Freesound, MediaCollege, OpenGameArt), Kenney (CC0),
musiques de combat de Tanner Helland (CC BY 4.0). Quelques sons de magie sont synthétisés ici (aucune licence).
Écrit assets/sons/combat/*.ogg, assets/musique/combat_*.ogg et boss_1.ogg, et ajoute la partie COMBAT de CREDITS.txt."""
import subprocess, sys, os, json, re
import numpy as np
from scipy import signal

SR = 44100
SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/sons_src"
DST = sys.argv[2] if len(sys.argv) > 2 else "."
MUS = sys.argv[3] if len(sys.argv) > 3 else "/tmp/musique_src/free-music"
OUT = DST + "/assets/sons/combat/"
MS = SRC + "/mod-sounds/sounds/sounds_"
KI = SRC + "/kenney/kenney_impactsounds/Audio/"
KF = SRC + "/kenney/kenney_interfacesounds/Audio/"
KJ = SRC + "/kenney/kenney_musicjingles/Audio/"
KR = SRC + "/kenney/kenney_rpgaudio/Audio/"
rng = np.random.default_rng(14)

def charge(p, t0=0.0, duree=None, hauteur=1.0, canaux=1):
    cmd = ["ffmpeg", "-v", "quiet", "-ss", str(t0)]
    if duree: cmd += ["-t", str(duree)]
    cmd += ["-i", p]
    if abs(hauteur - 1.0) > 1e-3: cmd += ["-af", "asetrate=%d,aresample=%d" % (int(SR * hauteur), SR)]
    cmd += ["-ac", str(canaux), "-ar", str(SR), "-f", "f32le", "-"]
    r = subprocess.run(cmd, capture_output=True, check=True)
    x = np.frombuffer(r.stdout, dtype=np.float32).astype(np.float64)
    return x.reshape(-1, canaux) if canaux > 1 else x

def ecrit(x, chemin, q=4):
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    x = np.asarray(x, dtype=np.float32)
    canaux = 1 if x.ndim == 1 else x.shape[1]
    subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(canaux), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(q), chemin], input=np.clip(x, -1, 1).astype(np.float32).tobytes(), check=True)

def filtre(x, kind, f, ordre=2):
    return signal.sosfiltfilt(signal.butter(ordre, f, btype=kind, fs=SR, output="sos"), x, axis=0)

def coupe(x, seuil_db=-45.0):
    m = np.abs(x if x.ndim == 1 else x.mean(1))
    idx = np.where(m > m.max() * 10 ** (seuil_db / 20.0))[0]
    if len(idx) == 0: return x
    return x[max(0, idx[0] - int(0.003 * SR)): min(len(x), idx[-1] + int(0.02 * SR))]

def env(x, fin=0.06, debut=0.003):
    x = x.copy(); n = len(x)
    a = min(int(debut * SR), n // 4); b = min(int(fin * SR), n // 2)
    wa = np.linspace(0, 1, a); wb = np.linspace(1, 0, b) ** 2
    if x.ndim == 2: wa = wa[:, None]; wb = wb[:, None]
    if a: x[:a] *= wa
    if b: x[n - b:] *= wb
    return x

def niveau(x, pk):
    return x * (10 ** (pk / 20.0) / (np.abs(x).max() + 1e-9))

credits = []
def credit(fichier, titre, auteur, licence, lien, modif="coupé, niveau égalisé, réencodé"):
    credits.append("%s : %s, par %s (%s) — %s ; %s" % (fichier, titre, auteur, licence, lien, modif))

def son(nom, f, pk=-3.0, t0=0.0, duree=None, hauteur=1.0, fin=0.08, passe_haut=60.0, seuil=-45.0):
    x = coupe(charge(f, t0, duree, hauteur), seuil)
    x = filtre(x, "highpass", passe_haut)
    ecrit(env(niveau(x, pk), fin), OUT + nom + ".ogg")

def synth(nom, x, pk=-4.0):
    ecrit(env(niveau(filtre(x, "highpass", 40.0), pk), 0.05), OUT + nom + ".ogg")

def t(d): return np.arange(int(d * SR)) / SR

# ------------------------------------------------------------------ gestes du mage
for i in range(4):
    son("souffle_%d" % (i + 1), MS + "woosh_%02d.ogg" % (i + 1), -8.0, hauteur=1.15, duree=0.6)
credit("combat/souffle_1 à 4", "woosh (freesound 346373, 515625, 464697, 392591)", "denao270, mrickey13, BranndyBottle, JuanD20", "CC0", "https://github.com/AntumMT/mod-sounds")
son("esquive_1", MS + "woosh_02.ogg", -9.0, hauteur=0.8, duree=0.7)
credit("combat/esquive_1", "woosh (freesound 515625)", "mrickey13", "CC0", "https://freesound.org/s/515625/")
for i in range(3):
    son("impact_%d" % (i + 1), KI + "impactPunch_heavy_%03d.ogg" % i, -4.0)
    son("aie_%d" % (i + 1), KI + "impactPunch_medium_%03d.ogg" % (i + 2), -6.0, hauteur=0.85)
credit("combat/impact_*, aie_*", "Impact Sounds (impactPunch)", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds")
son("vide_1", KF + "error_004.ogg", -10.0, seuil=-60.0)
credit("combat/vide_1", "Interface Sounds (error_004)", "Kenney", "CC0", "https://www.kenney.nl/assets/interface-sounds")
son("victoire_1", KR + "handleCoins.ogg", -9.0)
son("victoire_2", KR + "handleCoins2.ogg", -9.0)
credit("combat/victoire_1, 2", "RPG Audio (handleCoins)", "Kenney", "CC0", "https://www.kenney.nl/assets/rpg-audio")
son("niveau_1", KJ + "Steel jingles/jingles_STEEL00.ogg", -5.0, seuil=-60.0, fin=0.3, passe_haut=40.0)
son("ko_1", KJ + "Sax jingles/jingles_SAX07.ogg", -6.0, seuil=-60.0, fin=0.4, passe_haut=40.0)
credit("combat/niveau_1, ko_1", "Music Jingles (STEEL00, SAX07)", "Kenney", "CC0", "https://www.kenney.nl/assets/music-jingles")

# ------------------------------------------------------------------ magies
for i in range(3):
    son("tir_feu_%d" % (i + 1), MS + "fireball_%02d.ogg" % (i + 1), -4.0, duree=1.4)
    son("lance_feu_%d" % (i + 1), MS + "fireball_%02d.ogg" % (i + 1), -3.0, hauteur=0.75, duree=1.8)
son("zone_feu_1", MS + "fireball_02.ogg", -2.0, hauteur=0.6, duree=2.2)
credit("combat/tir_feu, lance_feu, zone_feu", "fireball (freesound 105016, 346917, 346916)", "Julien Matthey", "CC0", "https://github.com/AntumMT/mod-sounds")
for i in range(3):
    son("explosion_%d" % (i + 1), MS + "explosion_%02d.ogg" % (i + 1), -4.0, duree=1.6, fin=0.4)
son("frappe_feu_1", MS + "explosion_01.ogg", -1.5, duree=2.5, fin=0.6)
son("frappe_celeste_1", MS + "explosion_02.ogg", -2.0, hauteur=1.25, duree=2.0, fin=0.5)
son("frappe_tenebres_1", MS + "explosion_03.ogg", -1.5, hauteur=0.7, duree=2.5, fin=0.6)
credit("combat/explosion_1 à 3, frappe_feu, frappe_celeste, frappe_tenebres", "explosion (freesound 514133, 401628, 398283)", "JuveriSetila, studiomandragore, FlashTrauma", "CC0", "https://github.com/AntumMT/mod-sounds")
for i in range(2):
    son("tonnerre_%d" % (i + 1), MS + "thunder_%02d.ogg" % (i + 1), -3.0, duree=2.2, fin=0.6)
son("zone_foudre_1", MS + "thunder_02.ogg", -2.0, duree=2.6, fin=0.6)
son("lance_foudre_1", MS + "thunder_01.ogg", -2.0, hauteur=1.2, duree=1.6, fin=0.4)
son("frappe_foudre_1", MS + "thunder_01.ogg", -1.0, hauteur=0.85, duree=2.8, fin=0.7)
credit("combat/tonnerre_1, 2, zone_foudre, lance_foudre, frappe_foudre", "thunder (freesound 399656, 475094)", "bajko, Josh74000MC", "CC0", "https://github.com/AntumMT/mod-sounds")
for i, k in enumerate((0, 2, 4)):
    son("tir_glace_%d" % (i + 1), KI + "impactGlass_light_%03d.ogg" % k, -6.0, hauteur=1.1)
son("lance_glace_1", KI + "impactGlass_medium_001.ogg", -4.0)
son("zone_glace_1", KI + "impactGlass_heavy_002.ogg", -3.0, hauteur=0.8)
son("frappe_glace_1", KI + "impactGlass_heavy_004.ogg", -2.0, hauteur=0.65)
credit("combat/tir_glace, lance_glace, zone_glace, frappe_glace", "Impact Sounds (impactGlass)", "Kenney", "CC0", "https://www.kenney.nl/assets/impact-sounds")

# sons synthétisés : incantation, magie céleste (cloches), ténèbres (souffle grave), potion (bulles), tir des monstres
def cloches(notes, d=1.2, ecart=0.07):
    x = np.zeros(int((d + ecart * len(notes)) * SR))
    for k, f in enumerate(notes):
        tt = t(d); a = int(k * ecart * SR)
        s = sum(np.sin(2 * np.pi * f * r * tt) * g * np.exp(-tt * (3.5 + r)) for r, g in ((1.0, 1.0), (2.76, 0.45), (5.4, 0.2), (8.93, 0.08)))
        x[a:a + len(tt)] += s
    return x
def souffle_sombre(d=1.0, f0=90.0):
    tt = t(d)
    bruit = filtre(rng.standard_normal(len(tt)), "lowpass", 700.0)
    grave = np.sin(2 * np.pi * (f0 - 30 * tt / d) * tt) * 0.6
    return (bruit * 0.6 + grave) * np.sin(np.pi * tt / d) ** 0.7
def incantation(d=0.6, hauteur=1.0):
    tt = t(d)
    f = (520 + 900 * (tt / d) ** 1.5) * hauteur
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) * 0.5 + np.sin(ph * 2.01) * 0.25 + np.sin(ph * 3.02) * 0.12
    sc = filtre(rng.standard_normal(len(tt)), "bandpass", [3000.0, 9000.0]) * 0.25
    return (s + sc) * np.minimum(1, tt / 0.06) * np.exp(-((tt - d * 0.6) / (d * 0.5)) ** 2)
synth("incantation_1", incantation(0.6, 1.0), -10.0)
synth("incantation_2", incantation(0.55, 1.2), -10.0)
synth("tir_celeste_1", cloches([1320, 1760, 2093], 0.8, 0.05), -6.0)
synth("tir_celeste_2", cloches([1568, 2093, 2637], 0.8, 0.05), -6.0)
synth("zone_celeste_1", cloches([784, 988, 1175, 1568, 1976, 2349], 1.4, 0.09), -4.0)
synth("lance_celeste_1", cloches([2093, 1568, 2637, 3136], 1.0, 0.04), -4.0)
synth("tir_tenebres_1", souffle_sombre(0.8, 110.0), -5.0)
synth("tir_tenebres_2", souffle_sombre(0.7, 95.0), -5.0)
synth("zone_tenebres_1", souffle_sombre(1.6, 70.0), -3.0)
synth("lance_tenebres_1", souffle_sombre(1.0, 140.0), -3.0)
synth("tir_monstre_1", souffle_sombre(0.6, 160.0), -8.0)
def bulles(d=0.7):
    x = np.zeros(int(d * SR))
    for k in range(9):
        a = int(rng.uniform(0, d - 0.08) * SR); f = rng.uniform(380, 950); tt = t(0.06)
        x[a:a + len(tt)] += np.sin(2 * np.pi * f * (1 + 2.5 * tt) * tt) * np.exp(-tt * 55)
    return x + cloches([1046, 1318], 0.5, 0.12)[:len(x)] * 0.25
synth("boire_1", bulles(), -9.0)
credit("combat/incantation, *_celeste (sauf frappe), *_tenebres (sauf frappe), tir_monstre, boire", "sons synthétisés pour le jeu", "Drakaina Tail", "CC0", "tools/sons/combat.py", "créés ici")

# ------------------------------------------------------------------ monstres : cri et attaque
M = {
    "loup": (["tiger_snarl_02", 1.35], ["tiger_snarl_03", 1.45]), "renard": (["tiger_snarl_04", 1.8], ["tiger_snarl_02", 1.9]),
    "cerf": (["lion_bellow", 1.6], ["bear_01", 1.5]), "crabe": (["skeleton_bones", 1.4], ["skeleton_bones", 1.1]),
    "yeti": (["gorilla_roar", 0.9], ["gorilla_snarl_01", 0.85]), "chauve": (["bat_01", 1.0], ["bat_02", 1.0]),
    "spectre": (["undead_moan_01", 1.1], ["undead_moan_03", 1.25]), "squelette": (["skeleton_bones", 1.0], ["skeleton_bones", 0.85]),
    "goule": (["zombie_growl_01", 1.0], ["zombie_damage", 1.0]), "gobelin": (["laugh_evil_02", 1.45], ["gorilla_grunt", 1.6]),
    "brute": (["gorilla_snarl_02", 0.8], ["gorilla_grunt", 0.85]), "gelee": (["frog", 0.6], ["frog", 0.7]),
    "crapaud": (["frog", 0.9], ["frog", 1.0]), "frelon": (["bee", 1.2], ["bee", 1.4]), "raptor": (["tiger_snarl_04", 1.15], ["tiger_snarl_03", 1.25]),
    "dragon": (["lion_bellow", 0.65], ["bear_02", 0.8]), "demon": (["laugh_evil_01", 0.75], ["gorilla_snarl_03", 0.75]),
    "diablotin": (["laugh_evil_02", 1.6], ["gorilla_snarl_01", 1.6]), "brigand": (["laugh_evil_01", 1.0], ["gorilla_grunt", 1.25]),
}
for nom, (cri, att) in M.items():
    son("m_%s_cri_1" % nom, MS + cri[0] + ".ogg", -4.0, hauteur=cri[1], duree=1.6, fin=0.3)
    son("m_%s_attaque_1" % nom, MS + att[0] + ".ogg", -5.0, hauteur=att[1], duree=0.9, fin=0.2)
credit("combat/m_*", "tiger snarl (schots), lion bellow (felix.blume), bear (U.S. Fish & Wildlife Service), gorilla (J0ck0, MediaCollege), "
       "bat (polymorpheva), undead moan et skeleton bones et evil laugh (AntumDeluge), zombie (Under7dude), frog (kayceemixer), bee (DrDufus)",
       "divers", "CC0", "https://github.com/AntumMT/mod-sounds", "coupé, hauteur changée, niveau égalisé, réencodé")

# ------------------------------------------------------------------ musiques de combat
def lufs(x):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", "ebur128", "-f", "null", "-"],
                       input=np.asarray(x, dtype=np.float32).tobytes(), capture_output=True)
    m = re.findall(r"I:\s+(-?[\d.]+) LUFS", r.stderr.decode())
    return float(m[-1]) if m else -70.0
durees = {}
for nom, f, titre in (("combat_1", "Assault on Mist Castle", "Assault on Mist Castle"), ("combat_2", "Defiance", "Defiance"),
                      ("combat_3", "Retribution", "Retribution"), ("boss_1", "Dark Knight", "Dark Knight")):
    x = charge(MUS + "/ogg/%s.ogg" % f, canaux=2)
    x = coupe(x, -60.0)
    g = 10 ** ((-20.0 - lufs(x)) / 20.0); x = x * g
    if np.abs(x).max() > 0.95: x *= 0.95 / np.abs(x).max()
    x = env(x, 1.5, 0.01)
    ecrit(x, DST + "/assets/musique/%s.ogg" % nom, q=4)
    durees[nom] = round(len(x) / SR, 1)
    credit("musique/%s" % nom, "« %s »" % titre, "Tanner Helland", "CC BY 4.0", "https://github.com/tannerhelland/free-music", "niveau égalisé, réencodé")

# ------------------------------------------------------------------ inventaire et crédits
inv_p = DST + "/assets/sons/sons.json"
inv = json.load(open(inv_p))
inv["musiques"].update(durees)
inv["combat"] = sorted(f[:-4] for f in os.listdir(OUT) if f.endswith(".ogg"))
json.dump(inv, open(inv_p, "w"), indent=1, ensure_ascii=False)
cp = DST + "/assets/sons/CREDITS.txt"
txt = open(cp).read()
txt = re.sub(r"\n== COMBAT \(étape 14\)\n.*?(?=\nSources des fichiers)", "", txt, flags=re.S)
bloc = "\n== COMBAT (étape 14)\n" + "\n".join(credits) + "\n"
txt = txt.replace("\nSources des fichiers", bloc + "\nSources des fichiers", 1)
open(cp, "w").write(txt)
print(len(inv["combat"]), "sons de combat ;", durees)
