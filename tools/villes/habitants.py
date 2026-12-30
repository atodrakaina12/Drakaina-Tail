#!/usr/bin/env python3
"""Les habitants de la Refonte.

Pour chaque ville, village, port, capitale et guilde (assets/villes/*.json) : des passants qui vont et viennent
dans les rues, des marchands derrière les étals, des gardes aux entrées de la ville, des habitants qui bavardent
autour de la fontaine, un prêtre devant l'église, un notable devant l'hôtel de ville ou le palais, les mages devant
chaque maison de guilde ; à Magnélia, les personnages de la guilde Drakaina Tail de la 2.2.1.
Chacun a un nom, une apparence (modèle, coiffure, couleurs, taille) et des répliques : son métier, les nouvelles de
la ville, la région, et des rumeurs sur les lieux remarquables (avec la direction et la distance depuis la ville).

    python3 tools/villes/habitants.py            # écrit assets/villes/habitants.json
"""
import glob, json, math, os, random

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
A = lambda *p: os.path.join(RACINE, *p)

PRENOMS_F = ["Aline", "Bérénice", "Capucine", "Delphine", "Élodie", "Fanny", "Gaëlle", "Hortense", "Inès", "Jeanne",
             "Lise", "Maëlle", "Noémie", "Oriane", "Perrine", "Rose", "Solène", "Tiphaine", "Ysaline", "Zélie", "Anaïs",
             "Clémence", "Margaux", "Léonie", "Mathilde", "Agathe", "Blanche", "Céleste", "Romane", "Élise", "Violaine",
             "Apolline", "Héloïse", "Garance", "Ninon", "Louise", "Adèle", "Camille", "Iris", "Sixtine"]
PRENOMS_M = ["Aubin", "Basile", "Côme", "Damien", "Évrard", "Firmin", "Gaspard", "Hugo", "Ignace", "Jules", "Lucien",
             "Mathis", "Noé", "Octave", "Paulin", "Quentin", "Rémi", "Sacha", "Théo", "Ulric", "Valentin", "Yvon",
             "Bastien", "Corentin", "Gauthier", "Léandre", "Martin", "Anatole", "Barnabé", "Clovis", "Edmond", "Fabien",
             "Hector", "Joris", "Lazare", "Marius", "Nestor", "Oscar", "Tristan", "Victor"]

# apparences : couleurs sobres pour les habitants, un peu de fantaisie pour les mages
PEAUX = ["#fff2ea", "#fbe0cc", "#f3d1b3", "#e6bd9a", "#d6a684", "#c08a68", "#a87050", "#8d5a3c", "#6e4430", "#563424"]
CHEVEUX_NATURELS = ["#121014", "#33201a", "#5c3b24", "#8a5a33", "#b0703a", "#d8b060", "#ece0c0", "#9a9a9e", "#e8e8ec", "#7a2a1e"]
CHEVEUX_FANTAISIE = ["#f2738c", "#3355d9", "#1a2159", "#2fa060", "#8040cc", "#20a8b0", "#e0602a", "#d11f29"]
YEUX = ["#5c3a1e", "#8a6430", "#2f8f4a", "#3a66d8", "#80bfff", "#8c8c94", "#e6982a", "#d9262e", "#8c4dd9", "#141417"]
VETEMENTS = ["#f2f2ed", "#141417", "#6e6e74", "#8a2a22", "#5c1a22", "#c06a2a", "#c8a040", "#3a6a3a", "#1f3a2a", "#2a4a8a",
             "#1a2a4a", "#2a7a7a", "#5a3a7a", "#a85a7a", "#6a4a2a", "#c8b890", "#b08840"]
COIFFURES_F = ["fille", "fille_libres", "fille_libres", "fille_mi", "fille_mi", "vita", "vita", "homme"]
COIFFURES_M = ["homme", "homme", "homme", "homme", "vita", "fille_mi", "fille_libres"]

DIRS = ["au nord", "au nord-est", "à l'est", "au sud-est", "au sud", "au sud-ouest", "à l'ouest", "au nord-ouest"]

def direction(dx, dz):
    ang = math.atan2(dx, -dz)          # 0 = nord (z vers le sud)
    return DIRS[int(((ang + math.pi / 8) % (2 * math.pi)) / (math.pi / 4)) % 8]

def distance(d):
    if d < 1000: return "à %d mètres" % (round(d / 50) * 50)
    km = d / 1000.0
    return "à %s km" % (("%.1f" % km).replace(".", ",") if km < 10 else "%d" % round(km))

def look(r, femme, mage=False, sobre=True):
    l = {"model": "fille" if femme else "homme"}
    c = r.choice(COIFFURES_F if femme else COIFFURES_M)
    if c != l["model"]: l["coiffure"] = c
    l["peau"] = r.choice(PEAUX)
    l["cheveux"] = r.choice(CHEVEUX_FANTAISIE if (mage and r.random() < 0.6) or r.random() < 0.08 else CHEVEUX_NATURELS)
    l["yeux"] = r.choice(YEUX)
    vet = VETEMENTS if not sobre else [v for v in VETEMENTS if v not in ("#f2f2ed", "#a85a7a")]
    for k in ("haut", "details", "bas", "chaussures"): l[k] = r.choice(vet)
    l["taille"] = round(r.uniform(0.93, 1.07), 3)
    l["corpulence"] = round(r.uniform(-0.5, 0.7), 2)
    l["carrure"] = round(r.uniform(-0.4, 0.5), 2)
    for k in ("regard", "sourcils", "sourire"): l[k] = round(r.uniform(-0.5, 0.6), 2)
    l["yeux_taille"] = round(r.uniform(0.0, 0.5), 2)
    l["marque"] = "aucune"
    return l

def longueur(pts):
    return sum(math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1))

def decale(pts, d):
    """la même ligne, décalée de d mètres vers la gauche"""
    out = []
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]; b = pts[min(i + 1, len(pts) - 1)]
        tx, tz = b[0] - a[0], b[1] - a[1]
        n = math.hypot(tx, tz) or 1.0
        out.append([round(p[0] - tz / n * d, 2), round(p[1] + tx / n * d, 2)])
    return out

def chemin(r, rues, idx_bout):
    """un trajet de passant : une rue, prolongée par une ou deux rues qui la continuent"""
    rue = r.choice(rues)
    pts = list(rue["pts"])
    if r.random() < 0.5: pts.reverse()
    for _ in range(4):
        fin = tuple(round(v) for v in pts[-1])
        suites = [x for x in idx_bout.get(fin, []) if x is not rue]
        if not suites: break
        s = r.choice(suites)
        sp = list(s["pts"])
        if math.dist(sp[-1], pts[-1]) < math.dist(sp[0], pts[-1]): sp.reverse()
        pts += sp[1:]
        rue = s
        if longueur(pts) > 140.0: break
    # au plus un point tous les 4 m
    out = [pts[0]]
    for p in pts[1:]:
        if math.dist(p, out[-1]) >= 4.0: out.append(p)
    if len(out) < 2: out.append(pts[-1])
    return decale(out, r.uniform(-0.45, 0.45) * float(rue.get("hw", 2.5)))

def devant(b, d):
    """un point devant la façade d'un grand bâtiment (même repère que la Refonte : la façade regarde vers -n)"""
    a = float(b["angle"]); n = (-math.sin(a), math.cos(a))
    p = float(b.get("p", 10.0)) * 0.5 + d
    return [b["c"][0] - n[0] * p, b["c"][1] - n[1] * p], math.atan2(n[0], n[1])

def derriere(b, d):
    """un point derrière un étal, tourné vers les clients"""
    a = float(b["angle"]); n = (-math.sin(a), math.cos(a))
    p = float(b.get("p", 3.0)) * 0.5 + d
    return [b["c"][0] + n[0] * p, b["c"][1] + n[1] * p], math.atan2(-n[0], -n[1])

def regard_vers(x, z, tx, tz):
    return math.atan2(tx - x, tz - z)

# ---------------------------------------------------------------- répliques
def lignes_ville(r, v, lieu, region, autres, sites):
    nom = v["nom"]
    out = []
    out.append(r.choice(["Bienvenue à %s !" % nom, "Belle journée à %s, n'est-ce pas ?" % nom, "Tu n'es pas d'ici, toi. Bienvenue à %s." % nom,
                         "On vit bien, à %s. Pas trop de bruit, pas trop de monstres." % nom]))
    if region: out.append(r.choice(["Nous sommes dans la région « %s ». Plus on s'éloigne des villes, plus les monstres sont coriaces." % region,
                                    "Ici, c'est la région « %s ». Ne t'éloigne pas trop des routes si tu n'as pas l'habitude." % region]))
    proches = sorted(autres, key=lambda o: math.dist((o["x"], o["z"]), (lieu["x"], lieu["z"])))[:3]
    for o in proches[:1]:
        dx, dz = o["x"] - lieu["x"], o["z"] - lieu["z"]
        out.append("%s est %s %s d'ici, en suivant la route." % (o["n"], distance(math.hypot(dx, dz)), direction(dx, dz)))
    s = r.choice(sites)
    dx, dz = s["x"] - lieu["x"], s["z"] - lieu["z"]
    rumeur = {
        "oakruines": "On raconte que sous les ruines de l'ancienne guilde d'Oaklen, il y a encore un caveau plein de pièges.",
        "refuge": "Le refuge du mont Hakoré accueille tous ceux que la neige surprend. Il y fait chaud, paraît-il.",
        "manoir": "Personne n'ose plus entrer dans le manoir abandonné. Les nuits sans lune, on y voit des lumières.",
        "ruines": "Les Ruines du sud, c'est tout ce qui reste d'une cité très ancienne. Les chercheurs de trésors adorent.",
        "nirvanis": "La cité de Nirvanis… On dit qu'elle a marché, autrefois, sur de grandes jambes de pierre.",
        "dragons": "Au cimetière des Dragons, les os sont si grands qu'on peut passer sous les côtes sans se baisser.",
        "tour": "La Tour du Paradis touche presque les nuages. Ceux qui y montent n'en parlent jamais.",
        "tombe": "La tombe du premier maître est sous un arbre immense. Les mages y vont se recueillir.",
        "corbeau": "La tour de la Queue du Corbeau est noire comme la nuit. Une guilde de l'ombre y avait ses quartiers.",
        "tartare": "Le Cube de Tartare flotte au-dessus du sol, sans rien pour le tenir. Brrr…",
        "aurores": "Au sanctuaire des Aurores, tout au nord, le ciel danse de toutes les couleurs. Et sous la glace, des cristaux…",
        "lune": "Le temple de la Lune, sur son île, brille d'une lumière bleue quand la lune est pleine.",
        "tenrya": "La grande grotte de Tenrya s'enfonce si loin qu'on n'en a jamais trouvé le fond.",
    }.get(s["id"], "On parle beaucoup de %s, ces temps-ci." % s["nom"])
    out.append(rumeur + " C'est %s %s d'ici." % (distance(math.hypot(dx, dz)), direction(dx, dz)))
    return out

METIERS = {
    "marchand": (["marchand", "marchande"], [
        "Des fruits frais, du pain du matin, des herbes de la forêt ! Approche, approche !",
        "Mes prix sont les plus honnêtes de la place. Demande à n'importe qui !",
        "Reviens quand tu auras quelques joyaux en poche : j'aurai de quoi te remplir le sac.",
        "Les épices viennent du désert de Sablor. Elles font le tour du royaume avant d'arriver ici !",
        "Goûte une pomme. Allez, une seule. Tu m'en diras des nouvelles."]),
    "garde": (["garde", "garde"], [
        "Halte ! … Ah, tu portes la marque de Drakaina Tail. Passe, mage.",
        "Les routes sont sûres le jour. La nuit, les loups descendent des collines.",
        "Si tu vois des bandits sur la route, préviens la garde. Ou ta guilde, tiens.",
        "Je monte la garde depuis l'aube. Encore trois heures, et c'est la relève.",
        "Les marchands paient bien pour une escorte. Pense-y si tu cherches du travail."]),
    "pretre": (["prêtre", "prêtresse"], [
        "Que la lumière veille sur toi, voyageur.",
        "Les cloches sonnent à chaque fête. Tu entendras ça à des lieues à la ronde.",
        "Beaucoup de mages viennent prier avant de partir en mission. Les plus prudents, en tout cas."]),
    "notable": (["intendant", "intendante"], [
        "La ville se porte bien. Les marchés sont pleins et les guildes nous protègent.",
        "Si tu cherches du travail, les guildes affichent leurs missions. Pas la mairie, désolé.",
        "Nous préparons la prochaine fête des lanternes. Tu seras des nôtres ?"]),
    "habitant": (["habitant", "habitante"], [
        "Ah, bonjour !", "Tu cherches quelque chose ?", "Je vais au marché, il paraît que les pommes sont belles aujourd'hui.",
        "Pardon, je suis pressé… enfin, pressée. Enfin, je suis en retard !", "Les mages de passage, ça met de l'animation !",
        "Mon voisin dit qu'il a vu un dragon passer au-dessus des collines. Il voit des dragons partout, celui-là.",
        "Il paraît qu'il va pleuvoir. Mes genoux ne se trompent jamais.", "Tu as l'air fatigué. Les auberges ne manquent pas, tu sais.",
        "Ma fille veut entrer dans une guilde de mages. Moi, je préférerais qu'elle soit boulangère."]),
    "mage": (["mage", "mage"], [
        "Notre guilde est la meilleure du royaume, ne l'oublie pas !",
        "Tu viens de Drakaina Tail ? On a entendu parler de vous… surtout des dégâts.",
        "Les missions ne manquent pas, en ce moment. Les monstres sont nerveux.",
        "Un jour, il y aura un grand tournoi entre les guildes, à Crocéa. Ce jour-là, on verra qui est le meilleur !",
        "Ma magie ? C'est un secret. Enfin… tu verras bien au combat."]),
}

def habitant(r, vid, k, role, x, z, a, sites_l, femme=None, mage=False, chemin_pts=None, nom=None, extra=None):
    if femme is None: femme = r.random() < 0.5
    prenom = r.choice(PRENOMS_F if femme else PRENOMS_M)
    titre = METIERS[role][0][1 if femme else 0]
    h = {"id": "%s_%d" % (vid, k), "n": nom or ("%s, %s" % (prenom, titre) if role != "habitant" else prenom),
         "r": role, "x": round(x, 2), "z": round(z, 2), "a": round(a, 3), "look": look(r, femme, mage, sobre=not mage)}
    lignes = list(r.sample(METIERS[role][1], 2)) + sites_l
    if extra: lignes = extra + lignes
    h["lignes"] = lignes[:5]
    if chemin_pts: h["chemin"] = chemin_pts
    return h

# ---------------------------------------------------------------- Magnélia : la guilde Drakaina Tail (2.2.1)
def drakaina(r, g):
    """les personnages de la guilde, devant sa maison, avec leur apparence de la 2.2.1"""
    perso = [
        ("recept", "Réceptionniste de la guilde", True, -9.0, 0.0, {"cheveux": "#f3d36b", "yeux": "#c0303a", "haut": "#c0392b", "details": "#8a1f1a", "peau": "#7a4a30", "coiffure": "fille_mi"},
         ["Bienvenue à Drakaina Tail, {nom} ! Tu es chez toi, ici.", "Le tableau des missions sera rempli dès demain. Profites-en pour faire le tour de Magnélia !",
          "Si tu te perds, demande aux habitants : ils connaissent le royaume par cœur."]),
        ("doyen", "Doyen Albéric", False, -4.0, -2.5, {"cheveux": "#eeeeee", "yeux": "#1a1018", "haut": "#5a3a7a", "details": "#3a2050", "peau": "#a06a48", "taille": 0.94},
         ["Ho ho, une nouvelle tête ! À Drakaina Tail, on est une famille, {nom}. Une famille un peu bruyante.",
          "Notre guilde a été fondée il y a bien longtemps par une mage qui croyait en l'amitié plus qu'en la magie.",
          "Va, découvre le royaume. Et essaie de ne pas démolir la place du marché… comme les autres."]),
        ("mina", "Mina, mage de soin", True, 4.0, -2.0, {"cheveux": "#9fd8ff", "yeux": "#3a66d8", "haut": "#f2f2ed", "details": "#2a7a7a", "peau": "#fbe0cc", "coiffure": "vita"},
         ["Bonjour {nom} ! Moi, c'est Mina. Je soigne les bobos des autres mages.", "Quand tu partiras en mission, je pourrai venir avec toi, si tu veux.",
          "Fais attention aux champignons sauteurs dans les plaines : ils mordent !"]),
        ("barman", "Barman de la guilde", False, 9.0, 0.5, {"cheveux": "#6b3b1f", "yeux": "#3a6ad8", "haut": "#333333", "details": "#1a1a1a", "peau": "#a06a48"},
         ["Un jus de pomme ? C'est la maison qui offre, pour ta première journée.", "Le soir, la guilde est pleine à craquer. Il y a toujours quelqu'un pour raconter sa mission."]),
        ("cuisine", "Cuisinière Margot", True, -13.0, 3.0, {"cheveux": "#8a4a2a", "yeux": "#d8a020", "haut": "#e8e0d0", "details": "#c04040", "peau": "#c89068", "coiffure": "fille_libres"},
         ["Tu as une petite mine ! Repasse ce soir, il y aura du ragoût.", "Les mages de feu me volent toujours mes braises. Une vraie plaie !"]),
        ("lisa", "Petite Lisa", True, 13.0, 3.5, {"cheveux": "#e8c060", "yeux": "#3a2418", "haut": "#f0a0c0", "details": "#c06090", "peau": "#e0b088", "taille": 0.9, "coiffure": "vita"},
         ["Tu es nouveau ? Moi aussi je serai mage, plus tard !", "Tu n'as pas vu Moka, mon chat ? Il s'enfuit tout le temps…"]),
    ]
    out = []
    a = float(g["angle"]); n = (-math.sin(a), math.cos(a)); t = (math.cos(a), math.sin(a))
    base = float(g.get("p", 28.0)) * 0.5 + 7.0
    for (pid, nom, femme, lat, prof, couleurs, lignes) in perso:
        x = g["c"][0] - n[0] * (base + prof) + t[0] * lat
        z = g["c"][1] - n[1] * (base + prof) + t[1] * lat
        l = look(r, femme, mage=True, sobre=False)
        l.update(couleurs)
        if "coiffure" not in couleurs: l.pop("coiffure", None)
        l["marque"] = "main_droite" if not femme else "epaule_gauche"
        l["marque_couleur"] = "#c0392b"
        out.append({"id": pid, "n": nom, "r": "guilde", "x": round(x, 2), "z": round(z, 2), "a": round(math.atan2(-n[0], -n[1]), 3), "look": l, "lignes": lignes})
    return out

def main():
    lieux = json.load(open(A("assets/monde/lieux.json")))
    par_id = {l["id"]: l for l in lieux["lieux"]}
    regions = lieux["regions"]
    sites = json.load(open(A("assets/sites/sites.json")))["sites"]
    villes = [l for l in lieux["lieux"] if l["t"] in ("ville", "village", "port", "capitale", "guilde")]
    out = {}
    total = 0
    for f in sorted(glob.glob(A("assets/villes/*.json"))):
        if f.endswith("habitants.json"): continue
        v = json.load(open(f))
        if "batiments" not in v or v.get("id") not in par_id: continue
        vid = v["id"]; lieu = par_id[vid]
        r = random.Random(sum(ord(c) * (i + 1) for i, c in enumerate(vid)))
        reg = min(regions, key=lambda g: math.dist((g["x"], g["z"]), (lieu["x"], lieu["z"])))["n"] if regions else ""
        autres = [o for o in villes if o["id"] != vid and o["t"] in ("ville", "capitale", "port")]
        maisons = [b for b in v["batiments"] if b["type"] == "maison"]
        rues = [x for x in v["rues"] if x.get("classe") in ("principale", "rue", "pave") and longueur(x["pts"]) > 18.0]
        bouts = {}
        for x in rues:
            for p in (x["pts"][0], x["pts"][-1]): bouts.setdefault(tuple(round(c) for c in p), []).append(x)
        hab = []; k = 0
        def rum(): return lignes_ville(r, v, lieu, reg, autres, sites)[r.randrange(1, 4):][:2]
        # passants
        n_pass = max(3, min(42, len(maisons) // 30)) if rues else 0
        for _ in range(n_pass):
            pts = chemin(r, rues, bouts)
            if len(pts) < 2: continue
            hab.append(habitant(r, vid, k, "habitant", pts[0][0], pts[0][1], 0.0, lignes_ville(r, v, lieu, reg, autres, sites)[:1] + rum(), chemin_pts=pts)); k += 1
        # marchands aux étals
        for b in [b for b in v["batiments"] if b["type"] == "etal"][:8]:
            (x, z), a = derriere(b, 0.6)
            hab.append(habitant(r, vid, k, "marchand", x, z, a, rum())); k += 1
        # bavardages autour de la fontaine ou du puits
        for b in [b for b in v["batiments"] if b["type"] in ("fontaine", "puits")][:1]:
            for j in range(3 if len(maisons) > 80 else 2):
                ang = r.uniform(0, 2 * math.pi)
                x = b["c"][0] + math.cos(ang) * 4.2; z = b["c"][1] + math.sin(ang) * 4.2
                hab.append(habitant(r, vid, k, "habitant", x, z, regard_vers(x, z, b["c"][0], b["c"][1]), lignes_ville(r, v, lieu, reg, autres, sites)[:3])); k += 1
        # prêtre, notable
        for b in [b for b in v["batiments"] if b["type"] in ("cathedrale", "eglise", "chapelle")][:1]:
            (x, z), a = devant(b, 3.0)
            hab.append(habitant(r, vid, k, "pretre", x, z, a + math.pi, rum())); k += 1
        for b in [b for b in v["batiments"] if b["type"] in ("hotel_de_ville", "palais")][:1]:
            (x, z), a = devant(b, 3.5)
            hab.append(habitant(r, vid, k, "notable", x, z, a + math.pi, rum())); k += 1
        # gardes aux entrées : les bouts des grandes rues les plus loin du centre
        princ = [x for x in v["rues"] if x.get("classe") == "principale"]
        bords = []
        for x in princ:
            for p in (x["pts"][0], x["pts"][-1]): bords.append(p)
        bords.sort(key=lambda p: -math.dist(p, (lieu["x"], lieu["z"])))
        pris = []
        for p in bords:
            if len(pris) >= (2 if len(maisons) > 150 else 1): break
            if any(math.dist(p, q) < 60 for q in pris): continue
            pris.append(p)
            x, z = p[0] + r.uniform(-1.5, 1.5), p[1] + r.uniform(-1.5, 1.5)
            hab.append(habitant(r, vid, k, "garde", x, z, regard_vers(x, z, lieu["x"], lieu["z"]) + math.pi, rum())); k += 1
        # mages devant les maisons de guilde
        for g in [b for b in v["batiments"] if b["type"] == "guilde"]:
            if vid == "magnolia" and int(g.get("banniere", 0)) == 0:
                hab += drakaina(r, g); continue
            nom_g = lieu["n"] if lieu["t"] == "guilde" else "la guilde"
            for j in range(3):
                (x, z), a = devant(g, 4.0 + j * 1.5)
                t = (math.cos(float(g["angle"])), math.sin(float(g["angle"])))
                x += t[0] * (j - 1) * 3.0; z += t[1] * (j - 1) * 3.0
                hab.append(habitant(r, vid, k, "mage", x, z, a + math.pi, rum(), mage=True,
                                    extra=["Bienvenue devant la maison de %s." % nom_g] if j == 0 else None)); k += 1
        out[vid] = hab
        total += len(hab)
    json.dump({"villes": out}, open(A("assets/monde/habitants.json"), "w"), ensure_ascii=False, separators=(",", ":"))
    print("habitants : %d dans %d lieux (Magnélia %d, Crocéa %d)" % (total, len(out), len(out.get("magnolia", [])), len(out.get("crocus", []))))

if __name__ == "__main__":
    main()
