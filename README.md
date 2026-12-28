# Drakaina Tail — sources Godot

Projet Godot 4.8 du jeu (scripts, shaders, textures et sons générés par `tools/texgen.py` et `tools/soundgen.py`).
Les modèles VRM des personnages ne sont pas inclus ici.

## Le monde (version 2.1)

Le royaume de Fiora vient de la version 1.5.0 (jeu web), exporté puis converti :

- `tools/export15/` : export depuis la 1.5.0 (navigateur sans écran) du relief, des couleurs du sol, des villes, maisons,
  habitants, quêtes, constructions fixes, obstacles et régions ;
- `tools/mkworld.py` : prépare `assets/world/` (relief 16 bits, couleurs et types de sol, carte, cartes de jeu) ;
- `tools/bake_geo.gd` : convertit les constructions fixes (`geo.bin`) en `geo.scn`
  (`godot --headless --path . --script tools/bake_geo.gd`).

Dans le jeu : `scripts/world/` (relief par niveaux de détail, mer, constructions, maisons détaillées, végétation,
obstacles, herbe), `scripts/actors/` (joueur, habitants, cheval, voilier), `scripts/ui/` (interface, cartes).
