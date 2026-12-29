# Drakaina Tail · Refonte — sources

Projet Godot 4.8 de la refonte (branche « refonte » = version jouable pour le launcher).

- tools/gen/gen_monde.c : générateur du relief du royaume de Fiora (érosion, rivières, lacs, canyon, dunes).
  gcc -O3 -march=native -ffast-math -fopenmp gen_monde.c -o gen_monde -lm ; ./gen_monde 7 /tmp/monde
- tools/gen/carte.py : climat, milieux et carte (python3 carte.py /tmp/monde /tmp/monde --macro)
- tools/gen/cuire.py : données du jeu dans assets/monde (python3 cuire.py /tmp/monde assets/monde)
- tools/tex/couches.py : les 16 couches du sol (textures photo CC0 ambientCG, textures du dépôt ez-tree sous licence MIT)
- scripts/world/terrain.gd + shaders/sol.gdshader : le sol (32,8 km, détail de 2 m près du joueur)
