#!/usr/bin/env python3
"""Meubles (Polyfork, CC BY 4.0, paquets npm pengcut-models-*) et matières (Poly Haven / ambientCG, CC0, paquet fitout-assets).
    python3 tools/interieur/preparer.py <dossier pengcut> <matières extraites> <library.json de fitout>"""
import sys, os, json, shutil
PC, MAT, LIB = sys.argv[1:4]
OUT = 'assets/interieur/'
M = dict(l.split('=') for l in """lit=bed-6e10e8 lit_grand=hotel-king-bed-c15761 chevet=bedside-table-740c6b armoire=wardrobe-f3b2f2 commode=chest-of-drawers-cbe3e7
miroir=dressing-mirror-7c0871 fauteuil=armchair-980c7c sofa=sofa-9c0e7e table=dining-table-7af83a treteaux=timber-trestle-table-024d88 longue=fonda-long-table-e4aff2
guéridon=kafeneio-table-6d2b91 chaise=painted-taverna-chair-f4e97e chaise2=dining-chair-530532 tabouret=bar-stool-878f03 banc=wooden-bench-661da4 banc_long=plank-bench-c46528
tapis=area-rug-5c56e2 tapis_long=wool-rug-ab2bd1 biblio=alcove-bookcase-83894d rouleaux=scroll-rack-f465dd lutrin=chained-book-lectern-381597 bureau=office-desk-021eb3
comptoir=grand-front-desk-run-84d70a clefs=pigeonhole-key-wall-7e7a35 piano=saloon-upright-piano-4b9c64 harpe=gilded-harp-f32566 four=clay-bread-oven-860b06
cuisine=base-cabinet-run-71d050 etagere=open-kitchen-shelf-f751de placard=wall-cabinet-run-cc0425 cocotte=camp-dutch-oven-843dda chaudron=cauldron-on-coals-ddbab6
tonneau=oak-barrel-b65311 tonneau2=wooden-barrel-ab50ca caisse=wooden-crate-e46521 caisse2=timber-crate-ba0739 sac=grain-sack-401d96 panier=basket-of-produce-7420cf
corbeille=woven-storage-basket-983d80 pain=bread-loaf-0e0ab5 fromage=cheese-wedge-a5c99b pomme=apple-b15012 vin=wine-bottle-75a822 chope=office-mug-8afee0 gateau=layer-cake-45d142
lustre=iron-chandelier-1337dc lustre_cristal=crystal-chandelier-55d279 lanterne=table-candle-lantern-a7b5af bougies=candle-spike-cluster-d7c566 applique=wall-torch-sconce-6ddb52
plante=floor-houseplant-8fad17 herbes=table-herb-pot-3c0cf4 olivier=potted-olive-tree-7eee05 enclume=anvil-1286cb trempe=quench-barrel-0c78fd outils=tool-rack-f77b81
ratelier=weapon-rack-082d7f armure=armour-stand-3d77c4 ecu=heater-shield-c51b76 marteau=war-hammer-656ffd epee=arming-sword-401972 alchimie=alchemy-workbench-117b73 potion=potion-bottle-099ad7
flacon=alchemy-flask-b1b4fb grimoire=spellbook-1e8dfe cristaux=crystal-cluster-78f2d7 rune=glowing-rune-stone-5a5558 autel=stone-altar-8f3a0a statue=standing-knight-statue-8bdcc9
statue_anges=cathedral-statue-base trone=looted-gilded-throne-008fc3 tombeau=stone-sarcophagus-cc96a4 gisant=carved-knight-effigy-900a64 coffre=treasure-chest-58da92 tresor=overflowing-treasure-chest-3d6ee0
pieces=coin-hoard-heap-07b6e4 os=skull-and-bone-scatter-3dea4c toile=cobweb-drape-f65d43 horloge=wall-clock-05f8ff coussin=cushion-121479 rideau=curtain-panel-ee2ed9 buches=firewood-stack-8a2899
balance=gold-balance-scale-66497b etabli=field-workbench-70f706 colonne=gilded-column-casing-72e846 bourse=coin-pouch-be4dd8 aiguiere=golden-ewer-2fcdec carte=campaign-map-scroll-d4a382
foin=hay-bale-079e8c cranes=ossuary-skull-shelf-a8fdf0 balai=witch-s-broom-ec84c6 seau=wooden-teoke-bucket-e65f35 jarre=clay-storage-pot-626452 brasero=kagaribi-fire-basket-d28c11 ancre=ship-anchor-c2b4f1 barre=ship-s-wheel-7e7426""".split())
idx = {x['id']: x for x in json.load(open(PC + '/kit/package/payload/models/index.json'))['models']}
cred = []; tot = 0
for nom, mid in M.items():
    src = next((p for p in ('%s/m%d/package/glb/%s.glb' % (PC, n, mid) for n in range(1, 11)) if os.path.exists(p)), None)
    if not src: print('absent', nom, mid); continue
    nom = nom.replace('é', 'e')
    shutil.copy(src, OUT + nom + '.glb'); tot += os.path.getsize(src); cred.append(idx[mid]['title'])
lib = json.load(open(LIB))['assets']; mats = {}; cm = []
for k, v in lib.items():
    if not os.path.exists('%s/%s_alb.webp' % (MAT, k)): continue
    n = k.replace('.', '_').replace('-', '_')
    for s in ('alb', 'nrm', 'orm'):
        f = '%s/%s_%s.webp' % (MAT, k, s)
        if os.path.exists(f): shutil.copy(f, OUT + 'mat/%s_%s.webp' % (n, s))
    from PIL import Image
    c = Image.open('%s/%s_alb.webp' % (MAT, k)).convert('RGB').resize((1, 1), Image.BOX).getpixel((0, 0))
    mats[n] = {'t': {'wall_plaster_white': [2.6, 2.6], 'fabric_velvet': [0.5, 0.5], 'wall_brick_red': [1.3, 1.3], 'wall_brick_white': [1.5, 1.5]}.get(n, v.get('tile_m', [1, 1])), 'c': [round(x / 255, 3) for x in c]}; l = v['license']
    cm.append('%s : %s, par %s (%s), %s' % (n, l.get('source'), ', '.join(l.get('authors', [])), l.get('spdx'), l.get('changes', '')))
json.dump(mats, open(OUT + 'mat/matieres.json', 'w'), indent=1)
open(OUT + 'CREDITS.txt', 'w').write("== INTÉRIEURS (3.2.0)\nMeubles et objets : Polyfork (https://polyfork.dev), licence CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/),\n"
  "pris dans les paquets npm pengcut-models-1 à 10 ; mis à l'échelle dans le jeu : " + ', '.join(sorted(set(cred))) + ".\n\nMatières des murs, sols et tissus (paquet npm fitout-assets 1.2.0) :\n" + '\n'.join(cm) + '\n')
print(len(M), 'modèles', tot // 1000000, 'Mo ;', len(mats), 'matières')
