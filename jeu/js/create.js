/* ===== Création du personnage : genre, apparence rapide, classe ===== */
const CLS={
  mage:{n:"Mage élémentaire",ic:"🔮",d:"Maîtrise pure de son élément. Sorts puissants, beaucoup de PM, mais fragile au corps à corps.",m:{hp:.95,mp:1.3,atk:.9,mag:1.25,def:.95},spd:10,outfit:"manteau",
    sk:[1,"Explosion arcanique",7,"one",2.3]},
  chevalier:{n:"Chevalier runique",ic:"🛡️",d:"Change d'armure en plein combat. Très résistant, frappe fort, peu de magie.",m:{hp:1.3,mp:.8,atk:1.25,mag:.8,def:1.35},spd:9,outfit:"armure",
    sk:[1,"Changement d'armure : lame céleste",8,"one",2.5]},
  archer:{n:"Archer céleste",ic:"🏹",d:"Flèches de lumière tirées de loin. Rapide et précis, bon contre les groupes.",m:{hp:1,mp:1,atk:1.2,mag:1,def:.95},spd:13,outfit:"veste",
    sk:[1,"Pluie de flèches d'étoiles",9,"all",1.5]},
  slayer:{n:"Chasseur de dragons",ic:"🐉",d:"Une magie ancienne apprise d'un dragon. Polyvalent, puissant, et il mange son propre élément.",m:{hp:1.15,mp:1.05,atk:1.15,mag:1.15,def:.95},spd:11,outfit:"combat",acc:"echarpe",
    sk:[1,"Rugissement du dragon",10,"all",1.7]},
  invocateur:{n:"Invocateur stellaire",ic:"✨",d:"Ouvre les portes des esprits célestes. Magie immense, mais corps fragile.",m:{hp:.9,mp:1.35,atk:.85,mag:1.3,def:.9},spd:10,outfit:"robe",
    sk:[1,"Porte de l'esprit gardien",9,"all",1.6]},
  ombre:{n:"Lame de l'ombre",ic:"🗡️",d:"Assassin des guildes de l'ombre. Le plus rapide, coups critiques dévastateurs, peu de défense.",m:{hp:.95,mp:.95,atk:1.35,mag:.95,def:.85},spd:15,outfit:"combat",acc:"cape",
    sk:[1,"Frappe fantôme",8,"one",2.7]}};
const GHAIR={homme:["anime","pics","court","meche2","sauvage"],femme:["anime","pony2","long","meche2","chignon"]};
const CR={g:"homme",skin:"#f0c8a8",hair:"pics",hairC:"#141018",eyeC:"#3a2418",cls:"mage",step:0};let CREATE=null;
const cm=(id,k)=>(id==="hero"&&P&&P.cls&&CLS[P.cls]?CLS[P.cls].m[k]||1:1)*(typeof talM==="function"?talM(id,k):1);
const _stat=stat;stat=function(id,k){const v=_stat(id,k);return id==="hero"?Math.round(v*cm(id,k)):v};
function applyClass(){const c=CLS[P&&P.cls];if(!c)return;TEAM.hero.spd=c.spd;TEAM.hero.role=c.n}
function avatarSVG(){const s=CR.skin,h=CR.hairC,f=CR.g==="femme",cl={mage:"#17131b",chevalier:"#8a8f9a",archer:"#2f7a4a",slayer:"#c0392b",invocateur:"#f2efe8",ombre:"#2a2a3a"}[CR.cls];
  const hair={pics:'<path d="M60 52 L48 20 L68 40 L74 8 L84 38 L100 6 L104 38 L120 12 L118 42 L140 24 L132 56 Z"/>',court:'<path d="M58 60 Q60 22 100 20 Q140 22 142 60 Q132 40 100 38 Q70 40 58 60Z"/>',
    meche:'<path d="M58 62 Q58 20 100 20 Q142 22 142 58 L132 46 Q100 36 64 66 Z"/>',sauvage:'<path d="M54 64 L40 30 L64 42 L66 12 L86 34 L100 4 L112 34 L136 14 L134 44 L162 34 L144 66 Q100 30 54 64Z"/>',rase:'<path d="M62 56 Q64 26 100 24 Q136 26 138 56 Q100 40 62 56Z"/>',
    long:'<path d="M56 60 Q56 18 100 18 Q144 18 144 60 L150 150 L128 150 L130 70 Q100 44 70 70 L72 150 L50 150 Z"/>',queue:'<path d="M58 60 Q58 20 100 20 Q142 20 142 60 Q100 40 58 60Z"/><path d="M136 40 Q170 70 150 130 Q146 90 128 60Z"/>',
    couettes:'<path d="M58 60 Q58 20 100 20 Q142 20 142 60 Q100 40 58 60Z"/><path d="M58 46 Q20 70 34 130 Q40 90 62 64Z"/><path d="M142 46 Q180 70 166 130 Q160 90 138 64Z"/>',
    chignon:'<circle cx="100" cy="16" r="16"/><path d="M58 60 Q58 22 100 22 Q142 22 142 60 Q100 40 58 60Z"/>',milong:'<path d="M56 60 Q56 18 100 18 Q144 18 144 60 L146 108 L130 108 L130 66 Q100 44 70 66 L70 108 L54 108 Z"/>'}[CR.hair]||(typeof SVGHAIR!=="undefined"&&SVGHAIR[CR.hair])||"";
  return'<svg viewBox="0 0 200 220" class="avsvg"><path d="M40 220 Q44 150 100 146 Q156 150 160 220Z" fill="'+cl+'"/>'+(CR.cls==="slayer"?'<path d="M66 150 Q100 172 134 150 L134 162 Q100 184 66 162Z" fill="#f2efe8"/>':"")+(CR.cls==="chevalier"?'<path d="M60 160 L140 160 L132 210 L68 210Z" fill="#b8c0c8"/>':"")+
    '<rect x="88" y="120" width="24" height="30" fill="'+s+'"/><ellipse cx="100" cy="78" rx="42" ry="'+(f?46:48)+'" fill="'+s+'"/>'+
    '<ellipse cx="84" cy="82" rx="'+(f?6:5)+'" ry="'+(f?8:5)+'" fill="'+CR.eyeC+'"/><ellipse cx="116" cy="82" rx="'+(f?6:5)+'" ry="'+(f?8:5)+'" fill="'+CR.eyeC+'"/>'+(f?'<circle cx="86" cy="79" r="2" fill="#fff"/><circle cx="118" cy="79" r="2" fill="#fff"/>':"")+
    '<path d="M90 104 Q100 '+(f?112:109)+' 110 104" stroke="#7a2a2a" stroke-width="3" fill="none"/><g fill="'+h+'">'+hair+"</g></svg>"}
function rCreate(){const v=$("vNew"),st=CR.step,pal=(k,arr)=>'<div class="cpal">'+arr.map(c=>'<i data-k="'+k+'" data-v="'+c+'" style="background:'+c+'" class="'+(CR[k]===c?"on":"")+'"></i>').join("")+"</div>";
  let b='<div class="bar"><h2>'+["Ton personnage","Ta classe"][st]+'</h2><button class="ghost" id="cBack">Retour</button></div><div class="csteps"><span class="'+(st===0?"on":"")+'">1 · Apparence</span><span class="'+(st===1?"on":"")+'">2 · Classe et magie</span></div>';
  if(st===0)b+='<div class="cgrid"><div class="cprev">'+avatarSVG()+'</div><div><label for="nm">Nom</label><input id="nm" maxlength="12" value="'+esc(CR.name||"Mage")+'" autocomplete="off">'+
    '<span class="lbl">Genre</span><div class="cgen"><button class="'+(CR.g==="homme"?"on":"")+'" data-g="homme">♂ Homme</button><button class="'+(CR.g==="femme"?"on":"")+'" data-g="femme">♀ Femme</button></div>'+
    '<span class="lbl">Peau</span>'+pal("skin",PAL.skin)+'<span class="lbl">Coiffure</span><div class="chair">'+GHAIR[CR.g].map(hh=>'<button class="'+(CR.hair===hh?"on":"")+'" data-h="'+hh+'">'+CAT[0][2][hh][0]+"</button>").join("")+"</div>"+
    '<span class="lbl">Couleur des cheveux</span>'+pal("hairC",PAL.hair)+'<span class="lbl">Couleur des yeux</span>'+pal("eyeC",PAL.eye)+'<p class="muted">Tout le reste (tenues, visage, accessoires…) se personnalise en jeu chez les tailleurs.</p><button class="cta" id="cNext">Suivant : choisir ta classe ▸</button></div></div>';
  else b+='<div class="ccls">'+Object.entries(CLS).map(([k,c])=>'<button class="clc'+(CR.cls===k?" on":"")+'" data-c="'+k+'"><i>'+c.ic+"</i><b>"+c.n+"</b><small>"+c.d+'</small><span class="cst">'+[["PV","hp"],["PM","mp"],["Att.","atk"],["Magie","mag"],["Déf.","def"]].map(s=>'<em>'+s[0]+'<u><s style="width:'+Math.round(c.m[s[1]]*60)+'%"></s></u></em>').join("")+'<em>Vit.<u><s style="width:'+Math.round(c.spd/15*85)+'%"></s></u></em></span><small class="sk">Technique : '+c.sk[1]+"</small></button>").join("")+'</div>'+
    '<span class="lbl">Élément magique</span><div class="elems" id="elems"></div><p class="elinfo" id="elinfo"></p><div class="cgrid2"><div class="cprev sm">'+avatarSVG()+'</div><button class="cta" id="bStart">Partir à l\'aventure</button></div>';
  v.innerHTML=b;
  $("cBack").onclick=()=>{click();if(CR.step){CR.step=0;rCreate()}else show("vTitle")};
  v.querySelectorAll("[data-k]").forEach(e=>e.onclick=()=>{CR[e.dataset.k]=e.dataset.v;click();keepName();rCreate()});
  v.querySelectorAll("[data-g]").forEach(e=>e.onclick=()=>{if(CR.g!==e.dataset.g){CR.g=e.dataset.g;CR.hair=GHAIR[CR.g][0]}click();keepName();rCreate()});
  v.querySelectorAll("[data-h]").forEach(e=>e.onclick=()=>{CR.hair=e.dataset.h;click();keepName();rCreate()});
  v.querySelectorAll("[data-c]").forEach(e=>e.onclick=()=>{CR.cls=e.dataset.c;click();rCreate()});
  if($("cNext"))$("cNext").onclick=()=>{keepName();CR.step=1;click();rCreate()};
  if($("bStart")){rElems();$("bStart").onclick=startNew;if(store.get("ft4-save"))$("bStart").textContent="Partir (remplace l'ancienne partie)"}}
function keepName(){const n=$("nm");if(n)CR.name=n.value}
function startNew(){const nm=(CR.name||"").trim()||"Mage",f=CR.g==="femme",c=CLS[CR.cls];
  CREATE={look:Object.assign({},LOOKDEF,{sex:CR.g,legs:"cargo",shoes:"baskets",skin:CR.skin,hair:CR.hair,hairC:CR.hairC,eyeC:CR.eyeC,outfit:c.outfit,acc:c.acc||"aucun"},f?{build:"mince",chest:"legere",eyes:"grands",mouth:"sourire",brows:"fins"}:{},
      CR.cls==="chevalier"?{c1:"#8a8f9a",c2:"#2a5a9a",c3:"#c9a24a",legs:"armure"}:CR.cls==="archer"?{c1:"#2f7a4a",c2:"#d8c8a0",c3:"#6b4a2a",arms:"gants"}:CR.cls==="slayer"?{c1:"#c0392b",c2:"#f2efe8",c3:"#c9a24a",arms:"bandages"}:
      CR.cls==="invocateur"?{c1:"#f2efe8",c2:"#2a5a9a",c3:"#c9a24a"}:CR.cls==="ombre"?{c1:"#2a2a3a",c2:"#17131b",c3:"#6a3a8a",arms:"gants"}:{}),cls:CR.cls,g:CR.g};
  P={v:4,name:nm.slice(0,12),elem:pickE,lvl:1,xp:0,jw:200,items:{potion:5,ether:2,plume:1},q:{},boss:{},team:[{id:"hero",hp:0,mp:0}],gear:{hero:{a:0,t:0}},shards:[],chests:[],disc:["magnolia"],time:.32,pos:{x:-3,z:-11.2}};
  teamFull();begin(true)}
const _b2=begin;begin=function(fresh){if(fresh&&CREATE){P.look=CREATE.look;P.cls=CREATE.cls;P.g=CREATE.g;P.own=[];for(const x of CAT){const id=P.look[x[0]];if(x[2][id]&&x[2][id][1])P.own.push(x[0]+":"+id)}CREATE=null}
  if(P&&!P.cls)P.cls="mage";applyClass();if(fresh)teamFull();_b2(fresh)};
$("bNew").onclick=()=>{click();CR.step=0;CR.name=CR.name||"Mage";show("vNew");rCreate()};
