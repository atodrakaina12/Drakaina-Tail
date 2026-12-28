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

## Version 2.2

- `tools/mkrues.py` : rues des villes et chemins de campagne en décalques posés sur le relief (distance signée, carrefours propres), petits ponts (`ponts.json`), herbe entre les rues, nénuphars et roseaux des canaux. Il part des données d'origine rangées dans `tools/data/`.
- `tools/bake_rues.gd` puis `tools/bake_geo.gd` : transforment `rues.bin` et `geo.bin` en scènes Godot.
- `scripts/net/compte.gd` et `scripts/net/social.gd` : comptes Supabase de la 1.5 (clé publique seulement), amis, discussion, groupe, temps réel.
- `scripts/ui/menu15.gd`, `chat15.gd`, `t15.gd` : menu, inventaire, amis et discussion dans le style de la 1.5.
