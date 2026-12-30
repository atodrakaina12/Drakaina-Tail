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
- tools/villes/plan_ville.py : plan de Magnélia (graine 1207) : cellules de Voronoï autour de la place, grandes rues du centre
  vers les entrées, rues, ruelles, impasses et petites places, maisons serrées le long des rues (portes côté rue), quais,
  ponts de la ville, cathédrale, hôtel de ville, guilde Drakaina Tail et parc ; écrit assets/villes/magnolia.json
- tools/villes/plan_villes.py : le même plan pour toutes les autres villes, villages, ports et guildes (--sauf magnolia pour
  garder Magnélia) ; style selon le climat (centre, nord et neige, montagne en terrasses, sud, désert à toits plats, jungle
  en chaume, Edoria blanche et bleue) ; capitale avec cathédrale, palais et esplanade ; églises, chapelles et puits des villages ;
  maisons des guildes avec leurs bannières ; adoucit le relief des villes, retire arbres et champs.
  Ordre complet : ruisseaux.py → rives.py → plan_ville.py (/tmp/orig2 → /tmp/orig3) → plan_villes.py --sauf magnolia
  (→ /tmp/orig4) → routes.py --origine /tmp/orig4 --reprendre (les rues des villes y sont pavées et aplanies) → sites.py
- tools/sites/sites.py : les lieux remarquables (ruines de l'ancienne guilde d'Oaklen, refuge du mont Hakoré, manoir
  abandonné, ruines du sud, cité de Nirvanis, cimetière des Dragons, tour du Paradis, tombe du premier maître, tour de la
  Queue du Corbeau, cube de Tartare, sanctuaire des Aurores, temple de la Lune, grande grotte de Tenrya) : position,
  orientation (vers le chemin), donjons ; retire les arbres sous les sites. À lancer après routes.py ; écrit assets/sites/sites.json
- scripts/world/sites.gd : construit ces lieux (pierre, os, roche, métal du Cube, cristaux, braseros) et les entrées des donjons
- scripts/world/donjon.gd : l'intérieur d'un donjon, bâti à la demande 2 600 m sous son entrée : salles et couloirs tirés
  d'une graine, neuf thèmes (grotte, cristal, crypte, Lune, Nirvanis, tour, Corbeau, Cube, manoir), torches, cristaux,
  coffres, salle du gardien ; on ressort par le cercle de lumière de la première salle. Test : --test=donjons
- scripts/world/villes.gd + shaders/batiment.gdshader : maisons et grands bâtiments construits au chargement, par carreaux
  de 64 m (façades, fenêtres, volets, colombages, bardages, moucharabiehs, tuiles, ardoises, chaume, terrasses et neige
  dessinés par le shader ; fenêtres et vitraux allumés la nuit ; murs solides, un corps de collision par carreau)
- scripts/ui/titre.gd : l'écran titre (Continuer · Nouvelle partie · Son · Crédits · Quitter), la caméra survole Magnélia derrière ;
  « Son » règle les volumes (musique, ambiances, bruitages ; user://reglages_son.json), « Crédits » affiche assets/sons/CREDITS.txt
- scripts/ui/creation.gd : la création du personnage, façon GTA, dans un studio 5 000 m sous Magnélia : modèle, silhouette
  (taille, corpulence, carrure, tête), visage (yeux, regard, sourcils, bouche, sourire, crocs), teint, cheveux, yeux, tenue
  (haut, détails, bas, chaussures), marque de guilde (emplacement et couleur), magie, nom ; « Au hasard » et « Terminer ».
  scripts/actors/actor.gd applique le look : textures teintes ramenées à leur ton de base (la couleur choisie devient celle
  du tissu), peau teinte canal par canal, formes du visage VRoid, os mis à l'échelle ; la marque est peinte par le shader MToon
  (addons/Godot-MToon-Shader/mtoon_common.gdshaderinc : marque_tex, marque_monde, marque_couleur) ; tools/ui/marque.py
  dessine l'emblème. Test : --test=creation (écran titre → création → départ devant la guilde → sauvegarde → Continuer)
- scripts/game/sauvegarde.gd : la partie de la Refonte (user://refonte_partie.json) : personnage, position, heure
- scripts/game/deplacements.gd : la monture (X : siffler, elle accourt par un chemin dégagé ; monter, descendre) et les
  barques (E : monter à bord, accoster) amarrées au bout d'un ponton près des ports, des villes au bord de l'eau et des
  lacs ; scripts/actors/boat.gd suit le niveau de la mer, des lacs et des fleuves. Test : --test=montures
- scripts/actors/poses.gd : poses ajoutées aux animations : saut (jambes repliées, bras écartés en retombant), réception,
  nage (crawl en avançant, sur place sinon). Captures : --vue=pose:saut,pose:chute,pose:reception,pose:nage,pose:crawl,pose:cheval,pose:barque
- scripts/actors/visage.gd : les traits du visage (largeur, mâchoire, menton, joues, nez, écart et hauteur des yeux) : le
  maillage du visage VRoid est déformé par des champs lisses ; toutes ses couches et ses expressions suivent le même champ
- scripts/actors/coiffure.gd : les coiffures greffées sur la tête (maillages, os des mèches renommés, ressorts du VRM,
  mise à l'échelle du crâne, coupe plus courte). Les coiffures de la Fille et du Garçon sont extraites au chargement ;
  le carré court vient du modèle VRoid « ヴィータ » (VRoid Project : utilisation, modification et redistribution
  autorisées, crédit non obligatoire), extrait une fois pour toutes dans assets/coiffures/vita.res (+ textures PNG) :
  godot --headless --path . --script res://tools/coiffures/extraire.gd -- <vita.vrm importé> "Carré court" c_vita_ res://assets/coiffures/vita.res
  (le modèle source n'est pas dans le projet)
- project.godot : threading/worker_pool/max_threads=8 (avec 2 fils seulement, la compilation des shaders pouvait se bloquer)
- tools/villes/habitants.py : les habitants (passants avec leur trajet dans les rues, marchands aux étals, gardes aux
  entrées, bavards autour des fontaines, prêtres, intendants, mages devant les maisons de guilde ; à Magnélia, les
  personnages de Drakaina Tail), leur apparence et leurs répliques (métier, région, villes voisines, rumeurs sur les
  lieux remarquables) ; écrit assets/monde/habitants.json (python3 tools/villes/habitants.py, après sites.py)
- scripts/world/habitants.gd : seuls les habitants proches du joueur existent (22 au plus, un créé toutes les deux
  images) ; les passants marchent, s'arrêtent au bout de leur rue et rentrent la nuit. scripts/ui/dialogue.gd : la boîte
  de dialogue (E). Test : --test=habitants ; captures : --vue=habitants:guilde,habitants:place
- tools/sons/preparer.py : les sons et les musiques (étape 13), tous libres (CC0 ou CC BY, un crédit par fichier dans
  assets/sons/CREDITS.txt) : pas, sabots, ambiances bouclées sans raccord, bruits ponctuels, interface (Kenney, CC0),
  paquets libres tirés de freesound.org (CC-Sounds de Fris0uman, Sound Pack for Minetest d'AntumMT, noixer, Ambience Redo),
  musiques de Tanner Helland (CC BY 4.0). Coupe, égalise (EBU R128 pour les boucles et les musiques), boucle et encode en
  Ogg Vorbis ; écrit assets/sons/{pas,sabots,ambiances,ponctuels,interface}, assets/musique et assets/sons/sons.json :
  python3 tools/sons/preparer.py <sources> . <free-music> (sources : clones git des dépôts cités en tête du script)
- tools/sons/sols.py : la carte des sols pour les pas (assets/monde/sols.u8, une case de 16 m : herbe, terre, feuilles,
  pierre, sable, neige, gravier, boue), d'après les mêmes cartes de contrôle et le même relief que le shader du sol
- scripts/game/sons_monde.gd : les sons du monde. Pas calés sur les pieds de l'animation (un pied qui descend et
  s'arrête), selon le sol (carte des sols, routes et rues pavées, eau peu profonde, méta « sol » des ponts, pontons,
  perrons et quais) ; pas des passants proches ; sabots calés sur les phases du galop ; nage, barque, réception d'un saut.
  Ambiances mêlées selon le lieu, l'heure et le temps (oiseaux, insectes et grenouilles la nuit, vent selon l'altitude
  et la météo, rivières, mer, lacs, rumeur des marchés, cigales du sud, grottes) ; feux (groupe « feux » des torches et
  braseros), fontaines, chutes d'eau, cloches à l'heure pleine ; oiseaux, pic, coq à l'aube, chiens, pigeons, mouettes,
  bêtes des champs, chouette, loups, gouttes ; écho des donjons (bus Effets) ; musique de chaque lieu (titre, campagne,
  ville, nuit, donjon, mer) avec des silences. Bus : Musique, Ambiance, Effets, Interface. Test : --test=sons

