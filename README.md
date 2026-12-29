# Drakaina Tail · Refonte — sources

Projet Godot 4.8 de la refonte (branche « refonte » = version jouable pour le launcher).

- tools/gen/gen_monde.c : générateur du relief du royaume de Fiora (érosion, rivières, lacs, canyon, dunes).
  gcc -O3 -march=native -ffast-math -fopenmp gen_monde.c -o gen_monde -lm ; ./gen_monde 7 /tmp/monde
- tools/gen/carte.py : climat, milieux et carte (python3 carte.py /tmp/monde /tmp/monde --macro)
- tools/gen/cuire.py : données du jeu dans assets/monde (python3 cuire.py /tmp/monde assets/monde)
- tools/tex/couches.py : les 16 couches du sol (textures photo CC0 ambientCG, textures du dépôt ez-tree sous licence MIT)
- scripts/world/terrain.gd + shaders/sol.gdshader : le sol (32,8 km, détail de 2 m près du joueur)
- tools/arbres/gen_arbres.py : les arbres (chêne, hêtre-frêne, bouleau, pin, sapin, palmier, acacia, arbre tropical), deux niveaux de détail.
  La croissance des branches suit l'algorithme d'ez-tree (Daniel Greenheck, licence MIT, github.com/dgreenheck/ez-tree) ;
  écorces : photos CC0 ambientCG fournies avec ez-tree (bouleau et palmier dessinés par tools/arbres/textures.py).
  python3 tools/arbres/gen_arbres.py /tmp/arbres_out ; godot --headless --path . --script res://tools/arbres/vers_godot.gd -- /tmp/arbres_out
- tools/gen/foret.py : la carte des arbres (une case de 6 m, un octet : espèce, variante, taille) d'après le climat
  python3 tools/gen/foret.py assets/monde assets/arbres/arbres.json
- scenes/outils/cuisson.tscn : photographie chaque arbre sous 64 angles pour les imposteurs lointains (rendu réel, pas en mode headless),
  puis python3 tools/arbres/atlas.py /tmp/imp
- scripts/world/foret.gd + shaders/arbre.gdshader + shaders/imposteur.gdshader : arbres proches (maillages, troncs solides) et lointains (imposteurs)
- tools/gen/rives.py : largeur réelle de l'eau des rivières (là où le sol remonte de chaque côté), à lancer après cuire.py
  python3 tools/gen/rives.py assets/monde
- shaders/eau_commun.gdshaderinc + riviere / lac / ocean / ecume : l'eau (réfraction et absorption selon la profondeur,
  reflets du ciel et des rives trouvés dans l'image, caustiques, écume, eau blanche des torrents) ; tools/tex/caustiques.py
- scripts/world/sky.gd + shaders/sky.gdshader : le ciel (diffusion de la lumière dans l'air calculée pas à pas : Rayleigh, Mie, ozone),
  la couleur du soleil selon l'air traversé, les nuages en volume (cumulus de 2 100 à 3 400 m, cirrus à 8 km), la lune, les étoiles,
  la Voie lactée, la brume et la météo ; tools/tex/nuages.py fabrique la texture des nuages (bruits de Perlin et de Worley)
- tools/gen/routes.py + tools/gen/chemins.c : routes royales entre les villes (arbre couvrant + raccourcis), routes de terre
  vers les villages et les guildes, sentiers vers les sites ; chaque liaison suit le chemin le moins coûteux sur une grille
  de 16 m (pentes douces, rivières franchies par des ponts, ni lacs ni mer). Le script aplanit le sol sous les routes
  (déblais et remblais limités à 6 m), efface le relief rocheux et les arbres du passage, et écrit routes.png (décalage vers
  l'axe, largeur, revêtement), ponts.json, routes.json, la carte « macro » et la carte du jeu. À lancer après foret.py :
  gcc -O3 -march=native -ffast-math tools/gen/chemins.c -o /tmp/chemins -lm ; python3 tools/gen/routes.py --origine <copies d'origine>
- shaders/sol.gdshader : pavés (cellules de Voronoï), routes de terre (ornières, herbe au milieu), sentiers ;
  scripts/world/ponts.gd + shaders/pont.gdshader : ponts de pierre (arches, piles, parapets) et de bois, avec collisions
- tools/gen/ruisseaux.py : creuse le lit des ruisseaux que le relief recouvrait (avant rives.py et routes.py)
- tools/villes/magnelia.py : plan de Magnélia (rues le long de la rivière, îlots bordés de maisons, place du Marché, hôtel de ville,
  cathédrale, maison de la guilde, quais, parc de la Porte Sud) ; adoucit le relief de la ville ; écrit assets/villes/magnelia.json.
  Ordre complet : ruisseaux.py → rives.py → magnelia.py → routes.py (les rues des villes y sont pavées et aplanies)
- scripts/world/villes.gd + shaders/batiment.gdshader : maisons et grands bâtiments construits au chargement (façades, fenêtres,
  volets, colombages, tuiles dessinés par le shader ; fenêtres allumées la nuit ; murs solides)
