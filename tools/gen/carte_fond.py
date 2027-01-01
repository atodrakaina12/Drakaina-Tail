#!/usr/bin/env python3
"""Fond de la carte du jeu (M), sans noms : relief et milieux (carte.py --fond 4096), routes, rues et ponts.
Le jeu écrit lui-même les noms (assets/ui/carte_noms.json et les lieux), nets à tous les zooms.

    python3 carte.py /tmp/monde /tmp/carte_out --fond 4096
    python3 carte_fond.py /tmp/carte_out/carte_fond_4096.png
"""
import sys, os, json
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.normpath(os.path.join(HERE, '..', '..'))
WORLD = 32768.0; HALF = WORLD / 2
fond = Image.open(sys.argv[1]).convert('RGB')
K = 2
big = fond.resize((fond.width * K, fond.height * K), Image.BICUBIC)
dr = ImageDraw.Draw(big)
sm = big.width / WORLD
routes = json.load(open(os.path.join(PROJ, 'assets', 'monde', 'routes.json')))['routes']
ponts = json.load(open(os.path.join(PROJ, 'assets', 'monde', 'ponts.json')))['ponts']
def pts(r, pas):
    P = [((p[0] + HALF) * sm, (p[2] + HALF) * sm) for p in r['points']]
    return P[::pas] + [P[-1]]
# rues des villes, fines et sombres
for r in routes:
    if r.get('ville'):
        dr.line(pts(r, 1), fill=(78, 68, 60), width=2)
# routes du royaume : grandes routes rouges bordées de clair, routes brunes, sentiers en pointillés
for cl, col, w in ((3, (96, 82, 62), 3), (2, (128, 84, 40), 4), (1, (128, 30, 22), 6)):
    for r in routes:
        if r['classe'] != cl or r.get('ville'): continue
        P = pts(r, 2)
        if cl == 1: dr.line(P, fill=(238, 218, 176), width=w + 4, joint='curve')
        if cl == 3:
            for i in range(0, len(P) - 1, 4): dr.line(P[i:i + 3], fill=col, width=w)
        else:
            dr.line(P, fill=col, width=w, joint='curve')
for p in ponts:
    a = ((p['a'][0] + HALF) * sm, (p['a'][2] + HALF) * sm); b = ((p['b'][0] + HALF) * sm, (p['b'][2] + HALF) * sm)
    dr.line([a, b], fill=(34, 28, 22), width=8)
carte = big.resize(fond.size, Image.LANCZOS)
sortie = os.path.join(PROJ, 'assets', 'ui', 'carte_fond.jpg')
carte.save(sortie, quality=90, optimize=True)
# noms des régions et des eaux (les lieux, le jeu les a déjà)
roy = json.load(open(os.path.join(HERE, 'royaume.json')))
noms = {'regions': [{k: r[k] for k in ('n', 'u', 'v', 'lv', 'mont', 'mer') if k in r} for r in roy['regions']],
        'eaux': [{k: e[k] for k in ('n', 'u', 'v', 'mer', 'vertical') if k in e} for e in roy['eaux']]}
json.dump(noms, open(os.path.join(PROJ, 'assets', 'ui', 'carte_noms.json'), 'w'), ensure_ascii=False, indent=1)
print(sortie, os.path.getsize(sortie) // 1024, 'Ko ;', len(noms['regions']), 'régions,', len(noms['eaux']), 'eaux')
