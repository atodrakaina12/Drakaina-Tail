#!/usr/bin/env python3
"""Compare les fichiers importés du projet avec le contenu du paquet publié : rien ne doit manquer."""
import os, sys, fnmatch
projet, liste = sys.argv[1], sys.argv[2]
pck = set(l.strip().replace('res://', '') for l in open(liste) if l.strip())
exclus = ['assets/hd/*', 'tools/*', 'scripts/outils/*', 'scenes/outils/*']
manque = []
for dp, dn, fn in os.walk(projet):
    dn[:] = [d for d in dn if not d.startswith('.') and not os.path.exists(os.path.join(dp, d, '.gdignore'))]
    for f in fn:
        p = os.path.relpath(os.path.join(dp, f), projet)
        if any(fnmatch.fnmatch(p, e) for e in exclus) or not f.endswith('.import'):
            continue
        if p not in pck:
            manque.append(p)
print("paquet : %d fichiers ; importés absents : %d" % (len(pck), len(manque)))
for m in manque[:30]:
    print("  ABSENT", m)
print("TEST PAQUET : " + ("OK" if not manque and len(pck) > 100 else "ÉCHEC"))
