#!/usr/bin/env python3
"""Réunit des animations KayKit (Kay Lousberg, CC0 1.0) dans un seul GLB : le mannequin moyen (son squelette)
et les clips choisis des fichiers « rig-medium-* ». Godot en fait un Skeleton3D animé que Retarget sait lire.
usage : fusion_kaykit.py <dossier kaykit-animations> <sortie.glb>"""
import json, struct, sys

CLIPS = {
    "rig-medium-general": ["T-Pose", "Hit_A", "Hit_B", "Death_A", "Death_B", "Use_Item", "Throw", "PickUp", "Interact"],
    "rig-medium-combat-melee": ["Melee_Unarmed_Attack_Punch_A", "Melee_Unarmed_Attack_Kick", "Melee_1H_Attack_Slice_Horizontal",
                                "Melee_1H_Attack_Chop", "Melee_2H_Attack_Spin", "Melee_Unarmed_Idle", "Melee_1H_Attack_Stab"],
    "rig-medium-combat-ranged": ["Ranged_Magic_Shoot", "Ranged_Magic_Spellcasting", "Ranged_Magic_Raise", "Ranged_Magic_Summon",
                                 "Ranged_Magic_Spellcasting_Long"],
    "rig-medium-movement-advanced": ["Dodge_Forward", "Dodge_Backward", "Dodge_Left", "Dodge_Right"],
    "rig-medium-simulation": ["Cheering", "Waving"],
}

def lire(p):
    b = open(p, "rb").read()
    assert b[:4] == b"glTF"
    l0 = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + l0])
    o = 20 + l0
    l1 = struct.unpack("<I", b[o:o + 4])[0]
    return j, bytearray(b[o + 8:o + 8 + l1])

def ecrire(p, j, binaire):
    while len(binaire) % 4: binaire += b"\0"
    js = json.dumps(j, separators=(",", ":")).encode()
    while len(js) % 4: js += b" "
    total = 12 + 8 + len(js) + 8 + len(binaire)
    with open(p, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(js), b"JSON")); f.write(js)
        f.write(struct.pack("<I4s", len(binaire), b"BIN\0")); f.write(binaire)

def main():
    dossier, sortie = sys.argv[1], sys.argv[2]
    j, binaire = lire(f"{dossier}/mannequin-medium.glb")
    noms = {n.get("name"): i for i, n in enumerate(j["nodes"])}
    j["animations"] = []
    for fichier, clips in CLIPS.items():
        s, sbin = lire(f"{dossier}/{fichier}.glb")
        for a in s.get("animations", []):
            if a["name"] not in clips: continue
            na = {"name": a["name"], "samplers": [], "channels": []}
            for smp in a["samplers"]:
                nouveau = {"interpolation": smp.get("interpolation", "LINEAR")}
                for cle in ("input", "output"):
                    acc = dict(s["accessors"][smp[cle]])
                    bv = s["bufferViews"][acc["bufferView"]]
                    o = bv.get("byteOffset", 0)
                    while len(binaire) % 4: binaire += b"\0"
                    nv = {"buffer": 0, "byteOffset": len(binaire), "byteLength": bv["byteLength"]}
                    if "byteStride" in bv: nv["byteStride"] = bv["byteStride"]
                    binaire += sbin[o:o + bv["byteLength"]]
                    j["bufferViews"].append(nv)
                    acc["bufferView"] = len(j["bufferViews"]) - 1
                    j["accessors"].append(acc)
                    nouveau[cle] = len(j["accessors"]) - 1
                na["samplers"].append(nouveau)
            for ch in a["channels"]:
                nom = s["nodes"][ch["target"]["node"]].get("name")
                if nom not in noms: continue
                na["channels"].append({"sampler": ch["sampler"], "target": {"node": noms[nom], "path": ch["target"]["path"]}})
            j["animations"].append(na)
    # sans textures (le mannequin n'est là que pour son squelette)
    for k in ("images", "textures", "samplers"): j.pop(k, None)
    for m in j.get("materials", []):
        m.get("pbrMetallicRoughness", {}).pop("baseColorTexture", None)
        for k in ("normalTexture", "occlusionTexture", "emissiveTexture"): m.pop(k, None)
    j["buffers"] = [{"byteLength": len(binaire) + (-len(binaire)) % 4}]
    j.setdefault("asset", {})["copyright"] = "KayKit Character Animations by Kay Lousberg (www.kaylousberg.com), CC0 1.0"
    ecrire(sortie, j, binaire)
    print(sortie, len(j["animations"]), "clips :", ", ".join(a["name"] for a in j["animations"]))

main()
