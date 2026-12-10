/* =====================================================================
   terres-data.js : V1.0.0, les Terres Lointaines (données)
   Coordonnées en « ancien espace » (le monde est ensuite agrandi par monde.js).
   Nord : Terres de Givre · Sud : Désert d'Ardéa · Ouest : Mer de Corail
   ===================================================================== */
const NLB={x0:-7480,x1:2240,z0:-6170,z1:6170,oz0:-1985,oz1:1985,ox0:-3600};
const NLcoastN=z=>-2950+220*Math.sin(z*.0015+1)+130*Math.sin(z*.005);
const NLcoastS=z=>-2850+240*Math.sin(z*.0013+2)+120*Math.sin(z*.0045);
const NLseaN=x=>-5950+150*Math.sin(x*.002)+70*Math.sin(x*.009);
const NLseaS=x=>5950+150*Math.sin(x*.0021+1)+70*Math.sin(x*.008);
const NLLAKE={x:-1500,z:-3300,rx:420,rz:260};
const NLCANYON={x:520,z:4350,r:900};
const NLVOLC={x:-6300,z:-1700,R:330};
const NLCAVE={x:-300,z:-5050};
const NLPYR={x:-420,z:5380,w:64};
const NLPOND={x:-1100,z:3380-150};

/* ---------- villes ---------- */
const NLTOWNS=[
  {id:"givrelune",n:"Givrelune, cité des neiges",x:-600,z:-2950,r:72,coach:true,nl:"neige"},
  {id:"portbanquise",n:"Port-Banquise",x:-2780,z:-3150,r:48,coach:true,isl:true,nl:"neige"},
  {id:"neves",n:"Hameau des Névés",x:950,z:-3950,r:36,vil:true,nl:"neige"},
  {id:"aurores",n:"Sanctuaire des Aurores",x:-1900,z:-4700,r:30,vil:true,nl:"neige"},
  {id:"sablor",n:"Sablor, cité de l'oasis",x:-1100,z:3380,r:76,coach:true,nl:"sable"},
  {id:"kharzem",n:"Kharzem, cité du canyon",x:650,z:4520,r:52,coach:true,nl:"sable"},
  {id:"campnomade",n:"Camp des Nomades",x:-2250,z:4800,r:32,vil:true,nl:"sable"},
  {id:"portcorail",n:"Port-Corail",x:-5600,z:700,r:52,coach:true,isl:true,nl:"corail"},
  {id:"forgerons",n:"Village des Forgerons",x:-6040,z:-1460,r:28,vil:true,isl:true,nl:"corail"}];
for(const t of NLTOWNS)TOWNS.push(t);

/* ---------- îles de la mer de Corail ---------- */
ISL.push(["Île de Corail",-5600,700,260]);
{const R=(()=>{let s=4711;return()=>(s=(s*16807)%2147483647)/2147483647})();let n=0;
  for(let k=0;k<400&&n<16;k++){const x=-7200+R()*3300,z=-5700+R()*11400,r=60+R()*90;
    if(Math.hypot(x-NLVOLC.x,z-NLVOLC.z)<NLVOLC.R+r+250)continue;if(ISL.some(s=>Math.hypot(x-s[1],z-s[2])<s[3]*1.6+r*1.6+120))continue;
    if(x>NLcoastN(z)-200&&z<-1700)continue;if(x>NLcoastS(z)-200&&z>1700)continue;
    ISL.push(["Îlot "+["des Mouettes","du Récif","aux Perles","du Phare","des Sirènes","de l'Ancre","du Vent","des Coquillages","de Nacre","du Corsaire","des Dauphins","de l'Écume","aux Tortues","du Lagon","des Brumes","du Trésor"][n],x,z,r]);n++}}

/* ---------- routes ---------- */
ROADS.push(
  [[-560,-1700],[-600,-2200],[-620,-2600],[-600,-2950]],
  [[-600,-2950],[-1100,-3050],[-1700,-3150],[-2300,-3170],[-2780,-3150]],
  [[-600,-2950],[-200,-3300],[300,-3650],[950,-3950]],
  [[-1100,-3050],[-1450,-3700],[-1750,-4300],[-1900,-4700]],
  [[-500,1700],[-700,2300],[-950,2900],[-1100,3380]],
  [[-1100,3380],[-600,3800],[0,4200],[650,4520]],
  [[-1100,3380],[-1600,4000],[-2000,4500],[-2250,4800]],
  [[-1100,3380],[-800,4300],[-500,5100],[-420,5300]]);

/* ---------- monstres ---------- */
Object.assign(K,{
  loupGivre:{n:"Loup du givre",hp:52,atk:12,def:5,spd:11,xp:15,jw:60,weak:"feu",s:"beast",c:["#e8f0f8","#9ab0c8"]},
  spectreG:{n:"Spectre des neiges",hp:50,atk:13,def:4,spd:10,xp:15,jw:58,weak:"feu",s:"ghost",c:["#bfe8ff","#7ab0e0"]},
  golemG:{n:"Golem de glace",hp:64,atk:12,def:8,spd:5,xp:17,jw:66,weak:"feu",s:"golem",c:["#a8d8f0","#5a8ab0"]},
  crabeGlace:{n:"Crabe des banquises",hp:50,atk:11,def:7,spd:6,xp:14,jw:56,weak:"foudre",s:"crab",c:["#9ac8e0","#4a7a9a"]},
  scorpion:{n:"Scorpion des dunes",hp:54,atk:13,def:6,spd:9,xp:15,jw:62,weak:"glace",s:"crab",c:["#d8a050","#7a4a1a"]},
  momie:{n:"Momie ensablée",hp:58,atk:12,def:5,spd:7,xp:15,jw:64,weak:"feu",s:"bandit",c:["#e8dcc0","#8a7a5a"]},
  vautour:{n:"Vautour des sables",hp:48,atk:13,def:4,spd:12,xp:15,jw:58,weak:"foudre",s:"wyvern",c:["#8a5a3a","#3a2a1a"]},
  djinn:{n:"Djinn du canyon",hp:60,atk:14,def:5,spd:10,xp:18,jw:72,weak:"glace",s:"demon",c:["#ff9a3a","#7a2a8a"]},
  crabeC:{n:"Crabe de corail",hp:50,atk:11,def:7,spd:6,xp:14,jw:56,weak:"foudre",s:"crab",c:["#ff7a6a","#c04a4a"]},
  harpie:{n:"Harpie des récifs",hp:48,atk:12,def:4,spd:12,xp:14,jw:56,weak:"foudre",s:"wyvern",c:["#5ac8c0","#2a6a8a"]},
  salamandre:{n:"Salamandre de lave",hp:62,atk:15,def:6,spd:9,xp:19,jw:76,weak:"glace",s:"demon",c:["#ff5a2a","#5a1a0a"]},
  golemLave:{n:"Golem de magma",hp:72,atk:14,def:9,spd:5,xp:20,jw:80,weak:"glace",s:"golem",c:["#4a3030","#ff6a2a"]},
  golemCristal:{n:"Gardien de cristal",hp:80,atk:15,def:10,spd:6,xp:24,jw:96,weak:"celeste",s:"golem",c:["#c08aff","#5a3a9a"]},
  chauveAbysse:{n:"Chauve-souris des abysses",hp:52,atk:14,def:4,spd:13,xp:18,jw:70,weak:"vent",s:"wyvern",c:["#4a2a6a","#1a0a2a"]}});

/* ---------- régions (zones de monstres) ---------- */
Object.assign(ZONES,{
  givre:{n:"Plaines de Givre",kinds:["loupGivre","yeti","spectreG"],lv:[30,37],cx:-900,cz:-3300,sp:1700,cnt:230},
  lacgele:{n:"Lac Gelé",kinds:["spectreG","golemG"],lv:[34,40],cx:-1500,cz:-3300,sp:450,cnt:30},
  givremonts:{n:"Pics d'Éternité",kinds:["golemG","yeti","loupGivre"],lv:[38,46],cx:-700,cz:-5000,sp:1900,cnt:200},
  banquise:{n:"Côte de la Banquise",kinds:["crabeGlace","loupGivre"],lv:[31,36],cx:-2700,cz:-3600,sp:900,cnt:60},
  desert:{n:"Désert d'Ardéa",kinds:["scorpion","momie","vautour"],lv:[32,40],cx:-1000,cz:3800,sp:2000,cnt:260},
  canyon:{n:"Canyon Écarlate",kinds:["djinn","scorpion","vautour"],lv:[38,46],cx:520,cz:4350,sp:900,cnt:120},
  cotesable:{n:"Côte des Sables",kinds:["crabeC","scorpion"],lv:[31,36],cx:-2600,cz:3800,sp:900,cnt:60},
  archipel:{n:"Île de Corail",kinds:["crabeC","harpie"],lv:[30,36],cx:-5600,cz:700,sp:300,cnt:40},
  brasier:{n:"Île Brasier",kinds:["salamandre","golemLave"],lv:[44,52],cx:-6300,cz:-1700,sp:380,cnt:46}});

/* ---------- habitants ---------- */
{const add=(id,town,dx,dz,n,look,o)=>NPCDEF.push([id,town,dx,dz,n,look,o]);
  // Givrelune
  add("nl_givre_aub","givrelune",-10,-12,"Aubergiste du Flocon d'Or",L("#7a4a2a","#4a2a1a","#e8e8e8"),{inn:1});
  add("nl_givre_epi","givrelune",12,-10,"Épicière de Givrelune",L("#3a6a9a","#1a3a5a","#d8a050"),{shop:"items"});
  add("nl_givre_arm","givrelune",14,8,"Armurier des glaces",L("#5a6a7a","#2a3a4a","#222222"),{gear:1});
  add("nl_givre_coach","givrelune",-26,4,"Cocher du traîneau",L("#8a3a2a","#5a1a1a","#5a3a1a",{hat:"#e8e8e8"}),{coach:1});
  add("nl_givre_maire","givrelune",0,16,"Bourgmestre Hiverne",L("#2a4a7a","#1a2a4a","#e8e8e8",{staff:"#bfe8ff"}),{say:["Bienvenue à Givrelune, voyageur ! Ici, la neige ne fond jamais.","Au nord se dressent les Pics d'Éternité. On raconte qu'une immense caverne de cristal s'ouvre sous la montagne : les Abysses de Cristal."]});
  add("nl_givre_p1","givrelune",-16,18,"Enfant emmitouflé",L("#c04a4a","#8a2a2a","#e8c060"),{small:1,say:["Tu as vu le lac gelé à l'ouest ? On peut marcher dessus ! Mais il y a des spectres…","Quand le ciel devient vert la nuit, c'est que les aurores dansent au-dessus du sanctuaire !"]});
  add("nl_givre_p2","givrelune",22,-20,"Chasseur de yétis",L("#6a5a4a","#3a2a1a","#3a2418"),{say:["Les yétis descendent des pics quand la tempête se lève. Garde un sort de feu sous la main.","Les loups du givre chassent en meute. Ne te laisse jamais encercler."]});
  // Port-Banquise
  add("nl_banq_aub","portbanquise",-8,-8,"Taverne de la Baleine",L("#5a4a3a","#3a2a1a","#a0522d"),{inn:1});
  add("nl_banq_epi","portbanquise",9,-7,"Marchand de fourrures",L("#8a6a4a","#5a4a2a","#e8e8e8",{hat:"#6a4a2a"}),{shop:"items"});
  add("nl_banq_coach","portbanquise",-16,6,"Cocher du traîneau",L("#3a5a3a","#1a3a1a","#5a3a1a",{hat:"#e8e8e8"}),{coach:1});
  add("nl_banq_p1","portbanquise",6,12,"Vieux pêcheur",L("#4a6a8a","#2a4a6a","#dddddd"),{say:["Les crabes des banquises pincent plus fort que les vagues d'hiver.","D'ici, un bateau peut te mener jusqu'aux îles de la mer de Corail, loin à l'ouest."]});
  // Névés et sanctuaire
  add("nl_neves_p1","neves",4,6,"Bergère des neiges",L("#e8e0d0","#a07a4a","#c04a2a"),{say:["Mes moutons ont une laine si épaisse qu'ils ne sentent jamais le froid.","Plus au nord, la montagne gronde. On dit qu'un gardien de cristal veille sous la roche."]});
  add("nl_neves_aub","neves",-6,-4,"Refuge des Névés",L("#6a4a2a","#3a2a1a","#e8e8e8"),{inn:1});
  add("nl_aur_moine","aurores",0,8,"Gardienne des Aurores",L("#5ac8a0","#2a6a5a","#e8e8e8",{staff:"#7affd0"}),{say:["Les aurores sont les rêves des anciens dragons, dit la légende.","Si tu cherches les Abysses de Cristal, suis la crête vers l'est. L'entrée brille comme une étoile tombée."]});
  // Sablor
  add("nl_sab_aub","sablor",-12,-10,"Caravansérail du Palmier",L("#c08a3a","#8a5a1a","#1a1a1a"),{inn:1});
  add("nl_sab_epi","sablor",14,-8,"Marchande d'épices",L("#c04a6a","#8a2a4a","#1a1a1a"),{shop:"items"});
  add("nl_sab_arm","sablor",16,10,"Forgeron du désert",L("#8a5a3a","#4a2a1a","#1a1a1a"),{gear:1});
  add("nl_sab_coach","sablor",-28,6,"Chamelier",L("#d8b070","#a07a3a","#1a1a1a",{hat:"#f4ecd8"}),{coach:1});
  add("nl_sab_vizir","sablor",0,18,"Vizir Kahled",L("#4a2a7a","#2a1a4a","#1a1a1a",{staff:"#ffd86b"}),{say:["Que les vents du désert te soient favorables ! Sablor est née autour de cette oasis il y a mille ans.","Au sud se dresse la Pyramide du Roi Solaire. Nul n'en est revenu… du moins, pas avec ses chaussures."]});
  add("nl_sab_p1","sablor",-18,20,"Porteur d'eau",L("#e8dcc0","#a08a5a","#3a2418"),{say:["L'eau de l'oasis est la plus pure de Fiora. Les scorpions, eux, préfèrent le sable brûlant.","Les momies ne sortent qu'à la tombée du jour. Méfie-toi du crépuscule."]});
  // Kharzem
  add("nl_khar_aub","kharzem",-9,-8,"Auberge de la Falaise",L("#b8583a","#7a2a1a","#1a1a1a"),{inn:1});
  add("nl_khar_epi","kharzem",10,-8,"Marchand de pierres",L("#8a3a2a","#5a1a1a","#e8e8e8"),{shop:"items"});
  add("nl_khar_coach","kharzem",-18,4,"Chamelier du canyon",L("#c8703a","#8a4a1a","#1a1a1a",{hat:"#f4ecd8"}),{coach:1});
  add("nl_khar_p1","kharzem",6,12,"Grimpeuse",L("#3a8a8a","#1a5a5a","#c04a2a"),{say:["Les djinns adorent les courants d'air chaud du canyon. Un sort de glace les calme vite.","Du haut des mesas, on voit la pyramide briller au coucher du soleil."]});
  // Camp nomade
  add("nl_nom_chef","campnomade",0,6,"Cheffe nomade Zaïna",L("#7a3a8a","#4a1a5a","#1a1a1a"),{say:["Nous suivons les dunes comme d'autres suivent les routes.","Le désert ne pardonne pas : emporte toujours de l'eau."]});
  add("nl_nom_epi","campnomade",-6,-4,"Marchand nomade",L("#c8a050","#8a6a2a","#1a1a1a"),{shop:"items"});
  // Port-Corail
  add("nl_cor_aub","portcorail",-9,-9,"Auberge du Lagon",L("#3a8ac0","#1a5a8a","#e8c060"),{inn:1});
  add("nl_cor_epi","portcorail",10,-8,"Marchande de perles",L("#ff8a8a","#c04a6a","#1a1a1a"),{shop:"items"});
  add("nl_cor_arm","portcorail",12,9,"Forgeronne des mers",L("#2a6a8a","#1a3a5a","#c04a2a"),{gear:1});
  add("nl_cor_coach","portcorail",-18,6,"Capitaine du port",L("#1a2a4a","#0a1a2a","#e8e8e8",{hat:"#1a1a1a"}),{coach:1});
  add("nl_cor_p1","portcorail",0,15,"Plongeuse",L("#5ac8c0","#2a6a8a","#3a2418"),{say:["Sous l'eau, les coraux brillent comme des joyaux. Les harpies, elles, préfèrent les rochers.","À l'ouest du nord fume l'Île Brasier. Les forgerons de là-bas travaillent la lave elle-même !"]});
  // Forgerons
  add("nl_forg_maitre","forgerons",0,6,"Maître forgeron Volkan",L("#4a3030","#2a1a1a","#ff8a3a"),{gear:1});
  add("nl_forg_p1","forgerons",-6,-4,"Apprentie forgeronne",L("#8a3a2a","#4a1a1a","#1a1a1a"),{say:["Le volcan nous donne le meilleur métal de Fiora. Mais les salamandres n'aiment pas partager.","Les golems de magma se forment là où la lave refroidit."]})}

/* ---------- quêtes des Terres Lointaines ---------- */
Object.assign(Q,{
  t1:{ch:20,t:"Les Terres Lointaines",g:"nl_givre_maire",rl:30,offer:()=>["Des terres nouvelles ont été découvertes au-delà des montagnes et des mers !","Va explorer le Lac Gelé, à l'ouest de Givrelune, et reviens me raconter."],steps:[{k:"goto",x:-1500,z:-3300,o:"Explore le Lac Gelé"},{k:"talk",npc:"nl_givre_maire",o:"Retourne voir le bourgmestre de Givrelune",say:["Un lac entier figé dans la glace ? Fascinant ! Prends ceci pour la route."]}],xp:4000,jw:3000,items:{potion:5}},
  t2:{ch:20,t:"Chasse dans le blizzard",g:"nl_givre_p2",rl:31,offer:()=>["Les loups du givre attaquent les traîneaux.","Chasse-en 8 dans les Plaines de Givre."],steps:[{k:"kill",kinds:["loupGivre"],n:8,zone:"givre",o:"Bats 8 loups du givre"},{k:"talk",npc:"nl_givre_p2",o:"Retourne voir le chasseur",say:["Bien joué ! Les traîneaux pourront repartir."]}],xp:4500,jw:3500},
  t3:{ch:20,t:"Les Abysses de Cristal",g:"nl_aur_moine",rl:40,offer:()=>["Sous les Pics d'Éternité dort une caverne immense.","Trouve son entrée et descends jusqu'au cœur de cristal."],steps:[{k:"goto",x:NLCAVE.x,z:NLCAVE.z,o:"Trouve l'entrée des Abysses de Cristal"},{k:"talk",npc:"nl_aur_moine",o:"Retourne voir la gardienne des Aurores",say:["Tu l'as vue… la lumière des Abysses. Garde ce cristal, il te protégera."]}],xp:7000,jw:6000},
  t4:{ch:20,t:"Le sable et les épices",g:"nl_sab_vizir",rl:32,offer:()=>["Les scorpions pillent nos caravanes d'épices.","Bats-en 8 dans le Désert d'Ardéa."],steps:[{k:"kill",kinds:["scorpion"],n:8,zone:"desert",o:"Bats 8 scorpions des dunes"},{k:"talk",npc:"nl_sab_vizir",o:"Retourne voir le vizir Kahled",say:["Les caravanes repartent ! Sablor te doit beaucoup."]}],xp:4500,jw:3800},
  t5:{ch:20,t:"La Pyramide du Roi Solaire",g:"nl_sab_vizir",rl:38,offer:()=>["Une lueur étrange sort de la pyramide chaque nuit.","Va voir ce qui s'y passe."],steps:[{k:"goto",x:NLPYR.x,z:NLPYR.z+40,o:"Rends-toi au pied de la Pyramide du Roi Solaire"},{k:"kill",kinds:["momie"],n:6,zone:"desert",o:"Bats 6 momies ensablées"},{k:"talk",npc:"nl_sab_vizir",o:"Retourne voir le vizir",say:["Les momies se rendorment… Tu es un vrai héros du désert."]}],xp:6000,jw:5000},
  t6:{ch:20,t:"Le feu de l'Île Brasier",g:"nl_cor_p1",rl:44,offer:()=>["Les forgerons de l'Île Brasier ne donnent plus de nouvelles.","Va voir ce qui se passe là-bas, et calme les salamandres."],steps:[{k:"goto",x:-6040,z:-1460,o:"Rejoins le Village des Forgerons"},{k:"kill",kinds:["salamandre"],n:6,zone:"brasier",o:"Bats 6 salamandres de lave"},{k:"talk",npc:"nl_forg_maitre",o:"Parle au maître forgeron Volkan",say:["Merci ! La forge peut rallumer ses feux. Prends cette lame, forgée dans la lave."]}],xp:8000,jw:7000}});
