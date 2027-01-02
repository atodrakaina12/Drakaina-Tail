#!/usr/bin/env python3
"""3.3.2 : à Magnélia, deux ponts partaient du même point de la rive nord et se croisaient. Le second (rue 4208, qui ne
faisait que traverser) est retiré : ponts.json, routes.json, et la trace « sous un pont » de routes.png."""
import json, math, numpy as np
from PIL import Image
M = 'assets/monde/'
P = json.load(open(M + 'ponts.json')); cible = [p for p in P['ponts'] if abs(p['a'][0] + 4307.27) < .1 and abs(p['a'][2] + 147.53) < .1]
if cible:
    b = cible[0]; P['ponts'].remove(b); json.dump(P, open(M + 'ponts.json', 'w'), ensure_ascii=False, indent=0)
    R = json.load(open(M + 'routes.json')); n = len(R['routes'])
    R['routes'] = [r for r in R['routes'] if not (len(r['points']) == 2 and abs(r['points'][0][0] + 4304.6) < .1 and abs(r['points'][1][0] + 4330.9) < .1)]
    json.dump(R, open(M + 'routes.json', 'w')); print('routes', n, '->', len(R['routes']))
    im = np.asarray(Image.open(M + 'routes.png')).copy(); k = 0
    def d(x, z, a, c):
        u = np.array([c[0] - a[0], c[2] - a[2]]); t = np.clip(((x - a[0]) * u[0] + (z - a[2]) * u[1]) / (u @ u), -.12, 1.12); return math.hypot(x - a[0] - t * u[0], z - a[2] - t * u[1])
    A = [p for p in P['ponts'] if abs(p['a'][0] + 4339.62) < .1][0]
    for j in range(2010, 2040):
        for i in range(1490, 1530):
            x, z = i * 8 - 16384, j * 8 - 16384
            if im[j, i, 3] == 175 and d(x, z, b['a'], b['b']) < 9 and d(x, z, A['a'], A['b']) > 7.5: im[j, i, 3] = 15; k += 1
    Image.fromarray(im, 'RGBA').save(M + 'routes.png', optimize=True); print('points effacés', k)
