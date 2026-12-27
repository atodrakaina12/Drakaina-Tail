/* ===== Fiora complet : toutes les guildes, les guildes noires, les donjons, nouvelles quêtes ===== */
/* --- îlot de la Tour du Paradis, au large d'Akaré --- */
const ISLET=[-640,120,72];
{const _hm=Hm;Hm=function(x,z){let h=_hm(x,z);const d=Math.hypot(x-ISLET[0],z-ISLET[1]);if(d<ISLET[2]*1.5){const hi=d<ISLET[2]?1.8+5*sst(clamp((ISLET[2]-d)/28,0,1)):1.8-(d-ISLET[2])*.45;if(hi>h)h=hi}return h}}

/* --- emplacements (ancien espace) --- */
const SITES=[];
function siteFree(x,z,r){if(x<-900||x>2150)return false;for(const t of TOWNS){if(Math.hypot(x-t.x,z-t.z)<t.r+r+(t.site?30:50))return false}
  if(roadD(x,z)<r+5)return false;for(const k in BOSS)if(Math.hypot(BOSS[k].x-x,BOSS[k].z-z)<r+30)return false;
  for(const c of CHESTS)if(Math.hypot(c[0]-x,c[1]-z)<r+6)return false;for(const s of SHARDS)if(Math.hypot(s[0]-x,s[1]-z)<r+6)return false;
  for(const id in Q)for(const s of Q[id].steps)if(s.k==="goto"&&Math.hypot(s.x-x,s.z-z)<r+10)return false;
  let lo=Hbase(x,z),hi=lo;for(let a=0;a<12;a++)for(const f of[.5,1]){const h=Hbase(x+Math.cos(a*.5236)*r*f,z+Math.sin(a*.5236)*r*f);if(h<lo)lo=h;if(h>hi)hi=h}
  if(lo<1.6||hi-lo>9)return false;const rg=region(x,z);if(["ocean","galuna","tenro","hakobe","iles","edolas","ruines"].includes(rg))return false;return true}
function addSite(o){let x=o.tx,z=o.tz;if(!o.fixed){let ok=false;for(let k=0;k<3000&&!ok;k++){const a=k*2.39996,rr=Math.sqrt(k)*8,xx=o.tx+Math.cos(a)*rr,zz=o.tz+Math.sin(a)*rr;if(siteFree(xx,zz,o.r)){x=xx;z=zz;ok=true}}if(!ok)console.warn("site introuvable",o.id)}
  let s=0;for(let a=0;a<8;a++)s+=Hbase(x+Math.cos(a)*o.r*.5,z+Math.sin(a)*o.r*.5);const h=o.h||Math.max(1.6,s/8);
  const t={id:o.id,n:o.n,x,z,r:o.r,h,site:o.kind,gnd:o.gnd||"pave",isl:o.isl?1:0};TOWNS.push(t);TOWN[o.id]=t;SITES.push(t);if(!o.isl)siteRoad(t);return t}
function siteRoad(t){let best=null,bd=1e9;for(const s of SEGS){const dx=s[2]-s[0],dz=s[3]-s[1],u=clamp(((t.x-s[0])*dx+(t.z-s[1])*dz)/(dx*dx+dz*dz||1),0,1),px=s[0]+dx*u,pz=s[1]+dz*u,d=Math.hypot(t.x-px,t.z-pz);if(d<bd){bd=d;best=[px,pz]}}
  if(!best||bd>420)return;const a=Math.atan2(best[1]-t.z,best[0]-t.x),e=[t.x+Math.cos(a)*t.r*.7,t.z+Math.sin(a)*t.r*.7];addRoad([e,best])}
function addRoad(pts){ROADS.push(pts);for(let i=0;i<pts.length-1;i++){const s=[pts[i][0],pts[i][1],pts[i+1][0],pts[i+1][1]];SEGS.push(s);
  for(let a=Math.floor((Math.min(s[0],s[2])-30)/SGC);a<=Math.floor((Math.max(s[0],s[2])+30)/SGC);a++)for(let b=Math.floor((Math.min(s[1],s[3])-30)/SGC);b<=Math.floor((Math.max(s[1],s[3])+30)/SGC);b++){const k=a+","+b;if(!SGR.has(k))SGR.set(k,[]);SGR.get(k).push(s)}}}
const FS={};
[["pegase","Guilde Pégase d'Azur",420,-380,34,"hall"],["lamya","Guilde Écaille de Lamya",500,320,34,"hall"],["sabre","Guilde Croc de Sabre",440,60,38,"hall"],
 ["cerbere","Guilde Quatuor Cerbère",110,300,30,"hall"],["sirene","Guilde Nageoire de Sirène",-250,330,30,"hall"],["kait","Refuge de Kaït",-130,140,30,"kait","herbe"],
 ["fees","Collines-aux-Fées",110,95,26,"fees","herbe"],["ogre","Guilde Ogre du Crépuscule",-140,40,20,"ogre"],["boisfer","Repaire de Bois-de-Fer",195,-470,30,"boisfer","cendre"],
 ["corbeau","Tour de la Queue du Corbeau",-210,-1250,28,"corbeau","cendre"],["nirvanis","Cité de Nirvanis",-110,320,48,"nirvanis","ruine"],["tartare","Cube de Tartare",260,-1420,50,"tartare","cendre"],
 ["dragons","Cimetière des Dragons",300,520,42,"dragons","os"]].forEach(([id,n,tx,tz,r,kind,gnd])=>{FS[id]=addSite({id,n,tx,tz,r,kind,gnd})});
FS.tour=addSite({id:"tour",n:"Tour du Paradis",tx:ISLET[0],tz:ISLET[1],r:40,kind:"tour",gnd:"ruine",fixed:1,isl:1,h:6});
DEST.tour=[ISLET[0]+46,ISLET[1]+4,"la Tour du Paradis"];

/* sol des sites (ancien espace) */
{const _tc=tcol;tcol=function(x,z,h,slope){for(const t of SITES){const d=Math.hypot(x-t.x,z-t.z);if(d<t.r){const ck=(Math.floor(x/1.6)+Math.floor(z/1.6))&1,n=hs(x,z);
      if(t.gnd==="herbe")return hex(d<t.r*.3?(ck?"#d8ccb8":"#cbbfa8"):n>.5?"#6ab858":"#5fac4e");if(t.gnd==="cendre")return hex(n>.5?"#5a5250":"#4a4446");
      if(t.gnd==="ruine")return hex(n>.6?"#8a8070":n>.3?"#7a7262":"#6a8a52");if(t.gnd==="os")return hex(n>.5?"#b8a888":"#a89878");
      return hex(d<t.r*.55?(ck?"#d8ccb8":"#cbbfa8"):n>.5?"#76b456":"#6aa84c")}}return _tc.apply(this,arguments)}}
{const _cg=cityGen;cityGen=function(){const S=window.CGSKIP||(window.CGSKIP=new Set()),add=SITES.filter(t=>TOWNS.includes(t));add.forEach(t=>S.add(t));try{return _cg.apply(this,arguments)}finally{add.forEach(t=>S.delete(t))}}}

/* --- monstres et boss --- */
Object.assign(K,{
 brigandF:{n:"Brigand de Bois-de-Fer",hp:44,atk:11,def:5,spd:9,xp:11,jw:40,weak:"celeste",s:"bandit",c:["#4a4a52","#8a3a2a"]},
 golemF:{n:"Golem de fer rouillé",hp:62,atk:12,def:9,spd:6,xp:14,jw:48,weak:"foudre",s:"golem",c:["#8a5a3a","#4a3a30"]},
 chauveF:{n:"Chauve-souris des tunnels",hp:34,atk:10,def:3,spd:12,xp:10,jw:30,weak:"celeste",s:"wyvern",c:["#3a2a4a","#8a4a6a"],sz:.5},
 glaceL:{n:"Spectre de glace",hp:48,atk:12,def:5,spd:10,xp:13,jw:44,weak:"feu",s:"ghost",c:["#c8e8ff","#6aa8e0"]},
 demonGl:{n:"Démon du givre",hp:56,atk:13,def:6,spd:9,xp:14,jw:50,weak:"feu",s:"demon",c:["#8ad0ff","#2a5a9a"],sz:.6},
 chevTour:{n:"Garde de la Tour",hp:60,atk:13,def:8,spd:9,xp:15,jw:56,weak:"foudre",s:"knight",c:["#3a3448","#8a7ad8"]},
 mageTour:{n:"Mage fanatique",hp:46,atk:14,def:5,spd:10,xp:15,jw:54,weak:"celeste",s:"bandit",c:["#2a2a44","#c0b0ff"]},
 spectreT:{n:"Spectre de la Tour",hp:50,atk:13,def:5,spd:11,xp:15,jw:52,weak:"celeste",s:"ghost",c:["#a8a0e8","#4a3a8a"]},
 golemN:{n:"Golem de Nirvanis",hp:70,atk:14,def:10,spd:6,xp:17,jw:60,weak:"foudre",s:"golem",c:["#b8a888","#6a5a8a"]},
 serpentN:{n:"Serpent des ruines",hp:54,atk:15,def:6,spd:11,xp:16,jw:58,weak:"glace",s:"wyvern",c:["#4a8a4a","#2a3a2a"]},
 mageN:{n:"Disciple de l'Oraison",hp:50,atk:15,def:6,spd:10,xp:16,jw:58,weak:"celeste",s:"bandit",c:["#3a1a4a","#d8c050"]},
 demonT:{n:"Démon de Tartare",hp:64,atk:16,def:8,spd:10,xp:18,jw:66,weak:"celeste",s:"demon",c:["#2a0a1a","#e03a3a"],sz:.65},
 ombreT:{n:"Ombre des Enfers",hp:54,atk:16,def:6,spd:12,xp:18,jw:62,weak:"celeste",s:"ghost",c:["#1a1020","#8a2ad8"]},
 chevT:{n:"Chevalier démoniaque",hp:72,atk:17,def:10,spd:8,xp:19,jw:70,weak:"celeste",s:"knight",c:["#1a1a22","#c02a3a"]},
 berceuse:{n:"Berceuse, le démon de la flûte",boss:1,l:19,hp:2300,atk:70,def:28,spd:8,xp:1500,jw:3400,weak:"celeste",s:"demon",c:["#3a5a2a","#8a2ad8"],sp:"Mélodie funèbre",sz:1.9},
 lioren:{n:"Lioren, mage de glace de Lamya",boss:1,l:24,hp:3000,atk:86,def:34,spd:10,xp:2200,jw:4500,weak:"feu",s:"knight",c:["#e8f4ff","#3a7ad8"],sp:"Bestiaire de glace",sz:1.2},
 glacior:{n:"Glacior, démon de glace millénaire",boss:1,l:29,hp:4400,atk:100,def:42,spd:7,xp:3600,jw:6500,weak:"feu",s:"demon",c:["#cfe8ff","#3a6aa8"],sp:"Hiver éternel",sz:2.3},
 jumeaux:{n:"Stellan et Rogan, dragons jumeaux",boss:1,l:30,hp:4800,atk:106,def:44,spd:11,xp:4000,jw:7500,weak:null,s:"knight",c:["#f4e8c0","#2a2a3a"],sp:"Rugissement jumeau",sz:1.3},
 ivarn:{n:"Ivarn, maître de la Queue du Corbeau",boss:1,l:32,hp:5600,atk:112,def:46,spd:10,xp:5000,jw:9000,weak:"celeste",s:"bandit",c:["#1a1a1a","#6a1a2a"],sp:"Plumes de papier",sz:1.4},
 pretreTour:{n:"Le Prêtre de la Tour céleste",boss:1,l:40,hp:10000,atk:150,def:60,spd:11,xp:16000,jw:30000,weak:"foudre",s:"knight",c:["#2a2a5a","#a8c8ff"],sp:"Météore céleste",sz:1.5},
 ozymar:{n:"Ozymar, maître de l'Oraison",boss:1,l:44,hp:12500,atk:165,def:64,spd:10,xp:21000,jw:38000,weak:"celeste",s:"bandit",c:["#2a0a3a","#e8d050"],sp:"Jugement de Nirvanis",sz:1.5},
 mardros:{n:"Mardros, roi des démons de Tartare",boss:1,l:50,hp:16000,atk:185,def:72,spd:10,xp:30000,jw:60000,weak:"celeste",s:"demon",c:["#1a0a14","#ff3a2a"],sp:"Malédiction des Enfers",sz:2.3},
 espritDragon:{n:"Esprit du dragon céleste",boss:1,l:55,hp:20000,atk:200,def:78,spd:12,xp:40000,jw:80000,weak:null,s:"wyvern",c:["#e8f0ff","#c9a24a"],sp:"Souffle des étoiles",sz:2.6}});
Object.assign(BGRP,{berceuse:[["brigandF",16],["brigandF",16]],glacior:[["glaceL",26],["demonGl",26]],pretreTour:[["chevTour",38],["mageTour",38]],ozymar:[["mageN",42],["mageN",42]],mardros:[["chevT",47],["demonT",47]]});
const DUN={boisfer:{n:"Repaire de Bois-de-Fer",fl:2,lv:[14,18],mons:["brigandF","golemF","chauveF"],boss:"berceuse",wall:"#4a4248",f1:"#3a3438",f2:"#2e2a2e",acc:"#a8502a",dark:1},
  lune:{n:"Temple de la Lune",fl:2,lv:[24,28],mons:["glaceL","demonGl","yeti"],boss:"glacior",wall:"#8a96a8",f1:"#c8d4e0",f2:"#b0bccc",acc:"#a07ad8"},
  tour:{n:"Tour du Paradis",fl:3,lv:[34,38],mons:["chevTour","mageTour","spectreT"],boss:"pretreTour",wall:"#3a3550",f1:"#2a2838",f2:"#34304a",acc:"#8ac8ff"},
  nirvana:{n:"Cité de Nirvanis",fl:3,lv:[38,42],mons:["golemN","serpentN","mageN"],boss:"ozymar",wall:"#a89878",f1:"#8a7e66",f2:"#9a8e74",acc:"#d8c050"},
  cube:{n:"Cube de Tartare",fl:4,lv:[44,48],mons:["demonT","ombreT","chevT"],boss:"mardros",wall:"#2a1a24",f1:"#1a1016",f2:"#24141e",acc:"#ff3a2a",dark:1}};
GEAR.push({t:9,arme:"Croc du dragon céleste",tenue:"Écailles du dragon céleste",a:160,d:130,hp:560,p:0},{t:10,arme:"Sceptre des douze clés",tenue:"Robe zodiacale",a:145,d:120,hp:500,p:0});

/* --- PNJ --- */
NPCDEF.push(
 ["aurele","pegase",-6,22,"Maître Aurèle de Pégase d'Azur",L("#f4f4ff","#3a7ad8","#e8c070",{hat:"#ff8ad8"})],["pegM","pegase",6,22,"Mage de Pégase d'Azur",L("#3a7ad8","#f4f4ff","#2a1a10"),{say:["Le parfum, le style, l'élégance : voilà la magie de Pégase d'Azur !","Notre maître dit qu'un vrai mage doit toujours être beau… même au combat."]}],
 ["ouragane","lamya",-6,22,"Dame Ouragane d'Écaille de Lamya",L("#3a8a5a","#1a4a2a","#dddddd")],["lioren","lamya",8,22,"Lioren, mage de glace",L("#e8f4ff","#3a7ad8","#c8d8e8"),{duel:"lioren",say:["Je n'affronte que les mages qui ont fait leurs preuves."]}],
 ["gorran","sabre",-7,24,"Maître Gorran de Croc de Sabre",L("#c9a24a","#3a2a1a","#2a1a10",{hat:"#c9a24a"})],["jumeaux","sabre",8,24,"Stellan et Rogan",L("#f4e8c0","#2a2a3a","#f0e0a0"),{duel:"jumeaux",say:["Les dragons jumeaux ne perdent jamais. Reviens quand tu seras digne de nous."]}],
 ["gouyar","cerbere",-6,20,"Maître Gouyar du Quatuor Cerbère",L("#8a3a2a","#4a1a10","#3a2418")],["cerbM","cerbere",6,20,"Mage sauvage",L("#6a4a2a","#3a2a1a","#1a1a1a"),{say:["SAUVAAAGE ! Au Quatuor Cerbère, on se bat avec les tripes !"]}],
 ["kaira","sirene",-6,20,"Dame Kaïra de Nageoire de Sirène",L("#ff8ab0","#2ab0c0","#1a1a2a")],["sirM","sirene",6,20,"Mage de Nageoire de Sirène",L("#2ab0c0","#ff8ab0","#e8c070"),{say:["Ici, pas d'hommes dans la guilde. Mais les voyageurs sont toujours les bienvenus."]}],
 ["ombel","kait",0,10,"Vieil Ombel du Refuge de Kaït",L("#c8a060","#6a4a2a","#dddddd")],["kaitM","kait",-8,4,"Petite mage du Refuge",L("#3a8ad8","#f4f4ff","#2a3a8a"),{small:1,say:["Le Refuge de Kaït est tout petit… mais on s'entraide tous ici !","Mon amie Exceed est partie explorer et ne revient pas…"]}],
 ["intendante","fees",-5,16,"Intendante des Collines-aux-Fées",L("#a81e2a","#f4ecd8","#c03a2a")],["astro","fees",17,5,"Hélia l'Astrologue",L("#1a1a4a","#c9a24a","#e8e8ff",{hat:"#1a1a4a"}),{secret:1,say:["Les étoiles murmurent… douze clés dorées dorment dans Fiora."]}],
 ["collecteur","ogre",0,14,"Collecteur de l'Ogre du Crépuscule",L("#3a2a3a","#1a1a1a","#5a3a1a")],
 ["cheminot","boisfer",-4,22,"Cheminot blessé",L("#4a5a7a","#2a3a4a","#3a2418",{hat:"#2a3a4a"})],
 ["eclaireur","corbeau",0,22,"Éclaireur du Conseil",L("#e8e8f0","#3a3a5a","#5a3a1a")],["ivarnN","corbeau",-6,2,"Ivarn",L("#1a1a1a","#6a1a2a","#dddddd"),{duel:"ivarn",say:["Ma guilde n'existe pas. Toi non plus, d'ailleurs."]}],
 ["lyse","nirvanis",0,30,"Archéologue Lyse",L("#c8a060","#4a6a3a","#d8a050",{hat:"#8a6a3a"})],
 ["conseilT","tartare",0,34,"Mage du Conseil (avant-poste)",L("#f4f4ff","#2a3a8a","#3a2418")],
 ["gardienOs","dragons",-10,24,"Gardien des os",L("#8a7a5a","#4a3a2a","#eeeeee",{staff:"#c8b888"})],["crane","dragons",14,-18,"Crâne de dragon",L("#e8dcc0","#c8b898","#e8dcc0"),{secret:1,duel:"espritDragon",say:["(Le crâne est froid. Un souffle très ancien semble y dormir…)"]}],
 ["exceed","dragons",-26,-10,"Mistigri l'Exceed",L("#f4f4ff","#3a8ad8","#f4f4ff"),{small:1,secret:1,say:["Aye ! … Euh, tu n'as rien vu, d'accord ?"]}],
 ["ancienT","tour",-4,30,"Ancien esclave de la Tour",L("#8a8070","#5a5040","#bbbbbb")],["passeurT","tour",18,6,"Passeur des brumes",L("#4a6a8a","#2a4a6a","#ddd",{hat:"#e8d070"}),{boat:"akane"}],
 ["passeurTA","akane",-22,10,"Passeur des brumes",L("#4a6a8a","#2a4a6a","#ddd",{hat:"#e8d070"}),{boat:"tour"}]);
/* boss : positions de repère (invisibles) pour la boussole */
{const at=(id,dx,dz)=>({x:FS[id].x+(dx||0),z:FS[id].z+(dz||0),hidden:1});
  Object.assign(BOSS,{berceuse:at("boisfer"),lioren:at("lamya",8,22),jumeaux:at("sabre",8,24),ivarn:at("corbeau",-6,2),pretreTour:at("tour"),ozymar:at("nirvanis"),mardros:at("tartare"),espritDragon:at("dragons",14,-18),
    glacior:{x:TOWN.galuna.x,z:TOWN.galuna.z-30,hidden:1}})}

/* --- quêtes --- */
Object.assign(Q,{
 m20:{main:1,ch:11,t:"Le conseil des maîtres",g:"doyen",req:["m19"],rl:36,offer:()=>["Les maîtres des guildes officielles se réunissent : une ancienne tour s'est rallumée au large d'Akaré.","Va voir maître Gorran de Croc de Sabre, près de Crocéa. Il coordonne l'alliance."],
  steps:[{k:"talk",npc:"gorran",o:"Rejoins maître Gorran à la guilde Croc de Sabre (est de Crocéa)",say:["Drakaina Tail… vous êtes bruyants, mais on dit que vous êtes forts. Tant mieux.","La Tour du Paradis, sur son îlot à l'ouest d'Akaré, s'illumine chaque nuit. Un prêtre fou y rassemble des fanatiques.","Le passeur des brumes, à Akaré, te conduira là-bas."]},
   {k:"talk",npc:"passeurTA",o:"Trouve le passeur des brumes à Akaré Resort",say:["La Tour ? Personne n'en revient… Mais pour un mage de Drakaina Tail, je veux bien ramer."]}],xp:3000,jw:6000},
 m21:{main:1,ch:11,t:"La Tour du Paradis",g:"passeurTA",req:["m20"],rl:38,offer:()=>["Embarque avec moi, puis grimpe la tour étage par étage. Le prêtre t'attend au sommet."],
  steps:[{k:"talk",npc:"ancienT",o:"Débarque sur l'îlot et parle à l'ancien esclave de la Tour",say:["Tu es venu nous libérer ? La tour a trois étages. Le prêtre est tout en haut, près du grand cristal."]},
   {k:"boss",boss:"pretreTour",o:"Gravis la Tour du Paradis et terrasse le Prêtre de la Tour céleste"},{k:"talk",npc:"ancienT",o:"Retourne voir l'ancien esclave",say:["La lumière de la tour s'éteint enfin… Merci. Nous allons pouvoir rentrer chez nous."]}],xp:16000,jw:30000,items:{hipot:5,plume:2}},
 m22:{main:1,ch:12,t:"L'alliance contre l'Oraison",g:"gorran",req:["m21"],rl:40,offer:()=>["La guilde noire de l'Oraison cherche Nirvanis, une cité capable d'inverser le cœur des gens.","Il nous faut l'alliance : Pégase d'Azur, Écaille de Lamya et le Refuge de Kaït."],
  steps:[{k:"talk",npc:"aurele",o:"Convaincs maître Aurèle de Pégase d'Azur (près de Hosenkaï)",say:["Une alliance ? Quelle idée magnifique ! Mes plus beaux mages sont à vous."]},
   {k:"talk",npc:"ouragane",o:"Convaincs Dame Ouragane d'Écaille de Lamya (près de Margarel)",say:["Hmpf. Je tourne, je tourne… et j'accepte. Lioren vous rejoindra."]},
   {k:"talk",npc:"ombel",o:"Rejoins le vieil Ombel au Refuge de Kaït (au sud de Magnélia)",say:["Nirvanis… Mon peuple l'a construite autrefois. Il faut l'arrêter avant qu'elle ne se réveille.","L'archéologue Lyse campe dans les ruines. Elle connaît les entrées."]},
   {k:"talk",npc:"lyse",o:"Retrouve l'archéologue Lyse à la Cité de Nirvanis",say:["Les disciples de l'Oraison sont déjà à l'intérieur ! Le passage principal est sous la grande pyramide."]}],xp:9000,jw:16000},
 m23:{main:1,ch:12,t:"Le cœur de Nirvanis",g:"lyse",req:["m22"],rl:42,offer:()=>["Traverse les trois niveaux de la cité et brise le sceptre d'Ozymar avant qu'il n'active Nirvanis."],
  steps:[{k:"boss",boss:"ozymar",o:"Descends dans Nirvanis et vaincs Ozymar, maître de l'Oraison"},{k:"talk",npc:"ombel",o:"Retourne au Refuge de Kaït annoncer la nouvelle",say:["Nirvanis s'est rendormie… À jamais, j'espère. Le Refuge te sera toujours ouvert."]}],xp:21000,jw:38000,items:{hiether:4,plume:2}},
 m24:{main:1,ch:13,t:"Un cube dans le ciel",g:"doyen",req:["m23"],rl:44,offer:()=>["Un cube noir flotte au-dessus des terres du Grand Nord. La guilde Tartare, celle des démons, s'y cache.","Le Conseil a monté un avant-poste juste en dessous. Va les aider."],
  steps:[{k:"talk",npc:"conseilT",o:"Rejoins l'avant-poste du Conseil sous le Cube de Tartare (Grand Nord)",say:["Le Cube est relié au sol par un portail. Les démons en sortent chaque nuit.","Entre et réduis leurs troupes, nous tiendrons la position."]},
   {k:"kill",kinds:["demonT","ombreT","chevT"],n:8,zone:"nordlointain",o:"Bats 8 démons à l'intérieur du Cube de Tartare"},{k:"talk",npc:"conseilT",o:"Fais ton rapport à l'avant-poste",say:["Leur roi, Mardros, est au dernier étage du Cube. C'est notre seule chance."]}],xp:14000,jw:24000},
 m25:{main:1,ch:13,t:"Le roi des démons",g:"conseilT",req:["m24"],rl:48,offer:()=>["Monte jusqu'au sommet du Cube et abats Mardros. Fiora entier compte sur toi."],
  steps:[{k:"boss",boss:"mardros",o:"Atteins le sommet du Cube de Tartare et vaincs Mardros"},{k:"talk",npc:"doyen",o:"Rentre à Magnélia, auprès du doyen Albéric",say:["Tartare, l'Oraison, la Tour… Tu as sauvé Fiora plus de fois que je ne peux le compter.","Toutes les guildes du royaume chantent ton nom. Tu es désormais une légende de Drakaina Tail."]}],xp:32000,jw:60000,items:{plume:5,hiether:5}},
 /* secondaires des guildes */
 f1:{ch:11,t:"Les ailes de Pégase",g:"aurele",rl:16,offer:()=>["Des yétis ont saccagé la terrasse de notre guilde. Quelle horreur pour le style !","Chasse-en 6 dans les monts de Hosenkaï."],steps:[{k:"kill",kinds:["yeti"],n:6,zone:"hosenka",o:"Bats 6 yétis dans les monts de Hosenkaï"},{k:"talk",npc:"aurele",o:"Retourne voir maître Aurèle",say:["Magnifique ! Voici un parfum… euh, une récompense."]}],xp:1800,jw:2400,items:{hiether:1}},
 f2:{ch:11,t:"Un message parfumé",g:"aurele",req:["f1"],rl:18,offer:()=>["Porte cette lettre à Dame Ouragane, à Écaille de Lamya. Ne la lis pas, c'est un poème."],steps:[{k:"talk",npc:"ouragane",o:"Porte la lettre à Dame Ouragane (près de Margarel)",say:["Un poème d'Aurèle ? Encore ? … Bon. Merci, voyageur."]}],xp:1200,jw:1500},
 f3:{ch:11,t:"Les rivages de Lamya",g:"ouragane",rl:17,offer:()=>["Les monstres des rivages harcèlent nos pêcheurs. Fais-moi tourner tout ça !"],steps:[{k:"kill",kinds:["crabe","chevalier"],n:6,zone:"margaret",o:"Bats 6 monstres sur les rivages de Margarel"},{k:"talk",npc:"ouragane",o:"Retourne voir Dame Ouragane",say:["Bien. Je ne te fais pas tourner, cette fois."]}],xp:2000,jw:2600,items:{hipot:2}},
 f4:{ch:11,t:"Le défi de Lioren",g:"ouragane",req:["f3"],rl:22,offer:()=>["Lioren veut mesurer sa glace à un mage de Drakaina Tail. Ne le déçois pas."],steps:[{k:"boss",boss:"lioren",o:"Affronte Lioren devant la guilde Écaille de Lamya"},{k:"talk",npc:"ouragane",o:"Retourne voir Dame Ouragane",say:["Lioren a enfin trouvé un rival. Il en avait besoin."]}],xp:3000,jw:4500,items:{plume:1}},
 f5:{ch:11,t:"L'entraînement des tigres",g:"gorran",rl:22,offer:()=>["À Croc de Sabre, seuls les forts restent. Prouve ta valeur : bats 8 chevaliers runiques dans les plaines de Crocéa."],steps:[{k:"kill",kinds:["chevalier"],n:8,zone:"crocus_plaine",o:"Bats 8 chevaliers runiques dans les plaines de Crocéa"},{k:"talk",npc:"gorran",o:"Retourne voir maître Gorran",say:["Pas mal. Pas mal du tout."]}],xp:2600,jw:3600},
 f6:{ch:11,t:"Les dragons jumeaux",g:"gorran",req:["f5"],rl:28,offer:()=>["Stellan et Rogan, nos tueurs de dragons, veulent t'affronter. Ensemble."],steps:[{k:"boss",boss:"jumeaux",o:"Affronte Stellan et Rogan devant Croc de Sabre"},{k:"talk",npc:"gorran",o:"Retourne voir maître Gorran",say:["Les jumeaux… battus ? Croc de Sabre a beaucoup à apprendre de Drakaina Tail."]}],xp:4200,jw:7500,items:{hiether:2}},
 f7:{ch:11,t:"SAUVAGE !",g:"gouyar",rl:12,offer:()=>["Les sangliers des plaines du sud défoncent nos tonneaux ! Montre-leur ce qu'est un vrai mage sauvage !"],steps:[{k:"kill",kinds:["sanglier"],n:6,zone:"sud",o:"Bats 6 sangliers dans les plaines du sud"},{k:"talk",npc:"gouyar",o:"Retourne voir maître Gouyar",say:["SAUVAAAGE ! Tu es des nôtres, l'ami !"]}],xp:900,jw:1400,items:{potion:3}},
 f8:{ch:11,t:"Le tonneau de Gouyar",g:"gouyar",req:["f7"],rl:15,offer:()=>["Mon meilleur tonneau a roulé jusqu'au Cimetière des Dragons, au sud. Ne me demande pas comment."],steps:[{k:"talk",npc:"gardienOs",o:"Cherche le tonneau auprès du gardien du Cimetière des Dragons",say:["Un tonneau ? Ah, celui qui sentait la bière… Tiens, prends-le et laisse les os dormir."]},{k:"talk",npc:"gouyar",o:"Rapporte le tonneau à maître Gouyar",say:["MON TONNEAU ! Je t'aime, l'ami."]}],xp:1400,jw:2000},
 f9:{ch:11,t:"Les pinces de la plage",g:"kaira",rl:9,offer:()=>["Les crabes géants envahissent les plages d'Akaré. Débarrasse-nous de 6 d'entre eux."],steps:[{k:"kill",kinds:["crabe"],n:6,zone:"akane",o:"Bats 6 crabes sur les plages d'Akaré"},{k:"talk",npc:"kaira",o:"Retourne voir Dame Kaïra",say:["Parfait. Les sirènes n'oublient jamais un service rendu."]}],xp:700,jw:1100,items:{ether:2}},
 f10:{ch:11,t:"Les sirènes et la tour",g:"kaira",req:["f9"],rl:13,offer:()=>["On voit d'étranges lueurs sur l'îlot de la Tour. Va demander au passeur des brumes, à Akaré, ce qu'il a vu."],steps:[{k:"talk",npc:"passeurTA",o:"Interroge le passeur des brumes à Akaré",say:["Des lueurs ? Des chants, aussi. La nuit, la tour appelle. N'y va pas trop tôt…"]},{k:"talk",npc:"kaira",o:"Rapporte ce que tu as appris à Dame Kaïra",say:["Une tour qui appelle… Nous garderons l'œil ouvert."]}],xp:900,jw:1300},
 f11:{ch:11,t:"Un toit pour le Refuge",g:"ombel",rl:7,offer:()=>["Les loups des plaines ont abîmé nos tentes. Chasse-en 6, que nos petits dorment tranquilles."],steps:[{k:"kill",kinds:["loup","champi"],n:6,zone:"plaine",o:"Bats 6 monstres dans les plaines de Magnélia"},{k:"talk",npc:"ombel",o:"Retourne voir le vieil Ombel",say:["Merci. Le Refuge est petit, mais il a un grand cœur."]}],xp:450,jw:700,items:{potion:2}},
 f12:{ch:11,t:"Le gâteau volé",g:"intendante",rl:5,offer:()=>["Quelqu'un a mangé le gâteau aux fraises de notre résidente la plus redoutable. Il faut en racheter un, VITE.","La cuisinière Margot de Magnélia en fait de très bons."],steps:[{k:"talk",npc:"cuisine",o:"Demande un gâteau aux fraises à la cuisinière Margot (Magnélia)",say:["Un gâteau aux fraises ? Pour les Collines-aux-Fées ? Je comprends l'urgence. Tiens !"]},{k:"talk",npc:"intendante",o:"Rapporte le gâteau aux Collines-aux-Fées",say:["Tu nous as sauvé la vie. Littéralement."]}],xp:300,jw:600,items:{potion:2}},
 f13:{ch:11,t:"Les dettes de l'Ogre",g:"collecteur",rl:9,offer:()=>["Des bandits ont volé notre recette à Onibra. On récupère toujours ce qu'on nous doit."],steps:[{k:"kill",kinds:["bandit"],n:5,zone:"onibus",o:"Bats 5 mages bandits dans les collines d'Onibra"},{k:"talk",npc:"collecteur",o:"Retourne voir le collecteur de l'Ogre",say:["Hé hé. Tu ferais un bon collecteur. On se reverra."]}],xp:650,jw:1500},
 f14:{ch:11,t:"La gare assiégée",g:"cheminot",rl:14,offer:()=>["Des brigands de Bois-de-Fer ont pris la ligne d'Oshibara. Repousse-les dans les environs."],steps:[{k:"kill",kinds:["bandit","spectre"],n:6,zone:"oshibana",o:"Bats 6 ennemis dans les environs d'Oshibara"},{k:"talk",npc:"cheminot",o:"Retourne voir le cheminot",say:["Merci… Mais leur chef est encore dans le repaire, avec une flûte maudite."]}],xp:1300,jw:2000,items:{hipot:1}},
 f15:{ch:11,t:"La flûte Berceuse",g:"cheminot",req:["f14"],rl:17,offer:()=>["Entre dans le repaire de Bois-de-Fer. Au fond, la flûte a réveillé un démon : Berceuse. Détruis-le avant qu'il ne joue."],steps:[{k:"boss",boss:"berceuse",o:"Traverse le repaire de Bois-de-Fer et détruis Berceuse"},{k:"talk",npc:"cheminot",o:"Retourne voir le cheminot",say:["Plus de musique maudite… Les trains vont pouvoir repartir !"]}],xp:2400,jw:3400,items:{hiether:1,plume:1}},
 f16:{ch:11,t:"Le démon sous la lune",g:"chef",req:["m13"],rl:25,offer:()=>["Sous notre temple dort Glacior, un démon de glace scellé depuis mille ans. Le sceau se fissure.","Descends dans le temple de la Lune et achève-le, je t'en prie."],steps:[{k:"boss",boss:"glacior",o:"Descends dans le Temple de la Lune (île Galunéa) et vaincs Glacior"},{k:"talk",npc:"chef",o:"Retourne voir le chef de Galunéa",say:["La lune est redevenue blanche… Notre île respire enfin."]}],xp:3800,jw:6500,items:{plume:2}},
 f17:{ch:11,t:"Les os qui chantent",g:"gardienOs",rl:20,offer:()=>["La nuit, les os chantent et les bêtes deviennent folles. Calme celles des plaines lointaines."],steps:[{k:"kill",kinds:["sanglier","chevalier"],n:8,zone:"sudlointain",o:"Bats 8 monstres dans les plaines lointaines"},{k:"talk",npc:"gardienOs",o:"Retourne voir le gardien des os",say:["Les os se taisent. Merci, voyageur."]}],xp:2200,jw:3000},
 f18:{ch:11,t:"Les plumes noires",g:"eclaireur",rl:28,offer:()=>["La Queue du Corbeau envoie ses bêtes sur les routes du Grand Nord. Bats-en 8."],steps:[{k:"kill",kinds:["yeti","loupN","golemP","spectre"],n:8,zone:"nordlointain",o:"Bats 8 monstres dans les terres du Grand Nord"},{k:"talk",npc:"eclaireur",o:"Retourne voir l'éclaireur",say:["Leur maître, Ivarn, se montre parfois devant la tour. Fais attention."]}],xp:3600,jw:5000},
 f19:{ch:11,t:"Le maître qui n'existe pas",g:"eclaireur",req:["f18"],rl:31,offer:()=>["Ivarn dirige une guilde qui n'existe officiellement pas. Arrête-le."],steps:[{k:"boss",boss:"ivarn",o:"Affronte Ivarn devant la tour de la Queue du Corbeau"},{k:"talk",npc:"eclaireur",o:"Retourne voir l'éclaireur",say:["Ivarn est vaincu… Le Conseil t'en sera reconnaissant."]}],xp:5000,jw:9000,items:{hiether:2,plume:1}},
 /* secrètes */
 x1:{ch:11,secret:1,t:"Les douze clés du Zodiaque",g:"astro",rl:1,offer:()=>["Douze clés dorées sont cachées dans Fiora, une par constellation.","Elles brillent faiblement… cherche près des grandes villes, des guildes et des lieux oubliés."],
  steps:[{k:"zod",n:12,o:"Trouve les clés du Zodiaque cachées dans Fiora"},{k:"talk",npc:"astro",o:"Rapporte les douze clés à Hélia l'Astrologue",say:["Les douze… Tu les as toutes trouvées. Le ciel lui-même te salue.","Ce sceptre et cette robe ont été tissés avec la lumière des étoiles. Ils sont à toi."]}],xp:8000,jw:20000,gear:10},
 x2:{ch:11,secret:1,t:"L'Exceed égaré",g:"exceed",rl:13,offer:()=>["Aye… Je cherchais un œuf d'Exceed, il a roulé dans la forêt de l'Est. Tu m'aides ?"],
  steps:[{k:"goto",x:150,z:-60,r:4,label:"L'œuf d'Exceed",o:"Cherche l'œuf d'Exceed caché dans la forêt de l'Est"},{k:"talk",npc:"exceed",o:"Rapporte l'œuf à Mistigri",say:["Aye sir ! Tu es génial ! Je vais l'appeler… Poisson. Non ? Bon, on verra."]}],xp:1500,jw:3000,items:{plume:2,hiether:1}},
 x3:{ch:11,secret:1,t:"Le souffle des étoiles",g:"crane",rl:40,offer:()=>["(Une voix immense résonne dans le crâne.)","« Petit mage… prouve-moi que les humains méritent encore la magie des dragons. »"],
  steps:[{k:"boss",boss:"espritDragon",o:"Affronte l'Esprit du dragon céleste au Cimetière des Dragons"},{k:"talk",npc:"gardienOs",o:"Raconte ce qui s'est passé au gardien des os",say:["Tu as… parlé avec un dragon ? Alors ces écailles sont à toi. Elles brillaient depuis cette nuit."]}],xp:30000,jw:60000,gear:9}});

/* --- mécanique : duels, quêtes secrètes, équipement, clés --- */
{const _t=talk;talk=function(n){if(n&&n.duel){const q=actives().find(id=>{const s=step(id);return s.k==="boss"&&s.boss===n.duel});
    if(q&&!P.boss[n.duel])return say(n.n,[n.id==="crane"?"(Le crâne s'illumine. Le ciel se met à trembler…)":"Alors, c'est toi ? Très bien, montre-moi ce que vaut Drakaina Tail !"],[{t:"Combattre !",f:()=>bossFight(n.duel)},{t:"Pas maintenant"}])}return _t.apply(this,arguments)}}
{const _m=mark;mark=function(n){const r=_m(n);if(n&&n.secret&&r!=="?")return"";return r}}
{const _c=complete;complete=function(id,msgs){_c(id,msgs);const g=Q[id].gear;if(g){P.gear.hero=P.gear.hero||{a:0,t:0};P.gear.hero.a=Math.max(P.gear.hero.a,g);P.gear.hero.t=Math.max(P.gear.hero.t,g);toast("Équipement légendaire : "+GEAR[g-1].arme+" et "+GEAR[g-1].tenue,"gold")}}}
{const _st=stepText;stepText=function(id){const s=step(id);if(s&&s.k==="zod")return s.o+" ("+zodN()+"/12)";return _st(id)}}
const zodN=()=>Object.keys((P&&P.zk)||{}).length;
ACH.push(["fl_tour","La Tour s'éteint","Vaincre le Prêtre de la Tour céleste",()=>P.boss.pretreTour,"Libérateur de la Tour",3000],["fl_nirv","Cœur pur","Vaincre Ozymar à Nirvanis",()=>P.boss.ozymar,"Gardien de Nirvanis",4000],
  ["fl_tart","Légende de Fiora","Vaincre Mardros, roi des démons",()=>P.boss.mardros,"Légende de Fiora",8000],["fl_zod","Constellationniste","Trouver les douze clés du Zodiaque",()=>zodN()>=12,"Constellationniste",5000],
  ["fl_drag","Ami des dragons","Vaincre l'Esprit du dragon céleste",()=>P.boss.espritDragon,"Ami des dragons",10000],["fl_guil","Tour des guildes","Terminer 10 quêtes des guildes de Fiora",()=>Object.keys(Q).filter(id=>/^f\d/.test(id)&&done(id)).length>=10,"Ambassadeur des guildes",3000]);

/* --- constructions (ancien espace, pendant la génération) --- */
function fBuild(){const ss=seed;seed=4747;
  const gyS=(x,z)=>ground(x,z)-.2;
  const ent=(x,z,k,town,nm,th)=>ENTR.push({x,z,ox:0,oz:1,k,town,seed:Math.abs(Math.round(x*7+z*13))+11,nm,th});
  const emblem=(g,x,y,z,c1,c2)=>{cyl(g,T({x,y,z,rx:Math.PI/2}),2.2,2.2,.25,18,c1);cyl(g,T({x,y,z:z+.14,rx:Math.PI/2,w:-.4}),1.3,1.3,.12,6,c2)};
  const win=(g,x,y,z,ry)=>box(g,T({x,y,z,ry,w:-.6}),1.2,1.5,.15,"#ffe9a8");
  function hall(t,o){const x=t.x,z=t.z-(o.back||4),w=o.w,d=o.d,h=o.h,g=CG(x,z),y=gyS(x,z),fz=z+d/2;
    box(g,T({x,y:y-.4,z}),w+1.6,.7,d+1.6,o.base||"#9a8e80");box(g,T({x,y,z}),w,h,d,o.wall);box(g,T({x,y:y+h-.5,z}),w+.3,.55,d+.3,o.trim);
    for(let k=1;k<Math.max(2,Math.floor(h/4));k++){const yy=y+k*3.6-1.4;for(let i=0;i<Math.floor(w/4);i++){const wx=x-w/2+2+i*4;if(Math.abs(wx-x)<2.5&&k===1)continue;win(g,wx,yy,fz+.05,0)}for(let i=0;i<Math.floor(d/4);i++){const wz=z-d/2+2+i*4;win(g,x-w/2-.05,yy,wz,Math.PI/2);win(g,x+w/2+.05,yy,wz,Math.PI/2)}}
    box(g,T({x,y,z:fz+.1}),2.8,3.8,.3,"#3a2414");box(g,T({x,y:y+3.8,z:fz+.3}),3.6,.5,.7,o.trim);
    if(o.roof==="gable")roof(g,T({x,y:y+h,z}),w+1.2,d+1.2,Math.min(w,d)*.45,o.rc);
    else if(o.roof==="dome"){cyl(g,T({x,y:y+h,z}),Math.min(w,d)*.36,Math.min(w,d)*.36,2,16,o.trim);sph(g,T({x,y:y+h+2,z,sy:.75}),Math.min(w,d)*.36,o.rc,14,7);cyl(g,T({x,y:y+h+2+Math.min(w,d)*.27,z}),.25,0,4,6,"#c9a24a")}
    else if(o.roof==="pagoda"){let ww=w+2,dd=d+2,yy=y+h;for(let i=0;i<3;i++){roof(g,T({x,y:yy,z}),ww,dd,2.4,o.rc);box(g,T({x,y:yy+1.2,z}),ww*.62,3.6,dd*.62,o.wall);yy+=4.6;ww*=.66;dd*=.66}cyl(g,T({x,y:yy,z}),.3,0,5,6,"#c9a24a")}
    else if(o.roof==="flat"){box(g,T({x,y:y+h,z}),w+.6,.5,d+.6,o.trim);for(let i=0;i<=w/2.4;i++)for(const sz of[-1,1])box(g,T({x:x-w/2+i*2.4,y:y+h+.5,z:z+sz*d/2}),1.1,1.3,.8,o.trim);for(let i=0;i<=d/2.4;i++)for(const sx of[-1,1])box(g,T({x:x+sx*w/2,y:y+h+.5,z:z-d/2+i*2.4}),.8,1.3,1.1,o.trim)}
    for(const tw of o.towers||[]){const tx=x+tw[0],tz=z+tw[1];cyl(g,T({x:tx,y,z:tz}),tw[2],tw[2]*.92,tw[3],10,o.wall);cyl(g,T({x:tx,y:y+tw[3],z:tz}),tw[2]*1.2,0,tw[2]*2.2,10,o.rc);addC(tx,tz,tw[2]+.2)}
    emblem(g,x,y+h*.72,fz+.2,o.em1,o.em2);for(const sx of[-1,1]){box(g,T({x:x+sx*(w/2-2.2),y:y+h*.3,z:fz+.25}),1.6,h*.55,.12,o.em1);box(g,T({x:x+sx*(w/2-2.2),y:y+h*.3,z:fz+.3,w:-.2}),.5,.5,.12,o.em2)}
    addB(x-w/2,z-d/2,x+w/2,z+d/2);SIGNS.push({t:t.n,x,y:y+h+(o.roof==="pagoda"?16:o.roof==="dome"?Math.min(w,d)*.36+7:Math.min(w,d)*.45+3),z,small:1});
    ent(x,fz+1.1,o.k||"hall",t.id,t.n,o.th);for(const sx of[-1,1])lamp(x+sx*4.5,fz+3);return{x,z,y,fz}}
  const statue=(x,z,c,kind)=>{const g=CG(x,z),y=gyS(x,z);box(g,T({x,y,z}),2.4,1.4,2.4,"#b8b0a4");
    if(kind==="pegase"){box(g,T({x,y:y+2.2,z}),1.2,1.1,2.4,c);box(g,T({x,y:y+3.1,z:z+1.2,rx:-.5}),.7,1.4,.7,c);for(const s of[-1,1])box(g,T({x:x+s*1.1,y:y+3,z,rz:s*.6}),2.2,.12,1.4,"#f4f4ff");for(const a of[-1,1])for(const b of[-1,1])box(g,T({x:x+a*.4,y:y+1.4,z:z+b*.8}),.25,.9,.25,c)}
    else if(kind==="tigre"){box(g,T({x,y:y+1.9,z}),1.4,1.1,2.6,c);sph(g,T({x,y:y+2.9,z:z+1.4}),.8,c,8,5);for(const s of[-1,1])cyl(g,T({x:x+s*.3,y:y+2.2,z:z+2,rx:Math.PI/2}),.12,0,.9,5,"#f4f4f4")}
    else if(kind==="serpent"){for(let i=0;i<9;i++){const a=i*.8;sph(g,T({x:x+Math.cos(a)*.7,y:y+1.6+i*.42,z:z+Math.sin(a)*.7}),.5-i*.025,c,7,4)}sph(g,T({x,y:y+5.6,z:z+.4,sz:1.4}),.6,c,8,5)}
    else if(kind==="chien"){for(const s of[-.6,0,.6])sph(g,T({x:x+s,y:y+2.8,z:z+.6}),.55,c,8,5);box(g,T({x,y:y+1.9,z}),1.8,1.2,2.2,c)}
    else if(kind==="sirene"){cyl(g,T({x,y:y+1.4,z}),.6,.3,2.4,10,"#2ab0c0");sph(g,T({x,y:y+4.1,z}),.45,c,8,5);box(g,T({x,y:y+3.4,z}),.8,1.1,.5,c);box(g,T({x,y:y+1.5,z:z+.5,rx:.8}),1.4,.12,.7,"#2ab0c0")}
    addC(x,z,1.6)};
  /* guildes officielles */
  {const t=FS.pegase,o=hall(t,{w:24,d:16,h:10,wall:"#f4f4ff",trim:"#ff8ad8",rc:"#3a7ad8",roof:"dome",em1:"#3a7ad8",em2:"#ffffff",th:"pegase",towers:[[-13,-3,2.2,13],[13,-3,2.2,13]]});statue(t.x,t.z+16,"#f4f4ff","pegase");fountain(t.x-12,t.z+14);for(let i=0;i<6;i++)flower(null,t.x+8+i*1.2,t.z+14)}
  {const t=FS.lamya;hall(t,{w:20,d:16,h:7,wall:"#e8e0c8",trim:"#2a6a4a",rc:"#2a8a5a",roof:"pagoda",em1:"#2a8a5a",em2:"#e8e0c8",th:"lamya"});statue(t.x,t.z+16,"#3a8a5a","serpent")}
  {const t=FS.sabre;hall(t,{w:28,d:18,h:12,wall:"#8a8a92",trim:"#c9a24a",rc:"#4a4a52",roof:"flat",em1:"#c9a24a",em2:"#1a1a1a",th:"sabre",towers:[[-15,-6,2.8,16],[15,-6,2.8,16]]});statue(t.x-6,t.z+17,"#c9a24a","tigre");statue(t.x+6,t.z+17,"#c9a24a","tigre")}
  {const t=FS.cerbere;hall(t,{w:20,d:14,h:7,wall:"#8a5a32",trim:"#5a3418",rc:"#a8301a",roof:"gable",em1:"#a8301a",em2:"#1a1a1a",th:"cerbere"});statue(t.x,t.z+14,"#5a4a3a","chien");for(let i=0;i<6;i++)barrel(t.x-8+i*.9,t.z+9+(i%2))}
  {const t=FS.sirene;hall(t,{w:20,d:14,h:8,wall:"#ffe0e8",trim:"#2ab0c0",rc:"#ff8ab0",roof:"dome",em1:"#2ab0c0",em2:"#ff8ab0",th:"sirene",towers:[[-11,-2,1.8,10]]});statue(t.x,t.z+14,"#ffd0b0","sirene")}
  {const t=FS.fees,o=hall(t,{w:22,d:12,h:8,wall:"#fff4ec",trim:"#c03a2a",rc:"#e86a8a",roof:"gable",em1:"#c03a2a",em2:"#ffd84a",th:"fees",towers:[[-11,0,2,11],[11,0,2,11]]});
    for(let i=0;i<14;i++)flower(null,t.x-10+i*1.5,t.z+12+((i%3)-1));fountain(t.x,t.z+16);bench(t.x-6,t.z+18,0);bench(t.x+6,t.z+18,0)}
  {const t=FS.ogre;hall(t,{w:14,d:10,h:6,wall:"#4a3a3a",trim:"#2a1a1a",rc:"#3a2a3a",roof:"gable",em1:"#6a1a2a",em2:"#c9a24a",th:"ogre",back:2})}
  /* Refuge de Kaït : village dans la forêt, grand arbre-maison */
  {const t=FS.kait,g=CG(t.x,t.z),y=gyS(t.x,t.z);cyl(g,T({x:t.x,y,z:t.z-6}),3.4,2.6,16,10,"#6b4a2a");sph(g,T({x:t.x,y:y+19,z:t.z-6,sy:.7}),9,"#3f8a43",10,6);sph(g,T({x:t.x+4,y:y+21,z:t.z-8,sy:.7}),6,"#58a84a",8,5);
    box(g,T({x:t.x,y:y+9,z:t.z-6}),9,4,8,"#a8804a");roof(g,T({x:t.x,y:y+13,z:t.z-6}),10,9,3,"#8a5a32");for(let i=0;i<10;i++)box(g,T({x:t.x+2.4,y:y+i*.9,z:t.z-1.8+i*.05}),1.6,.12,.5,"#8a5a32");
    addC(t.x,t.z-6,3.6);ent(t.x,t.z-2.2,"hall",t.id,t.n,"kait");
    for(let i=0;i<7;i++){const a=i/7*6.283+.4,r=17,x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;if(Math.abs(a-1.57)<.5)continue;const gg=CG(x,z),yy=gyS(x,z);cyl(gg,T({x,y:yy,z}),2.6,0,4,8,["#d8b878","#c89858","#e8c898"][i%3]);cyl(gg,T({x,y:yy+3.6,z}),.2,.2,1.2,4,"#6b4a2a");addC(x,z,2.4)}
    well(t.x+8,t.z+8);SIGNS.push({t:t.n,x:t.x,y:y+27,z:t.z-6,small:1})}
  /* guildes noires et donjons */
  {const t=FS.boisfer,g=CG(t.x,t.z),y=gyS(t.x,t.z),x=t.x,z=t.z-4;box(g,T({x,y,z}),18,9,14,"#4a4248");cyl(g,T({x:x-9,y,z:z-7}),3.2,3,20,8,"#3a3438");cyl(g,T({x:x-9,y:y+20,z:z-7}),3.8,0,5,8,"#8a3a2a");
    box(g,T({x,y:y+9,z}),18.6,.6,14.6,"#a8502a");for(let i=0;i<8;i++)box(g,T({x:x-8+i*2.3,y:y+9.6,z:z+7}),1,1.2,.8,"#3a3438");emblem(g,x,y+6,z+7.2,"#2a2a2a","#a8502a");
    for(let i=-3;i<=3;i++)box(CG(x+i*4,z+14),T({x:x+i*4,y:gyS(x+i*4,z+14)+.05,z:z+14}),.3,.15,3,"#5a4a3a");box(CG(x,z+13),T({x,y:gyS(x,z+13)+.2,z:z+12.8}),30,.12,.2,"#8a8a90");box(CG(x,z+15),T({x,y:gyS(x,z+15)+.2,z:z+15.2}),30,.12,.2,"#8a8a90");
    addB(x-9,z-7,x+9,z+7);addC(x-9,z-7,3.4);ent(x,z+8.1,"dg",t.id,t.n,"boisfer");SIGNS.push({t:t.n,x,y:y+13,z,small:1})}
  {const t=FS.corbeau,g=CG(t.x,t.z),y=gyS(t.x,t.z),x=t.x,z=t.z-6;cyl(g,T({x,y,z}),6,4.2,30,8,"#1a1a1e");cyl(g,T({x,y:y+30,z}),5,0,12,8,"#2a1a22");
    for(const s of[-1,1])for(let i=0;i<5;i++)box(g,T({x:x+s*(6+i*1.8),y:y+22-i*1.6,z,rz:-s*(.35+i*.08)}),3.2,.25,2.4-i*.3,"#1a1a1e");for(let k=0;k<6;k++)box(g,T({x:x+Math.cos(k)*4.8,y:y+6+k*4,z:z+Math.sin(k)*4.8,w:-.8}),.8,1.2,.8,"#c02a3a");
    addC(x,z,6.2);ent(x,z+7.4,"hall",t.id,t.n,"corbeau");SIGNS.push({t:t.n,x,y:y+44,z,small:1})}
  {const t=FS.nirvanis,x=t.x,z=t.z,R=rngS(91);
    for(let i=0;i<34;i++){const a=R()*6.283,r=14+R()*(t.r-18),px=x+Math.cos(a)*r,pz=z+Math.sin(a)*r;if(pz>z+6&&Math.abs(px-x)<10)continue;if(Math.abs(px-x)<14&&Math.abs(pz-z)<14)continue;column(px,pz,3+R()*7,R()<.6)}
    for(let i=0;i<10;i++){const a=R()*6.283,r=20+R()*(t.r-24),px=x+Math.cos(a)*r,pz=z+Math.sin(a)*r;if(pz>z+6&&Math.abs(px-x)<12)continue;if(Math.abs(px-x)<16&&Math.abs(pz-z)<16)continue;wall(px,pz,px+Math.cos(a+1.6)*(6+R()*8),pz+Math.sin(a+1.6)*(6+R()*8),2+R()*3,"#a89878")}
    const g=CG(x,z),y=gyS(x,z);let s=22;for(let k=0;k<5;k++){box(g,T({x,y:y+k*2.4,z}),s,2.4,s,["#b8a888","#a89878"][k%2]);s-=4}box(g,T({x,y:y+12,z}),4,5,4,"#6a5a8a");sph(g,T({x,y:y+19,z,w:-1.2}),1.6,"#c08aff",8,5);
    box(g,T({x,y,z:z+11.2}),3.4,4,.4,"#2a1a3a");for(let i=0;i<5;i++)box(g,T({x,y:y+i*.5-.3,z:z+12+i*1.1}),6,.5,1.1,"#9a8a6a");
    for(let i=0;i<8;i++){const a=i/8*6.283,px=x+Math.cos(a)*16,pz=z+Math.sin(a)*16;if(pz>z+10)continue;cyl(CG(px,pz),T({x:px,y:gyS(px,pz),z:pz}),.5,0,3+i%3,5,"#8a4ad8")}
    addB(x-11,z-11,x+11,z+11);ent(x,z+12.4,"dg",t.id,t.n,"nirvana");SIGNS.push({t:t.n,x,y:y+24,z,small:1})}
  {const t=FS.tartare,x=t.x,z=t.z,g=CG(x,z),y=gyS(x,z),cy=y+44;box(g,T({x,y:cy-13,z,ry:.6}),26,26,26,"#1a0e16");
    for(let i=0;i<6;i++)box(g,T({x,y:cy-13+i*4.6,z,ry:.6,w:-1}),26.3,.3,26.3,"#ff3a2a");for(const a of[.6,2.17,3.74,5.31]){const ax=x+Math.cos(a)*30,az=z+Math.sin(a)*30;cyl(CG(ax,az),T({x:ax,y:gyS(ax,az),z:az}),1.4,1.2,3,6,"#3a2a30");
      const L=Math.hypot(30,cy-13-y),n=12;for(let k=0;k<n;k++){const u=(k+.5)/n;box(g,T({x:ax+(x-ax)*u*.6,y:y+3+(cy-13-y-3)*u,z:az+(z-az)*u*.6}),.5,L/n*.9,.5,"#4a3a40")}addC(ax,az,1.6)}
    cyl(g,T({x,y,z:z+14}),5,5,.4,18,"#2a1a22");for(let i=0;i<10;i++){const a=i/10*6.283;box(g,T({x:x+Math.cos(a)*4.4,y:y+.2,z:z+14+Math.sin(a)*4.4,w:-1.2}),.5,.3,.5,"#ff3a2a")}sph(g,T({x,y:y+2.5,z:z+14,sy:1.4,w:-1}),1.4,"#c02a6a",8,5);
    ent(x,z+16,"dg",t.id,t.n,"cube");SIGNS.push({t:t.n,x,y:cy+16,z,small:1});
    for(let i=0;i<3;i++){const px=x-14+i*7,pz=z+30;house(px,pz,5,4,2.8,"#e8e8f0","#2a3a8a")}}
  {const t=FS.tour,x=t.x,z=t.z,g=CG(x,z),y=gyS(x,z);let r=14,yy=y;for(let k=0;k<7;k++){const hh=k<2?12:10;cyl(g,T({x,y:yy,z}),r,r*.94,hh,12,["#3a3448","#443e54"][k%2]);for(let i=0;i<8;i++){const a=i/8*6.283+k*.3;box(g,T({x:x+Math.cos(a)*(r*.95),y:yy+hh*.5,z:z+Math.sin(a)*(r*.95),ry:-a+Math.PI/2,w:-.7}),1,2,.2,"#8ac8ff")}
      cyl(g,T({x,y:yy+hh,z}),r*1.06,r*1.06,.6,12,"#2a2638");yy+=hh;r*=.86}sph(g,T({x,y:yy+5,z,sy:1.8,w:-1.4}),4.2,"#8ac8ff",10,6);for(let i=0;i<4;i++){const a=i*1.57;cyl(g,T({x:x+Math.cos(a)*5,y:yy,z:z+Math.sin(a)*5}),.4,0,9,5,"#2a2638")}
    box(g,T({x,y,z:z+14.2}),4,5.5,1,"#1a1626");addC(x,z,14.4);ent(x,z+15.4,"dg",t.id,t.n,"tour");SIGNS.push({t:t.n,x,y:yy+14,z,small:1});
    for(let i=0;i<6;i++){const a=2.4+i*.45,px=x+Math.cos(a)*26,pz=z+Math.sin(a)*26;column(px,pz,2+i%3*2,true)}}
  {const t=FS.dragons,x=t.x,z=t.z,R=rngS(17);const bone="#e8dcc0";
    const skel=(sx,sz,a,s)=>{const g=CG(sx,sz),y=gyS(sx,sz),c=Math.cos(a),n=Math.sin(a);for(let i=0;i<14;i++){const u=(i-7)*1.6*s;sph(g,T({x:sx+c*u,y:y+1.5*s+Math.sin(i*.4)*.6*s,z:sz+n*u}),.55*s,bone,6,4)}
      for(let i=0;i<8;i++){const u=(i-3)*1.8*s;for(const sd of[-1,1]){const bx=sx+c*u,bz=sz+n*u;for(let k=0;k<6;k++){const an=k/6*2.6;box(g,T({x:bx-n*sd*Math.sin(an)*3.2*s,y:y+1.5*s+Math.cos(an)*3.2*s-1.5*s,z:bz+c*sd*Math.sin(an)*3.2*s,ry:-a,rx:sd*an}),.35*s,1.2*s,.35*s,bone)}}}
      const hx=sx+c*13*s,hz=sz+n*13*s;sph(g,T({x:hx,y:y+1.6*s,z:hz,sx:1.5,sz:1.5}),1.6*s,bone,8,5);for(const sd of[-1,1])cyl(g,T({x:hx-n*sd*1.2*s,y:y+2.6*s,z:hz+c*sd*1.2*s,rz:sd*.6}),.3*s,0,2.6*s,5,"#c8b898");addC(sx,sz,2*s)};
    skel(x-4,z-6,.4,1.4);skel(x+16,z+10,2.2,1);skel(x-20,z+14,4.4,.9);for(let i=0;i<18;i++){const a=R()*6.283,r=6+R()*(t.r-10);rock(x+Math.cos(a)*r,z+Math.sin(a)*r,.6+R()*1.6,"#7a6e66")}SIGNS.push({t:t.n,x,y:gyS(x,z)+12,z,small:1})}
  /* temple de la Lune, sur l'île Galunéa */
  {const t=TOWN.galuna,x=t.x+4,z=t.z-30,g=CG(x,z),y=gyS(x,z);let s=16;for(let k=0;k<3;k++){box(g,T({x,y:y+k*1.8,z}),s,1.8,s,"#9aa4b4");s-=3.5}for(const a of[-1,1])for(const b of[-1,1])column(x+a*5,z+b*5,6);
    roof(g,T({x,y:y+5.4+6,z}),12,12,3,"#6a7a9a");cyl(g,T({x,y:y+13,z:z+6.3,rx:Math.PI/2,w:-.8}),2,2,.2,18,"#e8e8ff");cyl(g,T({x:x+.7,y:y+13.2,z:z+6.45,rx:Math.PI/2}),1.7,1.7,.2,18,"#9aa4b4");
    box(g,T({x,y:y+5.4,z:z+4.2}),3,4,.4,"#1a1a2a");addB(x-6,z-6,x+6,z+4);ent(x,z+5.6,"dg","galuna","Temple de la Lune","lune")}
  seed=ss}
{const _nt=newTowns;newTowns=function(){_nt.apply(this,arguments);try{fBuild()}catch(e){console.error(e)}}}

/* --- intérieurs : halls de guilde et donjons --- */
Object.assign(IKIND,{hall:{n:"Guilde",w:34,d:28,h:9},dg:{n:"Donjon",w:60,d:100,h:10}});
const HALLT={pegase:{wall:"#f4f4ff",f1:"#cfe0ff",f2:"#e8f0ff",acc:"#3a7ad8",m:"Maître Aurèle",say:["Bienvenue dans la plus élégante des guildes !","Ici, même les tables sont parfumées."]},
  lamya:{wall:"#e8e0c8",f1:"#a8c8a0",f2:"#c8d8b8",acc:"#2a8a5a",m:"Dame Ouragane",say:["Si tu fais du bruit, je te fais tourner.","Écaille de Lamya forme les meilleurs mages de glace du royaume."]},
  sabre:{wall:"#8a8a92",f1:"#4a4a52",f2:"#5a5a62",acc:"#c9a24a",m:"Maître Gorran",say:["À Croc de Sabre, les faibles n'ont pas leur place.","Les Grands Jeux approchent. Nous comptons bien les gagner."]},
  cerbere:{wall:"#8a5a32",f1:"#6a4a2a",f2:"#7a5432",acc:"#a8301a",m:"Maître Gouyar",say:["SAUVAAAGE !","Ici on boit, on se bat, et on recommence."]},
  sirene:{wall:"#ffe0e8",f1:"#bfe8ec",f2:"#e8f8f8",acc:"#2ab0c0",m:"Dame Kaïra",say:["Nageoire de Sirène protège la côte depuis trois générations.","Nos mages se battent comme la marée : doucement, puis d'un coup."]},
  fees:{wall:"#fff4ec",f1:"#f0d8d8",f2:"#fff0f0",acc:"#c03a2a",m:"L'intendante",say:["Les Collines-aux-Fées : la résidence des mages de Drakaina Tail.","Les garçons ne sont PAS autorisés au-delà de ce hall."]},
  ogre:{wall:"#4a3a3a",f1:"#3a2a2a",f2:"#4a3434",acc:"#6a1a2a",m:"Le patron de l'Ogre",say:["Tu viens payer une dette ? Non ? Alors bois un verre et tais-toi."]},
  kait:{wall:"#a8804a",f1:"#c8a870",f2:"#b89860",acc:"#3a8ad8",m:"Vieil Ombel",say:["Le Refuge de Kaït accueille tous ceux qui n'ont nulle part où aller."]},
  corbeau:{wall:"#2a2a2e",f1:"#1a1a1e",f2:"#242428",acc:"#c02a3a",m:"Un mage silencieux",say:["…","Cette guilde n'existe pas. Tu n'es jamais venu ici."]}};
function buildHall(e,g,H){const th=HALLT[e.th]||HALLT.pegase,w=34,d=28,h=9,X=17,Z=14,B=H.B;floorTiles(H,-X,X,-Z,Z,th.f1,th.f2,2);wallsRect(H,-X,X,-Z,Z,h,th.wall,[{s:"s",at:0,w:3,hh:3.4}],.5);B(0,0,w,d,.3,mixc(th.wall,"#000000",.25),h);
  B(0,-Z+2.6,12,1.1,1.1,H.wood,0,true);B(0,-Z+2.6,12.4,1.3,.1,"#c8a070",1.1);H.shelf(0,-Z+.5,10);for(let i=0;i<2;i++)for(let j=0;j<3;j++){const x=-9+i*18,z=-4+j*5.5;H.table(x,z,6,1.6);for(let q=0;q<4;q++){H.chair(x-2.2+q*1.5,z-1.2);H.chair(x-2.2+q*1.5,z+1.2)}}
  B(X-.3,-1,.2,6,3.4,"#8a5a32",1.2);for(let q=0;q<9;q++)B(X-.45,-3.4+(q%3)*1.6,.05,.55,.7,"#f4ecd8",1.6+(q/3|0)*.9);for(const sx of[-1,1])for(let j=-1;j<=1;j++)H.pillar(sx*(X-4),j*8,.5,h,th.wall);
  for(let i=0;i<5;i++){B(-12+i*6,-Z+.25,1.8,.1,4,th.acc,h-5);B(-12+i*6,-Z+.3,.8,.06,.8,"#ffd84a",h-3.4)}H.rug(0,6,5,10,th.acc);for(let i=0;i<6;i++)H.torch(-X+.3,-10+i*4,2.2);for(let i=0;i<6;i++)H.torch(X-.3,-10+i*4,2.2);
  const look=(a,b,c)=>({robe:a,robe2:b,hair:c}),npcs=[],NPC=(x,z,n,lk,ex)=>{const q=Object.assign({id:"hall_"+n+x,x:IX+x,z,n,look:lk,ry:0},ex||{});q.parts=charParts(Object.assign({seed:n,name:n},lk));npcs.push(q);addC(q.x,q.z,.6)};
  NPC(0,-Z+4.2,th.m,look(th.acc,mixc(th.acc,"#000000",.4),"#dddddd"),{say:th.say});NPC(-9,-1,"Mage de la guilde",look(th.acc,"#2a2a2a","#5a3a1a"),{say:["Tu viens d'une autre guilde ? Assieds-toi, on ne mord pas… enfin, pas tous."]});
  NPC(9,3.5,"Mage de la guilde",look("#4a4a4a",th.acc,"#e8c070"),{say:["Le tableau des missions est plein en ce moment.","Tu connais Drakaina Tail ? Tout le monde parle de vous !"]});
  return{w,d,h,npcs,acts:[],chests:[{id:"hall_"+e.th,x:X-2.5,z:Z-2.5,ry:Math.PI}],name:e.nm}}
const DGFX=f=>[0,80,-80,160][f];
function buildDg(e,g,H){const th=DUN[e.th],w=60,d=100,h=10,B=H.B,R=rngS(e.th.length*977+13),fights=[],acts=[],chests=[],nf=th.fl;
  const decor=(x,z)=>{const k=R();if(e.th==="tour"){H.S(x,1.4,z,.9,th.acc,{sy:2.4,w:-.6},6,3)}else if(e.th==="nirvana"){H.pillar(x,z,.6,3+R()*5,th.wall)}else if(e.th==="cube"){B(x,z,1.4,1.4,1.4,"#3a1a24",0,true);B(x,z,1.5,1.5,.1,th.acc,1.4,false,{w:-1})}
    else if(e.th==="lune"){H.S(x,.6,z,1,"#e8f4ff",{sy:1.6,w:-.3},6,3)}else{H.barrel(x,z,"#6a4a3a");if(k>.5)H.crate(x+1.1,z,.9)}};
  for(let f=0;f<nf;f++){const fx=DGFX(f),last=f===nf-1,X0=fx-30,X1=fx+30;
    floorTiles(H,X0,X1,-50,50,th.f1,th.f2,2.5);B(fx,0,w,d,.4,mixc(th.wall,"#000000",.45),h);
    wallsRect(H,X0,X1,-50,50,h,th.wall,f===0?[{s:"s",at:fx,w:3,hh:3.4}]:[],.6);
    const z0=last?-1:-49;for(const sx of[-1,1]){const wx=fx+sx*6;const rows=last?[11,35]:[-37,-13,11,35];let cur=z0;for(const rc of rows){const g0=rc-2.2;if(g0>cur)B(wx,(cur+g0)/2,.6,g0-cur,h,th.wall,0,true);cur=rc+2.2}if(49>cur)B(wx,(cur+49)/2,.6,49-cur,h,th.wall,0,true);
      for(const zb of(last?[23]:[-25,-1,23]))B(fx+sx*18,zb,24,.6,h,th.wall,0,true);if(last)B(fx+sx*18,-1,24,.6,h,th.wall,0,true)}
    for(let i=0;i<10;i++){H.torch(fx-5.6,-44+i*10,2.4);H.torch(fx+5.6,-40+i*10,2.4)}
    const rows=last?[11,35]:[-37,-13,11,35];let ri=0;for(const rc of rows)for(const sx of[-1,1]){const cx=fx+sx*18,cz=rc,key=e.th+"_"+f+"_"+(ri++);
      for(let q=0;q<4;q++)decor(cx+(q%2?7:-7)+R()*2-1,cz+(q<2?7:-7)+R()*2-1);H.torch(cx+sx*11.4,cz,2.4);
      const kind=(ri+f)%3;if(kind!==2){const L=th.lv[0]+Math.round((th.lv[1]-th.lv[0])*f/Math.max(1,nf-1)),n=2+(R()<.5?1:0),list=[];for(let q=0;q<n;q++)list.push({k:th.mons[(q+ri)%th.mons.length],l:L+(q%2)});fights.push({key,x:cx,z:cz,list,ry:sx>0?Math.PI/2:-Math.PI/2})}
      if(kind!==0)chests.push({id:"dg_"+key,x:cx+sx*8.5,z:cz-7.5,ry:sx>0?-Math.PI/2:Math.PI/2})}
    if(!last){B(fx,-47,6,3,.5,"#6a6a72",0);for(let i=0;i<5;i++)B(fx,-46.4-i*.5,5,.6,.5+i*.5,"#7a7a82",0,true);const nfx=DGFX(f+1);acts.push({x:fx,z:-44,r:2.6,lbl:"Monter à l'étage "+(f+2),f:()=>intTP(nfx,44,Math.PI,th.n+" · étage "+(f+2))})}
    if(f>0){const pfx=DGFX(f-1);B(fx,47,6,3,.2,"#6a6a72",0);acts.push({x:fx,z:46.5,r:2.4,lbl:"Redescendre à l'étage "+f,f:()=>intTP(pfx,-42,0,th.n+" · étage "+f)})}
    if(last){B(fx,-30,10,10,.6,th.acc,0,false,{w:-.4});for(let i=0;i<8;i++){const a=i/8*6.283;H.pillar(fx+Math.cos(a)*14,-28+Math.sin(a)*12,.8,h,th.wall)}
      acts.push({x:fx,z:-24,r:4,lbl:"Affronter : "+K[th.boss].n,cond:()=>!P.boss[th.boss],f:()=>bossFight(th.boss)});chests.push({id:"dg_"+e.th+"_tresor",x:fx,z:-46,ry:0})}}
  for(const F of fights)acts.push({x:F.x,z:F.z+3.5,r:5,lbl:"Affronter : "+F.list.map(m=>K[m.k].n).filter((v,i,a)=>a.indexOf(v)===i).join(", "),cond:()=>!dgS()[F.key],f:()=>startBattle(F.list,{dg:F.key})});
  return{w:60,d:100,h,npcs:[],acts,chests,fights,boss:{k:th.boss,x:DGFX(nf-1),z:-30},dark:th.dark?"grotte":null,name:e.nm||th.n}}
const dgS=()=>P.dg||(P.dg={});
{const _bi=buildInterior;buildInterior=function(e){if(e.k!=="hall"&&e.k!=="dg")return _bi(e);clearIntCollisions();const g=new Geo(),H=IBld(g),ss=seed;seed=e.seed%2147483646+1;let r;
  try{r=e.k==="hall"?buildHall(e,g,H):buildDg(e,g,H)}catch(err){console.error(err);seed=ss;return _bi(Object.assign({},e,{k:"refuge"}))}
  seed=ss;if(intM)gl.deleteBuffer(intM.b);intM=upload(g);INT=Object.assign({k:e.k,npcs:[],acts:[],chests:[]},r);if(!r.dark)delete INT.dark;
  if(e.k==="dg")Object.defineProperty(INT,"box",{get(){const fx=Math.round((pl.x-IX)/80)*80;return{x0:fx-30,x1:fx+30,z0:-50,z1:50}},configurable:true})}}
{const _rn=roleName;roleName=function(e){if(e.k==="hall"||e.k==="dg")return e.nm;return _rn(e)}}
{const _lf=lootFor;lootFor=function(id){if(id.startsWith("dg_")){const th=DUN[id.split("_")[1]]||DUN.tour,lv=th.lv[1],r={jw:lv*(id.endsWith("tresor")?260:70)};if(id.endsWith("tresor")){r.plume=2;r.hiether=2}else r[["hipot","hiether","plume","hipot"][(id.length+lv)%4]]=1;return r}
  if(id.startsWith("hall_"))return{jw:600,hipot:1};return _lf(id)}}
/* combats de donjon : victoire, défaite à l'intérieur */
{const _eb=endBattle;endBattle=function(res){const src=BT&&BT.src;if(res==="lose"&&INSIDE){INSIDE=false;$("mm").style.visibility="";if(INT)INT.back=null}
  _eb(res);if(res==="win"&&src&&src.dg){dgS()[src.dg]=1;save()}if(res==="lose"&&!INSIDE)streamTick(pl.x,pl.z,1e9)}}
/* dessin : monstres et boss dans les donjons, clés du Zodiaque dehors */
let ZKM=null,ZK=null;
function zkGeo(){if(ZKM)return ZKM;const g=new Geo();cyl(g,T({w:-.8}),.08,.08,.9,6,"#ffd84a");cyl(g,T({y:.9,rx:Math.PI/2,z:-.05,w:-.8}),.3,.3,.1,10,"#ffd84a");box(g,T({x:.12,y:.1,w:-.8}),.25,.1,.08,"#ffd84a");box(g,T({x:.12,y:.3,w:-.8}),.18,.1,.08,"#ffd84a");sph(g,T({y:.9,w:-1.4}),.12,"#ffffff",5,3);return ZKM=upload(g)}
{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);try{
  if(INSIDE&&INT&&INT.fights){const D=dgS();for(const F of INT.fights){if(D[F.key])continue;F.list.forEach((m,i)=>{const mg=MON[m.k],s=K[m.k],x=IX+F.x+(i-(F.list.length-1)/2)*2.6,z=F.z-1.5,hov=s.s==="ghost"||s.s==="wyvern"?.6+Math.sin(t*3+i)*.3:0,sc=(s.sz||1)*1.1;if(!mg)return;
      if(mg.parts)drawChar(mg.parts,x,hov,z,F.ry,sc,t*4+i,null,0,sp);else if(sp)drawDepth(mg.m,mdl(x,hov,z,F.ry+Math.PI,sc));else drawMesh(mg.m,mdl(x,hov,z,F.ry+Math.PI,sc))})}
    const b=INT.boss;if(b&&!P.boss[b.k]){const mg=MON[b.k],s=K[b.k],sc=(s.sz||1)*1.15,hov=s.s==="wyvern"||s.s==="ghost"?1+Math.sin(t*2)*.4:0;if(mg){if(mg.parts)drawChar(mg.parts,IX+b.x,hov,b.z,0,sc,t*3,null,0,sp);else if(sp)drawDepth(mg.m,mdl(IX+b.x,hov,b.z,Math.PI,sc));else drawMesh(mg.m,mdl(IX+b.x,hov,b.z,Math.PI,sc))}}}
  if(!INSIDE&&!sp&&ZK){const m=zkGeo(),k=P.zk||{};for(let i=0;i<ZK.length;i++){if(k[i])continue;const p=ZK[i];if(Math.abs(p[0]-pl.x)>90||Math.abs(p[1]-pl.z)>90)continue;drawMesh(m,mdl(p[0],p[2]+.6+Math.sin(t*2+i)*.15,p[1],t*1.5+i,1.3))}}}catch(e){}}}
/* clés du Zodiaque : placées après l'agrandissement, près de lieux connus */
const ZKSPOT=[["magnolia",.62,2.2],["hargeon",.8,4],["akane",.7,1],["clover",.8,5.5],["onibus",.8,3.1],["oak",.7,.5],["era",.75,4.4],["crocus",.86,2.6],["hosenka",.8,1.4],["tour",.8,3.6],["nirvanis",.8,5],["dragons",.75,1.2]];
function placeZK(){ZK=[];for(const[id,f,a0]of ZKSPOT){const t=TOWN[id];if(!t)continue;let best=null;for(let k=0;k<60&&!best;k++){const a=a0+k*.37,r=t.r*(f-(k%5)*.06),x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;if(ground(x,z)>.3&&!blocked(x,z,.8))best=[x,z,ground(x,z)]}if(best)ZK.push(best)}
  OUTS.push(...ZK.map((p,i)=>({x:p[0],z:p[1],r:1.8,lbl:"Ramasser la clé dorée",cond:()=>!(P.zk&&P.zk[i]),f:()=>pickZK(i)})))}
function pickZK(i){P.zk=P.zk||{};if(P.zk[i])return;P.zk[i]=1;sfx.gem();const n=zodN();if(!P.q.x1){P.q.x1={st:"on",s:0,n:0};toast("Quête secrète : Les douze clés du Zodiaque","gold")}
  say("Clé du Zodiaque",["Une clé dorée, gravée d'une constellation. ("+n+"/12)"].concat(n>=12?["Les douze clés vibrent ensemble… Hélia l'Astrologue, aux Collines-aux-Fées, saura quoi en faire."]:[]));
  if(n>=12&&active("x1")&&step("x1").k==="zod")advance("x1");checkAch();save();hud()}
{const _bl=buildLabels;buildLabels=function(){const r=_bl.apply(this,arguments);try{if(!ZK)placeZK()}catch(e){console.error(e)}return r}}
