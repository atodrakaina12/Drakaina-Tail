#!/usr/bin/env python3
"""Modèles de la 3.3 : lieux secrets et petits détails des rues (Polyfork, CC BY 4.0).  python3 tools/interieur/preparer33.py <dossier pengcut>"""
import sys, os, json, shutil
PC = sys.argv[1]
L = {'secrets': """entree=smuggler-cave-mouth-69a07e surplomb=cave-overhang-arch-b3ef4e tronc=hollow-log-329fd7 squelette=dragon-skeleton-88de43 oeuf=geode-dragon-egg-89141e oeuf2=witchfire-dragon-egg-af4b4b
tas_or=gold-hoard-mound-d0a2be lingots=gold-ingot-85e62e pieces=gold-coin-stack-a9ef52 minerai=gold-ore-deposit-9965a4 cristal=lair-crystal-column-877d1a cristal2=crystal-shard-9e0a83 dalle=crystal-veined-slab-375a56 geode=geode-boulder-e8091d
champi=glowing-bonnet-mushroom-13f518 champis=mushroom-cluster-18dc1d champi_geant=giant-mushroom-cluster-868de6 champis2=mushroom-cluster-f2e3ba stalagmite=lair-stalagmite-7d4d95 lave=lava-field-tile-3ae53c lave_roche=lava-rock-pile-d56d19
cerisier=cherry-tree-a710a9 fougere=fern-clump-90ff4b fougere2=fern-plant-1559b8 mousse=moss-patch-3ecaf4 coussin_mousse=moss-cushion-2eabef nenuphar=lotus-flower-cluster-bc129a liane=hanging-vine-run-4184f3 racines=exposed-tree-roots-e1409c
lanterne_pierre=stone-lantern-d56d0a lanterne_esprit=spirit-lantern-8d1bfc lion=guardian-lion-statue-5bde18 autel=small-shrine-hall-cb8b25 brasero=standing-brazier-c9e4ee rune=glowing-rune-stone-5a5558 cerf=spectral-stag-d19dc1
chaloupe=ship-s-longboat-f159fd epave=sunken-fishing-boat-061c70 cargaison=encrusted-cargo-crate-ce0760 mur_ruine=ruined-lair-wall-176561 passage=arched-passage-56393e chariot=mine-cart-94bd76 os=bone-scatter-90313d rocher=large-boulder-a29b99 rocher_mousse=fern-covered-boulder-2e0375 rocher_basalte=basalt-boulder-a1929c""",
'rues': """banniere_fleurs=flower-planter-550bfb jardiniere=flower-planter-500ed2 massif=flower-bed-708e73 suspendu=hanging-plant-basket-66a002 arbuste=potted-shrub-43bd21 mums=potted-autumn-mums-08db8c banc=wooden-bench-661da4 banc_rond=split-log-bench-289780
lanterne=lantern-post-f47665 reverbere=street-oil-lamp-d246ea charrette=wooden-hand-cart-3ae5b5 chariot=wooden-cart-bf83d8 brouette=wheelbarrow-0f8406 abreuvoir=stone-water-trough-aeabaa meule=haystack-77b0dd bois=log-store-25e0b5 souche=log-stump-1d65a5
nichoir=birdhouse-post-66d6c1 vasque=garden-birdbath-9671de chat=cat-base chat_noir=arched-black-cat-407cf6 chapelle=roadside-capilla-shrine-c63056 fleche=hand-painted-arrow-sign-883df2 tonneau=whiskey-barrel-7bb83f panier_fruits=basket-of-produce-7420cf
champis=mushroom-cluster-18dc1d tronc=fallen-log-1685fb tronc_mousse=bracket-fungus-log-2deef4 souche_mousse=moss-covered-stump-7253ab rocher_mousse=fern-covered-boulder-2e0375 tronc_neige=snow-capped-log-pile-8719e7 cactus=potted-cactus-855c1d""" }
idx = {x['id']: x for x in json.load(open(PC + '/kit/package/payload/models/index.json'))['models']}; cred = []
for d, t in L.items():
    for kv in t.split():
        n, i = kv.split('='); s = next((p for p in ('%s/m%d/package/glb/%s.glb' % (PC, k, i) for k in range(1, 11)) if os.path.exists(p)), None)
        if not s: print('absent', n, i); continue
        shutil.copy(s, 'assets/%s/%s.glb' % (d, n)); cred.append(idx[i]['title']); print(d, n, idx[i]['size_m'], idx[i]['triangles'], os.path.getsize(s) // 1024, 'Ko')
open('assets/secrets/CREDITS.txt', 'w').write("== LIEUX SECRETS ET DÉTAILS DES RUES (3.3.0)\nModèles : Polyfork (https://polyfork.dev), licence CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), pris dans les paquets npm pengcut-models-1 à 10 ;\nmis à l'échelle et parfois teintés dans le jeu : " + ', '.join(sorted(set(cred))) + ".\n\nMatières en haute définition (sols, façades, intérieurs) : photos de Poly Haven (https://polyhaven.com) et d'ambientCG (https://ambientcg.com),\nlicence CC0 1.0, prises dans les paquets npm aframe-enviropacks 0.10.0 et com.mavrodiev.asset-library 1.4.0, puis recomposées (tools/hd).\n")
