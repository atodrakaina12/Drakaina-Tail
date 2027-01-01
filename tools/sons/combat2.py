#!/usr/bin/env python3
"""Sons du combat revus (3.1.0) : plus de sons synthétisés, plus de verre pour la glace, plus de cris d'animaux
accélérés pour les monstres ; des enregistrements CC0 à peine retouchés (hauteur entre 0,8 et 1,15).

    python3 tools/sons/combat2.py <dossier des sources> <dossier du projet> <paquet game-sound-effects>

Sources : Sound Pack for Minetest (AntumMT, CC0), Kenney (CC0), et le paquet npm game-sound-effects 0.2.6
(enregistrements CC0 d'OpenGameArt et de Freesound/FSD50K, sons Sci-fi de Kenney).
Réécrit assets/sons/combat/*.ogg, l'inventaire assets/sons/sons.json et la partie COMBAT de CREDITS.txt."""
import subprocess, sys, os, json, re, glob
import numpy as np
from scipy import signal

SR = 44100
SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/sons_src"
DST = sys.argv[2] if len(sys.argv) > 2 else "."
GSE = sys.argv[3] if len(sys.argv) > 3 else "/tmp/npm_dl/gse/package/public/sounds"
OUT = DST + "/assets/sons/combat/"
MS = SRC + "/mod-sounds/sounds/sounds_"
KI = SRC + "/kenney/kenney_impactsounds/Audio/"
KF = SRC + "/kenney/kenney_interfacesounds/Audio/"
KR = SRC + "/kenney/kenney_rpgaudio/Audio/"
OG = GSE + "/opengameart/"
FS = GSE + "/freesound/"


def charge(p, t0=0.0, duree=None, hauteur=1.0):
    cmd = ["ffmpeg", "-v", "quiet", "-ss", str(t0)]
    if duree: cmd += ["-t", str(duree / hauteur if hauteur > 0 else duree)]
    cmd += ["-i", p]
    if abs(hauteur - 1.0) > 1e-3: cmd += ["-af", "asetrate=%d,aresample=%d" % (int(SR * hauteur), SR)]
    cmd += ["-ac", "1", "-ar", str(SR), "-f", "f32le", "-"]
    r = subprocess.run(cmd, capture_output=True, check=True)
    return np.frombuffer(r.stdout, dtype=np.float32).astype(np.float64)


def ecrit(x, chemin, q=4):
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(q), chemin], input=np.clip(x, -1, 1).astype(np.float32).tobytes(), check=True)


def filtre(x, kind, f, ordre=2):
    return signal.sosfiltfilt(signal.butter(ordre, f, btype=kind, fs=SR, output="sos"), x)


def coupe(x, seuil_db=-45.0):
    m = np.abs(x)
    idx = np.where(m > m.max() * 10 ** (seuil_db / 20.0))[0]
    if len(idx) == 0: return x
    return x[max(0, idx[0] - int(0.003 * SR)): min(len(x), idx[-1] + int(0.02 * SR))]


def env(x, fin=0.08, debut=0.004):
    x = x.copy(); n = len(x)
    a = min(int(debut * SR), n // 4); b = min(int(fin * SR), n // 2)
    if a: x[:a] *= np.linspace(0, 1, a)
    if b: x[n - b:] *= np.linspace(1, 0, b) ** 2
    return x


def niveau(x, pk):
    return x * (10 ** (pk / 20.0) / (np.abs(x).max() + 1e-9))


def prepare(f, t0=0.0, duree=None, hauteur=1.0, passe_haut=60.0, seuil=-45.0):
    return filtre(coupe(charge(f, t0, duree, hauteur), seuil), "highpass", passe_haut)


faits = []
def son(nom, f, pk=-6.0, t0=0.0, duree=None, hauteur=1.0, fin=0.08, passe_haut=60.0, seuil=-45.0):
    ecrit(env(niveau(prepare(f, t0, duree, hauteur, passe_haut, seuil), pk), fin), OUT + nom + ".ogg")
    faits.append(nom)


def mixe(nom, couches, pk=-6.0, duree=None, fin=0.1):
    """couches : (fichier, gain dB, décalage s[, hauteur[, début s]])"""
    parts = []
    for c in couches:
        f, g, dec = c[0], c[1], c[2]
        h = c[3] if len(c) > 3 else 1.0
        t0 = c[4] if len(c) > 4 else 0.0
        x = niveau(prepare(f, t0, duree, h), 0.0) * 10 ** (g / 20.0)
        parts.append(np.concatenate([np.zeros(int(dec * SR)), x]))
    n = max(len(p) for p in parts)
    y = sum(np.pad(p, (0, n - len(p))) for p in parts)
    if duree: y = y[:int(duree * SR)]
    ecrit(env(niveau(y, pk), fin), OUT + nom + ".ogg")
    faits.append(nom)


for f in glob.glob(OUT + "*.ogg"): os.remove(f)
for f in glob.glob(OUT + "*.ogg.import"): os.remove(f)

# ------------------------------------------------------------------ gestes du mage
for i in range(4):
    son("souffle_%d" % (i + 1), MS + "woosh_%02d.ogg" % (i + 1), -10.0, hauteur=1.05, duree=0.5)
son("esquive_1", OG + "whoosh-4.mp3", -9.0, duree=0.6, fin=0.2)
son("esquive_2", MS + "woosh_02.ogg", -10.0, hauteur=0.92, duree=0.6, fin=0.2)
# le bâton qui touche : le bois du bâton et un coup sourd (plus de coup de poing)
for i in range(3):
    mixe("impact_%d" % (i + 1), [(KI + "impactWood_heavy_%03d.ogg" % i, 0.0, 0.0), (KI + "impactSoft_heavy_%03d.ogg" % (i + 1), -4.0, 0.0)], -5.0)
for i in range(3):
    son("aie_%d" % (i + 1), KI + "impactSoft_heavy_%03d.ogg" % ((i + 2) % 5), -7.0, passe_haut=45.0)
son("vide_1", KF + "error_004.ogg", -12.0, seuil=-60.0)
# monstre vaincu : un petit carillon, puis les joyaux
mixe("victoire_1", [(OG + "chime-3.mp3", 0.0, 0.0), (KR + "handleCoins.ogg", -9.0, 0.15)], -10.0, duree=1.1, fin=0.35)
mixe("victoire_2", [(OG + "chime-4.mp3", 0.0, 0.0), (KR + "handleCoins2.ogg", -9.0, 0.15)], -10.0, duree=1.1, fin=0.35)
# nouveau niveau : une pluie d'étincelles et une cloche claire
mixe("niveau_1", [(OG + "magic-2.mp3", 0.0, 0.0), (OG + "chime-2.mp3", -3.0, 0.08)], -5.0, duree=1.6, fin=0.5)
# à terre : un choc sourd, puis un souffle grave qui s'éteint
mixe("ko_1", [(OG + "ground_slam-1.mp3", 0.0, 0.0), (OG + "sting-4.mp3", -7.0, 0.12)], -6.0, duree=2.4, fin=1.0)
# l'incantation : un scintillement discret (enregistré)
for i, k in enumerate((1, 3, 4)):
    son("incantation_%d" % (i + 1), OG + "magic-%d.mp3" % k, -14.0, duree=0.6, fin=0.3)
for i, k in enumerate((2, 4, 5)):
    son("boire_%d" % (i + 1), OG + "drink-%d.mp3" % k, -9.0)

# ------------------------------------------------------------------ magies
for i in range(3):
    son("tir_feu_%d" % (i + 1), MS + "fireball_%02d.ogg" % (i + 1), -5.0, duree=1.2, fin=0.3)
    son("lance_feu_%d" % (i + 1), MS + "fireball_%02d.ogg" % (i + 1), -4.0, hauteur=0.88, duree=1.6, fin=0.4)
son("zone_feu_1", MS + "fireball_02.ogg", -3.0, hauteur=0.8, duree=2.0, fin=0.5)
for i in range(3):
    son("explosion_%d" % (i + 1), MS + "explosion_%02d.ogg" % (i + 1), -5.0, duree=1.4, fin=0.4)
son("frappe_feu_1", MS + "explosion_01.ogg", -2.5, duree=2.2, fin=0.6)
# glace : de la glace qui craque et se brise
son("tir_glace_1", OG + "ice-3.mp3", -7.0, duree=0.7, fin=0.25)
son("tir_glace_2", OG + "ice-4.mp3", -7.0, duree=0.7, fin=0.25)
son("lance_glace_1", OG + "ice-1.mp3", -5.0, duree=1.1, fin=0.35)
son("zone_glace_1", OG + "ice-2.mp3", -4.0, duree=1.6, fin=0.5)
mixe("frappe_glace_1", [(OG + "ice-1.mp3", 0.0, 0.0), (OG + "ground_slam-2.mp3", -4.0, 0.0)], -3.0, duree=1.3, fin=0.4)
# foudre : l'arc électrique, le tonnerre
for i in range(2):
    son("tonnerre_%d" % (i + 1), MS + "thunder_%02d.ogg" % (i + 1), -4.0, duree=2.0, fin=0.6)
son("zone_foudre_1", MS + "thunder_02.ogg", -3.0, duree=2.4, fin=0.6)
mixe("lance_foudre_1", [(OG + "electric-1.mp3", 0.0, 0.0, 1.0, 0.3), (MS + "thunder_01.ogg", -6.0, 0.15)], -3.0, duree=1.4, fin=0.4)
son("frappe_foudre_1", MS + "thunder_01.ogg", -2.0, hauteur=0.92, duree=2.6, fin=0.7)
# céleste : cloches et étincelles
son("tir_celeste_1", OG + "chime-1.mp3", -8.0, duree=0.9, fin=0.35)
son("tir_celeste_2", OG + "magic-5.mp3", -8.0, duree=0.8, fin=0.35)
son("zone_celeste_1", OG + "magic-2.mp3", -5.0, duree=1.1, fin=0.4)
son("lance_celeste_1", OG + "magic-4.mp3", -5.0, duree=1.2, fin=0.4)
mixe("frappe_celeste_1", [(OG + "chime-2.mp3", 0.0, 0.0), (OG + "ground_slam-3.mp3", -3.0, 0.0)], -3.0, duree=1.3, fin=0.5)
# ténèbres : souffles sombres
son("tir_tenebres_1", OG + "portal-4.mp3", -7.0, hauteur=0.92, duree=0.6, fin=0.25)
son("tir_tenebres_2", OG + "portal-4.mp3", -7.0, hauteur=0.85, duree=0.6, fin=0.25)
son("zone_tenebres_1", OG + "sting-4.mp3", -4.0, duree=1.8, fin=0.7)
son("lance_tenebres_1", OG + "portal-4.mp3", -4.0, hauteur=0.8, duree=0.8, fin=0.3)
son("frappe_tenebres_1", MS + "explosion_03.ogg", -2.5, hauteur=0.85, duree=2.2, fin=0.6)
son("tir_monstre_1", OG + "hiss-2.mp3", -11.0, duree=0.5, fin=0.2)

# ------------------------------------------------------------------ monstres : cri et attaque, sans accélérer les voix
M = {
    "loup": ((FS + "wolf_howl-1.mp3", 1.0, 1.8), (OG + "dog-3.mp3", 1.0, 0.5)),
    "renard": ((OG + "dog-5.mp3", 1.1, 0.5), (OG + "dog-2.mp3", 1.1, 0.5)),
    "cerf": ((MS + "horse_snort_01.ogg", 1.0, 1.0), (OG + "ground_slam-4.mp3", 1.0, 0.5)),
    "crabe": ((MS + "skeleton_bones.ogg", 1.1, 0.9), (OG + "squish-3.mp3", 1.0, 0.4)),
    "yeti": ((OG + "roar-1.mp3", 0.95, 1.6), (OG + "roar-4.mp3", 0.95, 0.8)),
    "chauve": ((MS + "bat_01.ogg", 1.0, 1.0), (MS + "bat_02.ogg", 1.0, 0.8)),
    "spectre": ((MS + "undead_moan_01.ogg", 1.0, 1.6), (MS + "undead_moan_03.ogg", 1.05, 0.9)),
    "squelette": ((MS + "skeleton_bones.ogg", 1.0, 1.0), (MS + "skeleton_bones.ogg", 0.9, 0.8)),
    "goule": ((OG + "zombie-1.mp3", 1.0, 1.4), (OG + "zombie-4.mp3", 1.0, 0.8)),
    "gobelin": ((MS + "laugh_evil_02.ogg", 1.15, 1.4), (OG + "zombie-5.mp3", 1.15, 0.6)),
    "brute": ((OG + "roar-2.mp3", 0.9, 1.6), (OG + "roar-5.mp3", 0.9, 0.8)),
    "gelee": ((OG + "squish-2.mp3", 0.95, 0.5), (OG + "squish-1.mp3", 0.95, 0.4)),
    "crapaud": ((MS + "frog.ogg", 1.0, 1.2), (OG + "frog-1.mp3", 1.0, 0.8)),
    "frelon": ((MS + "bee.ogg", 1.05, 1.2), (FS + "bee-1.mp3", 1.1, 0.7)),
    "raptor": ((OG + "roar-3.mp3", 1.1, 1.4), (OG + "hiss-3.mp3", 1.0, 0.6)),
    "dragon": ((OG + "roar-1.mp3", 0.82, 1.8), (OG + "roar-2.mp3", 0.85, 1.0)),
    "demon": ((MS + "laugh_evil_01.ogg", 0.88, 1.6), (OG + "roar-4.mp3", 0.85, 0.8)),
    "diablotin": ((MS + "laugh_evil_02.ogg", 1.15, 1.2), (OG + "hiss-4.mp3", 1.1, 0.6)),
    "brigand": ((MS + "laugh_evil_01.ogg", 1.0, 1.4), (OG + "breath-1.mp3", 1.0, 0.45)),
}
for nom, (cri, att) in M.items():
    son("m_%s_cri_1" % nom, cri[0], -6.0, hauteur=cri[1], duree=cri[2], fin=0.35)
    son("m_%s_attaque_1" % nom, att[0], -6.0, hauteur=att[1], duree=att[2], fin=0.15)

# ------------------------------------------------------------------ inventaire et crédits
inv_p = DST + "/assets/sons/sons.json"
inv = json.load(open(inv_p))
inv["combat"] = sorted(f[:-4] for f in os.listdir(OUT) if f.endswith(".ogg"))
json.dump(inv, open(inv_p, "w"), indent=1, ensure_ascii=False)
L = [
    "combat/souffle_1 à 4, esquive_2 : woosh (freesound 346373, 515625, 464697, 392591), par denao270, mrickey13, BranndyBottle, JuanD20 (CC0) — https://github.com/AntumMT/mod-sounds ; coupé, niveau égalisé, réencodé",
    "combat/impact_*, aie_* : Impact Sounds (impactWood, impactSoft), par Kenney (CC0) — https://www.kenney.nl/assets/impact-sounds ; mêlés, coupés, niveau égalisé, réencodés",
    "combat/vide_1 : Interface Sounds (error_004), par Kenney (CC0) — https://www.kenney.nl/assets/interface-sounds ; coupé, niveau égalisé, réencodé",
    "combat/victoire_1, 2 (les joyaux) : RPG Audio (handleCoins), par Kenney (CC0) — https://www.kenney.nl/assets/rpg-audio ; mêlés au carillon",
    "combat/tir_feu, lance_feu, zone_feu : fireball (freesound 105016, 346917, 346916), par Julien Matthey (CC0) — https://github.com/AntumMT/mod-sounds ; coupé, niveau égalisé, réencodé",
    "combat/explosion_1 à 3, frappe_feu, frappe_tenebres : explosion (freesound 514133, 401628, 398283), par JuveriSetila, studiomandragore, FlashTrauma (CC0) — https://github.com/AntumMT/mod-sounds ; coupé, niveau égalisé, réencodé",
    "combat/tonnerre_1, 2, zone_foudre, lance_foudre, frappe_foudre : thunder (freesound 399656, 475094), par bajko, Josh74000MC (CC0) — https://github.com/AntumMT/mod-sounds ; coupé, niveau égalisé, réencodé",
    "combat/m_* (en partie) : bat, undead moan, skeleton bones, evil laugh, frog, bee, horse snort (AntumDeluge, polymorpheva, kayceemixer, DrDufus, madklown…), par divers (CC0) — https://github.com/AntumMT/mod-sounds ; coupé, niveau égalisé, réencodé",
    "combat/incantation, *_celeste, *_glace, tir_tenebres, zone_tenebres, lance_tenebres, tir_monstre, boire, esquive_1, victoire (carillon), niveau, ko, m_* (rugissements, grognements, aboiements, gelées, sifflements) : "
    "enregistrements CC0 d'auteurs d'OpenGameArt (opengameart.org), réunis, coupés et égalisés dans le paquet npm game-sound-effects 0.2.6 (la liste des auteurs est dans son fichier more-sounds.json) ; coupés, mêlés, niveau égalisé, réencodés",
    "combat/m_loup_cri, m_frelon_attaque : enregistrements CC0 de Freesound (jeu de données FSD50K), dans le paquet npm game-sound-effects 0.2.6 ; coupés, niveau égalisé, réencodés",
]
cp = DST + "/assets/sons/CREDITS.txt"
txt = open(cp).read()
m = re.search(r"\n== COMBAT \(étape 14[^)]*\)\n(.*?)(?=\nSources des fichiers)", txt, flags=re.S)
musiques = [l for l in (m.group(1).split("\n") if m else []) if l.startswith("musique/")]
txt = re.sub(r"\n== COMBAT \(étape 14[^)]*\)\n.*?(?=\nSources des fichiers)", "", txt, flags=re.S)
bloc = "\n== COMBAT (étape 14 ; sons revus en 3.1.0)\n" + "\n".join(L + musiques) + "\n"
txt = txt.replace("\nSources des fichiers", bloc + "\nSources des fichiers", 1)
if "game-sound-effects (npm, CC0)" not in txt:
    txt = txt.replace("CC-Sounds (github.com/Fris0uman/CDDA-Soundpacks), Sound Pack for Minetest (github.com/AntumMT/mod-sounds),",
                      "CC-Sounds (github.com/Fris0uman/CDDA-Soundpacks), Sound Pack for Minetest (github.com/AntumMT/mod-sounds), game-sound-effects (npm, CC0),")
open(cp, "w").write(txt)
print(len(faits), "sons de combat écrits ;", len(inv["combat"]), "dans l'inventaire")
