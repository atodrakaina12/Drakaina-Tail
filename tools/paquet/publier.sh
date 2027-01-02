#!/bin/bash
# tests, export et vérification du paquet : Drakaina Tail 3.3.2
cd /home/claude/dtrefonte
rm -f override.cfg
for t in marche tronc nage pont murs donjons creation creation_stress montures habitants sons combat quetes commerces social ressources retouches interieurs reglages secrets; do
  timeout 700 godot --headless --path . -- --test=$t 2>&1 | grep -E "^TEST" | tail -1
done
mkdir -p /tmp/buildr; rm -f /tmp/buildr/DrakainaTailRefonte*
timeout 900 godot --headless --path . --export-release "Windows Desktop" /tmp/buildr/DrakainaTailRefonte.exe > /tmp/export05.log 2>&1
echo "export: $?"; ls -la /tmp/buildr
# le fichier HD ne change pas (préréglage « HD » pour le refaire)
ls -la /tmp/buildr
# le paquet seul, hors du dossier du projet : sinon les fichiers du projet masquent ceux qui manquent au paquet
rm -rf /tmp/paquet_seul; mkdir -p /tmp/paquet_seul; cd /tmp/paquet_seul
timeout 300 godot --headless --main-pack /tmp/buildr/DrakainaTailRefonte.pck --script /tmp/diag/pck/tout.gd -- --sortie=/tmp/paquet_seul/contenu.txt > /dev/null 2>&1
python3 /tmp/verif_paquet.py /home/claude/dtrefonte /tmp/paquet_seul/contenu.txt
for t in ressources retouches interieurs reglages secrets marche nage pont murs donjons creation creation_stress montures habitants sons combat quetes commerces social; do
  timeout 700 godot --headless --main-pack /tmp/buildr/DrakainaTailRefonte.pck -- --test=$t --hd=/tmp/buildr/DrakainaTailHD.pck > /tmp/paquet_seul/$t.log 2>&1
  echo "$(grep -E '^TEST' /tmp/paquet_seul/$t.log | tail -1) · erreurs de script : $(grep -c 'SCRIPT ERROR' /tmp/paquet_seul/$t.log)"
done
t=ressources; echo "sans le fichier HD : $(timeout 300 godot --headless --main-pack /tmp/buildr/DrakainaTailRefonte.pck -- --test=interieurs 2>&1 | grep -E '^TEST|définition' | tr '\n' ' ')"
cd /tmp/buildr && zip -9 -q DrakainaTailRefonte.zip DrakainaTailRefonte.exe DrakainaTailRefonte.pck && split -b 95000000 -d -a 3 --numeric-suffixes=1 DrakainaTailRefonte.zip DrakainaTailRefonte.zip. && ls -la /tmp/buildr && sha1sum DrakainaTailRefonte.zip.*
