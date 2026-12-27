/* ===== Survie, inventaire, raccourcis, touches, lacrimas, succès, titres, carte, menu ===== */
/* --- touches modifiables --- */
const BINDDEF={avancer:"z",reculer:"s",gauche:"q",droite:"d",sauter:" ",courir:"Shift",interagir:"e",inventaire:"i",equipe:"p",journal:"j",carte:"m",quetes:"Tab",slot1:"1",slot2:"2",slot3:"3",slot4:"4"};
const BINDN={avancer:"Avancer",reculer:"Reculer",gauche:"Aller à gauche",droite:"Aller à droite",sauter:"Sauter",courir:"Courir / accélérer",interagir:"Parler, entrer, interagir",inventaire:"Inventaire",equipe:"Équipe",journal:"Journal des quêtes",carte:"Carte",quetes:"Afficher le suivi des quêtes",slot1:"Raccourci 1",slot2:"Raccourci 2",slot3:"Raccourci 3",slot4:"Raccourci 4"};
const BIND=Object.assign({},BINDDEF,OPT.bind||{});
const AZ={"&":"1","é":"2","\"":"3","'":"4","(":"5"};const normK=k=>AZ[k]||(k.length===1?k.toLowerCase():k);
function keyAct(k){k=normK(k);for(const a in BIND)if(BIND[a]===k)return a;return null}
function kd(a){const b=BIND[a];if(!b)return false;if(keys[b])return true;for(const c in AZ)if(AZ[c]===b&&keys[c])return true;return false}
const keyName=k=>k===" "?"Espace":k==="Shift"?"Maj":k==="Tab"?"Tab":k==="Control"?"Ctrl":k&&k.length===1?k.toUpperCase():k||"—";
let bindWait=null;document.addEventListener("keydown",e=>{if(!bindWait)return;e.preventDefault();e.stopImmediatePropagation();if(e.key!=="Escape"){const k=normK(e.key);for(const a in BIND)if(BIND[a]===k&&a!==bindWait)BIND[a]=BIND[bindWait];BIND[bindWait]=k;OPT.bind=Object.assign({},BIND);saveOpt()}bindWait=null;rSet()},true);
const _rSet=rSet;rSet=function(){_rSet();if(setTab!=="ctl")return;const b=document.querySelector("#setv .sbody");if(!b)return;const t=b.querySelector("table.keys");if(t)t.previousElementSibling.remove(),t.remove();
  const d=document.createElement("div");d.innerHTML='<h4>Touches (clique pour changer)</h4>'+Object.keys(BINDN).map(a=>'<div class="srow"><label>'+BINDN[a]+'</label><button class="kbtn'+(bindWait===a?" wait":"")+'" data-b="'+a+'">'+(bindWait===a?"Appuie sur une touche…":keyName(BIND[a]))+"</button></div>").join("")+'<div class="srow"><label>Caméra / Menu<small>Souris, molette et Échap ne se changent pas</small></label><span></span></div><div class="prow"><button class="ghost" id="kReset">Touches par défaut</button></div>';
  b.appendChild(d);d.querySelectorAll("[data-b]").forEach(x=>x.onclick=()=>{bindWait=x.dataset.b;rSet()});$("kReset").onclick=()=>{Object.assign(BIND,BINDDEF);OPT.bind=Object.assign({},BIND);saveOpt();rSet()}};

/* --- nourriture, boissons, icônes --- */
Object.assign(ITEMS,{pain:{n:"Pain de campagne",d:"+35 faim",p:20,cat:"food",f:35},pomme:{n:"Pomme rouge",d:"+15 faim, +5 soif",p:8,cat:"food",f:15,w:5},brochette:{n:"Brochette grillée",d:"+45 faim, +40 PV",p:45,cat:"food",f:45,hp:40},
  poisson:{n:"Poisson grillé",d:"+50 faim",p:40,cat:"food",f:50},onigiri:{n:"Boule de riz",d:"+40 faim",p:30,cat:"food",f:40},ragout:{n:"Ragoût du chef",d:"+80 faim, +120 PV",p:110,cat:"food",f:80,hp:120},
  gateau:{n:"Gâteau aux fraises",d:"+35 faim, +25 PM",p:70,cat:"food",f:35,mp:25},eau:{n:"Gourde d'eau",d:"+45 soif",p:10,cat:"drink",w:45},jus:{n:"Jus de pomme",d:"+40 soif, +5 faim",p:25,cat:"drink",w:40,f:5},
  lait:{n:"Lait frais",d:"+30 soif, +10 faim",p:25,cat:"drink",w:30,f:10},the:{n:"Thé aux herbes",d:"+35 soif, +20 PM",p:40,cat:"drink",w:35,mp:20},limonade:{n:"Limonade",d:"+55 soif",p:30,cat:"drink",w:55},
  soupe:{n:"Soupe chaude",d:"+30 faim, +30 soif",p:50,cat:"food",f:30,w:30}});
const ICON={potion:"🧪",hipot:"⚗️",ether:"🔷",hiether:"💠",plume:"🪶",pain:"🍞",pomme:"🍎",brochette:"🍢",poisson:"🐟",onigiri:"🍙",ragout:"🍲",gateau:"🍰",eau:"💧",jus:"🧃",lait:"🥛",the:"🍵",limonade:"🍋",soupe:"🥣"};
const icat=k=>ITEMS[k].cat||"soin";
const starving=()=>P&&(P.food<=0||P.water<=0);
function useItem(k){const it=ITEMS[k];if(!it||!(P.items[k]>0))return false;
  if(it.cat){P.food=clamp(P.food+(it.f||0),0,100);P.water=clamp(P.water+(it.w||0),0,100);const h=P.team.find(t=>t.id==="hero");if(it.hp)P.team.forEach(t=>t.hp=Math.min(mhp(t.id),t.hp+it.hp));if(it.mp)P.team.forEach(t=>t.mp=Math.min(mmp(t.id),t.mp+it.mp));void h;P.st.eat=(P.st.eat||0)+1;beep(520,.06,"triangle");toast(it.n+" · "+it.d)}
  else if(k==="potion"||k==="hipot"){const t=P.team.slice().sort((a,b)=>a.hp/mhp(a.id)-b.hp/mhp(b.id))[0];if(t.hp>=mhp(t.id)){toast("Toute l'équipe est en pleine forme");return false}t.hp=Math.min(mhp(t.id),t.hp+(k==="potion"?80:300));sfx.heal();toast(tName(t.id)+" récupère des PV")}
  else if(k==="ether"||k==="hiether"){const t=P.team.slice().sort((a,b)=>a.mp/mmp(a.id)-b.mp/mmp(b.id))[0];if(t.mp>=mmp(t.id)){toast("Toute l'équipe a ses PM au maximum");return false}t.mp=Math.min(mmp(t.id),t.mp+(k==="ether"?30:100));sfx.heal();toast(tName(t.id)+" récupère des PM")}
  else{toast("À utiliser pendant un combat");return false}
  P.items[k]--;checkAch();hud();save();return true}
function useSlot(i){const k=P.hot&&P.hot[i];if(!k)return toast("Raccourci "+(i+1)+" vide · assigne un objet depuis l'inventaire");if(!(P.items[k]>0))return toast("Plus de "+ITEMS[k].n);useItem(k)}
let survT=0,warned={};
function survival(dt){if(OPT.hunger==='off'){P.food=Math.max(P.food,100);P.water=Math.max(P.water,100);return}if(busy()&&!INSIDE)return;const run=(kd("courir")||keys.shift)&&pl.mv?1.6:1,k=(OPT.diff==="facile"?.7:OPT.diff==="difficile"?1.3:1)*(OPT.hunger==='lent'?.5:1);
  P.food=Math.max(0,P.food-dt*.017*run*k);P.water=Math.max(0,P.water-dt*.024*run*k*(WX.c.snow>.5?.8:1));
  for(const[key,v,lab]of[["f",P.food,"faim"],["w",P.water,"soif"]])for(const th of[25,10,0]){const id=key+th;if(v<=th&&!warned[id]){warned[id]=1;toast(th?"Tu commences à avoir "+(lab==="faim"?"faim":"soif")+" ("+Math.round(v)+" %)":"Tu meurs de "+lab+" ! Mange ou bois vite (inventaire ou touches 1-4).",th?"":"gold")}if(v>th+5)warned[id]=0}
  if(starving()){survT+=dt;if(survT>2.5){survT=0;const h=P.team.find(t=>t.id==="hero");if(h&&h.hp>1){h.hp=Math.max(1,h.hp-Math.ceil(mhp("hero")*.02));hud()}}}}

/* --- inventaire --- */
let invCat="tout",invSel=null;
function invHTML(){const ks=Object.keys(P.items).filter(k=>P.items[k]>0&&ITEMS[k]&&(invCat==="tout"||icat(k)===invCat));
  let h='<div class="invtop"><span class="jw">💎 '+fmt(P.jw)+' Joyaux</span><span>🍖 '+Math.round(P.food)+' %</span><span>💧 '+Math.round(P.water)+' %</span><span>✦ '+P.lac.length+" / "+LAC.length+' lacrimas</span></div><div class="itabs">'+
    [["tout","Tout"],["soin","Soins"],["food","Nourriture"],["drink","Boissons"],["cle","Objets clés"]].map(c=>'<button class="'+(invCat===c[0]?"on":"")+'" data-ic="'+c[0]+'">'+c[1]+"</button>").join("")+"</div>";
  if(invCat==="cle")h+='<div class="igrid"><div class="icell"><i>🗺️</i><b>Carte du royaume</b><small>Touche '+keyName(BIND.carte)+'</small></div><div class="icell"><i>✦</i><b>Lacrimas</b><small>'+P.lac.length+" / "+LAC.length+'</small></div><div class="icell"><i>💠</i><b>Éclats de lacrima</b><small>'+P.shards.length+" / "+SHARDS.length+"</small></div></div>"+'<div class="idesc"><p><b>✦ Lacrimas</b> : des cristaux de magie pure cachés partout dans le royaume (une lueur colorée au sol). Il en existe '+LAC.length+' : feu, eau, vent, terre, foudre, lumière et ombre. Approche-toi pour la ramasser. Toutes les 6 lacrimas, tu reçois une super potion et un super éther, et certains succès et titres en demandent.</p><p><b>💠 Éclats de lacrima</b> : des morceaux brillants à rapporter à l\'érudit pour sa quête. Une fois trouvés, ils apparaissent sur la carte.</p><p><b>🗺️ Carte du royaume</b> : touche '+keyName(BIND.carte)+' pour l\'ouvrir.</p></div>';
  else h+=ks.length?'<div class="igrid">'+ks.map(k=>'<button class="icell'+(invSel===k?" on":"")+'" data-it="'+k+'"><i>'+(ICON[k]||"📦")+"</i><b>"+esc(ITEMS[k].n)+"</b><small>× "+P.items[k]+"</small></button>").join("")+"</div>":'<p class="muted">Rien ici pour l\'instant. Les épiceries vendent à manger et à boire.</p>';
  if(invSel&&P.items[invSel]>0){const it=ITEMS[invSel];h+='<div class="idet"><i>'+(ICON[invSel]||"📦")+"</i><div><b>"+esc(it.n)+"</b><p>"+esc(it.d)+'</p><div class="prow"><button class="cta" id="iUse">Utiliser</button>'+[0,1,2,3].map(i=>'<button class="ghost" data-hs="'+i+'">Raccourci '+(i+1)+"</button>").join("")+"</div></div></div>"}
  h+='<div class="hotprev">'+[0,1,2,3].map(i=>{const k=P.hot[i];return'<span><kbd>'+keyName(BIND["slot"+(i+1)])+"</kbd>"+(k?(ICON[k]||"")+" "+esc(ITEMS[k].n):"vide")+"</span>"}).join("")+"</div>";return h}
function bindInv(root,re){root.querySelectorAll("[data-ic]").forEach(b=>b.onclick=()=>{invCat=b.dataset.ic;invSel=null;click();re()});root.querySelectorAll("[data-it]").forEach(b=>b.onclick=()=>{invSel=b.dataset.it;click();re()});
  const u=root.querySelector("#iUse");if(u)u.onclick=()=>{useItem(invSel);re()};root.querySelectorAll("[data-hs]").forEach(b=>b.onclick=()=>{P.hot[+b.dataset.hs]=invSel;click();hud();save();re()})}
function invPanel(){const re=()=>{openPanel('<h3>Inventaire</h3>'+invHTML()+'<div class="prow"><button class="ghost" data-x>Fermer</button></div>');bindInv($("pbox"),re)};re()}

/* --- boutiques --- */
const SHOPLIST={soin:["potion","ether","plume","hipot","hiether"],food:["pain","pomme","onigiri","poisson","brochette","soupe","gateau","ragout"],drink:["eau","jus","lait","limonade","the"]};
shop=function(n,msg){const re=m=>{const sec=(t,ks)=>"<h4>"+t+'</h4><div class="slist">'+ks.filter(k=>!(k==="hipot"&&P.lvl<8)&&!(k==="hiether"&&P.lvl<14)).map(k=>'<div class="srowb"><i>'+(ICON[k]||"")+"</i><div><b>"+esc(ITEMS[k].n)+"</b><small>"+esc(ITEMS[k].d)+" · tu en as "+(P.items[k]||0)+'</small></div><span class="pr">'+ITEMS[k].p+' J</span><button class="ghost" data-b="'+k+'" data-q="1">×1</button><button class="ghost" data-b="'+k+'" data-q="5">×5</button></div>').join("")+"</div>";
    openPanel("<h3>"+esc(n.n)+'</h3><p class="muted">'+esc(m||"Bienvenue ! Que veux-tu acheter ?")+' · Tu as <b>'+fmt(P.jw)+" Joyaux</b></p>"+(n.shop==="items"?"":sec("Nourriture",SHOPLIST.food)+sec("Boissons",SHOPLIST.drink))+(n.shop==="food"?"":sec("Soins",SHOPLIST.soin))+'<div class="prow"><button class="ghost" data-x>Merci, au revoir</button></div>');
    $("pbox").querySelectorAll("[data-b]").forEach(b=>b.onclick=()=>{const k=b.dataset.b,q=+b.dataset.q,c=ITEMS[k].p*q;if(P.jw<c)return re("Il te manque "+fmt(c-P.jw)+" Joyaux…");P.jw-=c;P.items[k]=(P.items[k]||0)+q;beep(880,.08);hud();save();re(q+" × "+ITEMS[k].n+" acheté"+(q>1?"s":"")+" !")})};re(msg)};
const _talk=talk;talk=function(n){if(n.style){click();return styleEditor("shop",n)}
  if(INSIDE&&n.inn)return say(n.n,["Bienvenue ! Une chambre est toujours prête pour les mages de la guilde."],[{t:"Se reposer (soins + sauvegarde)",f:()=>{teamFull();P.food=Math.max(P.food,60);P.water=Math.max(P.water,60);lastInn={x:INT.back.x,z:INT.back.z};save();hud();sfx.heal();toast("Équipe soignée · partie sauvegardée")}},{t:"Acheter à manger",f:()=>shop(n)},{t:"Non merci"}]);
  return _talk(n)};

/* --- lacrimas à trouver --- */
const LACT=[["feu","#ff5a2c"],["eau","#3ab0ff"],["vent","#8ae0c0"],["terre","#c8a050"],["foudre","#ffe04a"],["lumière","#ffffff"],["ombre","#b04aff"]];let LAC=[],lacM={};
function placeLacrimas(){const ss=seed;seed=4242;const quota={givre:4,givremonts:3,lacgele:1,desert:4,canyon:2,cotesable:1,archipel:1,brasier:1,plaine:3,foret:2,cote:2,hakobe:2,oak:1,sud:2,crocus_plaine:2,nord:2,est:2,sudlointain:2,nordlointain:6,estlointain:6,sudextreme:6,iles:5,tenro:2};const A=AREAS[0];LAC=[];
  for(let i=0;i<60000&&Object.values(quota).some(v=>v>0);i++){const x=A.x0+20+srand()*(A.x1-A.x0-40),z=A.z0+20+srand()*(A.z1-A.z0-40),r=region(x,z);if(!quota[r])continue;const h=ground(x,z);if(h<.8||h>40||roadD(x,z)<5)continue;
    if(Math.abs(ground(x+2,z)-h)>1.5||bxAt(x,z).some(b=>x>b[0]-2&&x<b[2]+2&&z>b[1]-2&&z<b[3]+2))continue;if(LAC.some(l=>Math.hypot(l[0]-x,l[1]-z)<120))continue;quota[r]--;LAC.push([x,z,LAC.length%7])}
  {const E=AREAS[2];for(let i=0;i<500&&LAC.length<46;i++){const x=E.x0+40+srand()*(E.x1-E.x0-80),z=E.z0+40+srand()*(E.z1-E.z0-80);if(ground(x,z)>2&&!blocked(x,z,2)){LAC.push([x,z,6]);break}}}
  seed=ss;for(let i=0;i<7;i++){const g=new Geo(),c=LACT[i][1];cyl(g,T({w:-1.2}),.32,0,.75,6,c);cyl(g,T({rx:Math.PI,w:-1.2}),.32,0,.5,6,c);for(let k=0;k<3;k++){const a=k*2.1;cyl(g,T({x:Math.cos(a)*.35,z:Math.sin(a)*.35,y:-.2,rz:Math.cos(a)*.5,rx:-Math.sin(a)*.5,w:-1}),.12,0,.45,5,c)}lacM[i]=upload(g)}}
function lacCheck(){if(INSIDE)return;LAC.forEach((l,i)=>{if(P.lac.includes(i)||Math.abs(l[0]-pl.x)>2.2||Math.abs(l[1]-pl.z)>2.2)return;if(Math.hypot(l[0]-pl.x,l[1]-pl.z)<2.2){P.lac.push(i);const n=P.lac.length,bonus=0;sfx.gem();
  toast("Lacrima de "+LACT[l[2]][0]+" trouvée ! ("+n+"/"+LAC.length+")","gold");if(n%6===0){P.items.hipot=(P.items.hipot||0)+1;P.items.hiether=(P.items.hiether||0)+1;toast("Palier de lacrimas : super potion et super éther offerts !","gold")}checkAch();save();hud()}})}
function drawLac(t){if(INSIDE)return;LAC.forEach((l,i)=>{if(P.lac.includes(i))return;const d=Math.hypot(l[0]-pl.x,l[1]-pl.z);if(d>140)return;drawMesh(lacM[l[2]],mdl(l[0],ground(l[0],l[1])+1.2+Math.sin(t*1.7+i)*.25,l[1],t*.9+i,1.3),ONE,.9)})}

/* --- succès et titres --- */
const nDone=f=>Object.keys(Q).filter(id=>f(id)&&done(id)).length;
const ACH=[["prem","Premiers pas","Terminer ta première quête",()=>done("m1"),"Recrue de la guilde",100],["mage","Mage confirmé","Terminer 8 quêtes principales",()=>nDone(id=>Q[id].main)>=8,"Mage confirmé",500],
  ["heros","Héros de Fiora","Terminer l'histoire de Fiora",()=>!!Q.m15&&done("m15"),"Héros de Fiora",2000],["edo","Sauveur des deux mondes","Terminer le chapitre d'Edoria",()=>!!Q.m19&&done("m19"),"Sauveur des deux mondes",3000],
  ["side10","Au service du peuple","Terminer 10 quêtes secondaires",()=>nDone(id=>!Q[id].main)>=10,"Ami du peuple",400],["side40","Infatigable","Terminer 40 quêtes secondaires",()=>nDone(id=>!Q[id].main)>=40,"Infatigable",1500],
  ["vil","Protecteur des villages","Terminer 10 quêtes de village",()=>nDone(id=>/^v[ab]\d/.test(id))>=10,"Protecteur des villages",1000],
  ["lac1","Première lueur","Trouver une lacrima",()=>P.lac.length>=1,null,100],["lac12","Chercheur de lacrimas","Trouver 12 lacrimas",()=>P.lac.length>=12,"Chercheur de lacrimas",800],["lacall","Maître des lacrimas","Trouver toutes les lacrimas",()=>LAC.length&&P.lac.length>=LAC.length,"Maître des lacrimas",5000],
  ["shards","Gardien des éclats","Réunir tous les éclats de lacrima",()=>P.shards.length>=SHARDS.length,"Gardien des éclats",1000],["coffres","Chasseur de trésors","Ouvrir 15 coffres",()=>P.chests.length>=15,"Chasseur de trésors",600],
  ["voy","Grand voyageur","Découvrir 15 villes et villages",()=>P.disc.length>=15,"Grand voyageur",600],["carto","Cartographe","Découvrir 35 villes et villages",()=>P.disc.length>=35,"Cartographe",2000],
  ["mouss","Moussaillon","Prendre la barre de ton bateau",()=>(P.st.boards||0)>=1,"Moussaillon",100],["marin","Marin aguerri","Naviguer 10 minutes",()=>(P.st.sail||0)>=600,"Marin aguerri",600],
  ["loup","Loup de mer","Naviguer 1 minute en pleine tempête",()=>(P.st.storm||0)>=60,"Loup de mer",1200],["tenro","Cap sur Tenrya","Rejoindre l'île Tenrya avec ton propre bateau",()=>!!P.st.tenroSea,"Explorateur des mers",800],
  ["lv10","Niveau 10","Atteindre le niveau 10",()=>P.lvl>=10,null,300],["lv25","Mage de rang A","Atteindre le niveau 25",()=>P.lvl>=25,"Mage de rang A",1000],["lv40","Mage de rang S","Atteindre le niveau 40",()=>P.lvl>=40,"Mage de rang S",3000],
  ["vet","Vétéran","Gagner 25 combats",()=>(P.st.wins||0)>=25,"Vétéran",500],["fleau","Fléau des monstres","Gagner 100 combats",()=>(P.st.wins||0)>=100,"Fléau des monstres",2000],["boss","Tueur de géants","Vaincre 5 boss",()=>Object.keys(P.boss).length>=5,"Tueur de géants",1000],
  ["gour","Gourmet","Manger ou boire 20 fois",()=>(P.st.eat||0)>=20,"Gourmet",300],["mode","Icône de mode","Acheter 5 styles chez les tailleurs",()=>(P.st.buys||0)>=5,"Icône de mode",500],
  ["cur","Curieux","Entrer dans 10 bâtiments",()=>(P.st.ints||0)>=10,"Curieux",300],["riche","Riche à millions","Posséder 20 000 Joyaux",()=>P.jw>=20000,"Riche à millions",0]];
function checkAch(){if(!P||!P.ach)return;for(const a of ACH){if(P.ach.includes(a[0]))continue;let ok=false;try{ok=a[3]()}catch(e){}if(!ok)continue;P.ach.push(a[0]);if(a[5])P.jw+=a[5];sfx.win();
    const pop=$("achpop")||Object.assign(document.createElement("div"),{id:"achpop",className:"achpop"});document.querySelector(".world").appendChild(pop);pop.innerHTML="<small>Succès débloqué</small><b>🏆 "+esc(a[1])+"</b><span>"+esc(a[2])+(a[4]?" · titre « "+esc(a[4])+" »":"")+(a[5]?" · +"+fmt(a[5])+" J":"")+"</span>";pop.classList.remove("on");void pop.offsetWidth;pop.classList.add("on");
    if(a[4]&&!P.title)P.title=a[4];save();hud()}}
const titles=()=>ACH.filter(a=>a[4]&&P.ach.includes(a[0])).map(a=>a[4]);
let ptl=null;function titleLabel(VP,w,h){if(!ptl){ptl=document.createElement("div");ptl.className="ptitle";$("labels").appendChild(ptl)}if(!P.title||BT||OPT.showTitle===false){ptl.style.display="none";return}
  const x=pl.x,y=pl.y+pl.jy+2.75,z=pl.z,c=[VP[0]*x+VP[4]*y+VP[8]*z+VP[12],VP[1]*x+VP[5]*y+VP[9]*z+VP[13],VP[3]*x+VP[7]*y+VP[11]*z+VP[15]];if(c[2]<=.1||busy()){ptl.style.display="none";return}
  ptl.style.display="block";ptl.style.left=((c[0]/c[2])*.5+.5)*w+"px";ptl.style.top=(1-((c[1]/c[2])*.5+.5))*h+"px";const t="« "+P.title+" »<b>"+esc(P.name)+"</b>";if(ptl._t!==t){ptl._t=t;ptl.innerHTML=t}}
function achHTML(){const n=P.ach.length;return'<p class="muted">'+n+" / "+ACH.length+' succès · '+titles().length+' titres débloqués · sous chaque succès : ce qu\'il faut faire, le titre gagné et la récompense en Joyaux</p><div class="achs">'+ACH.map(a=>{const ok=P.ach.includes(a[0]);return'<div class="ach'+(ok?" ok":"")+'"><i>'+(ok?"🏆":"🔒")+"</i><div><b>"+esc(a[1])+"</b><small>"+esc(a[2])+(a[4]?" · titre : « "+esc(a[4])+" »":"")+(a[5]?" · récompense : "+fmt(a[5])+" Joyaux":"")+"</small></div></div>"}).join("")+"</div>"}
function titleHTML(){const ts=titles();return'<p class="muted">Le titre choisi s\'affiche au-dessus de la tête de ton personnage.</p><div class="tlist"><button class="'+(!P.title?"on":"")+'" data-t="">Aucun titre</button>'+ts.map(t=>'<button class="'+(P.title===t?"on":"")+'" data-t="'+esc(t)+'">« '+esc(t)+" »</button>").join("")+"</div>"+(ts.length?"":'<p class="muted">Termine des quêtes et des succès pour gagner des titres.</p>')}

/* --- carte zoomable et déplaçable --- */
const MZ={z:1,cx:null,cz:null,a:null};
mapPanel=function(){const A=INSIDE?AREAS[0]:areaAt(pl.x),px=INSIDE?INT.back.x:pl.x,pz=INSIDE?INT.back.z:pl.z;if(MZ.a!==A.id){MZ.a=A.id;MZ.z=A.id==="main"?5:1;MZ.cx=px;MZ.cz=pz}
  openPanel('<h3>Carte : '+esc(A.n)+'</h3><div class="mapw"><canvas id="bigmap" style="width:100%;height:62vh"></canvas><div class="mapb"><button class="ghost" id="mzi">＋</button><button class="ghost" id="mzo">－</button><button class="ghost" id="mzc">⌖ Moi</button></div></div><p class="muted">Molette : zoom · glisser : déplacer · ★ dorée : quête principale · ★ argentées : secondaires · ⚓ quais · ⛵ ton bateau · ✦ lacrimas trouvées</p><div class="prow"><button class="ghost" data-x>Fermer</button></div>');
  const c=$("bigmap"),W=c.width=c.clientWidth*(devicePixelRatio||1),Hh=c.height=c.clientHeight*(devicePixelRatio||1),x=c.getContext("2d"),img=A.img,AW=A.x1-A.x0,AH=A.z1-A.z0;
  const S=()=>W/AW*MZ.z,P2=(a,b)=>[(a-MZ.cx)*S()+W/2,(b-MZ.cz)*S()+Hh/2],dp=devicePixelRatio||1;
  const draw=()=>{MZ.z=clamp(MZ.z,.8,40);x.fillStyle="#1a3a5a";x.fillRect(0,0,W,Hh);x.imageSmoothingEnabled=MZ.z<6;const o=P2(A.x0,A.z0);x.drawImage(img,o[0],o[1],AW*S(),AH*S());
    x.textAlign="center";x.font="700 "+(15*dp)+"px Georgia,serif";const RECT=[],CL=[],cr=34*dp;for(const t of TOWNS.slice().sort((a,b)=>(b.vil?0:1)-(a.vil?0:1)||(b.r||0)-(a.r||0))){if(areaAt(t.x)!==A)continue;if(t.vil&&MZ.z<3.2)continue;const p=P2(t.x,t.z);if(p[0]<-60||p[0]>W+60||p[1]<-60||p[1]>Hh+60)continue;
      const c=CL.find(c=>Math.hypot(c.p[0]-p[0],c.p[1]-p[1])<cr);if(c)c.l.push(t);else CL.push({p,l:[t]})}
    const lbl=(nm,p,kn,it)=>{const tw=x.measureText(nm).width,rc=[p[0]-tw/2-3*dp,p[1]-26*dp,p[0]+tw/2+3*dp,p[1]-6*dp],hit=RECT.some(r=>rc[0]<r[2]&&rc[2]>r[0]&&rc[1]<r[3]&&rc[3]>r[1]);if(hit)return;RECT.push(rc);x.strokeStyle="#fff4dcf0";x.lineWidth=5*dp;x.lineJoin="round";x.strokeText(nm,p[0],p[1]-10*dp);x.fillStyle=it?"#5a3a1a":kn?"#7a1a10":"#2a1a0a";x.fillText(nm,p[0],p[1]-10*dp)};
    for(const c of CL){const t=c.l[0],base=n=>n.split(",")[0],same=c.l.every(u=>base(u.n)===base(t.n)),kn=c.l.some(u=>P.disc.includes(u.id)),p=P2(t.x,t.z);
      x.fillStyle=kn?"#a8281a":"#3a2410";x.beginPath();x.arc(p[0],p[1],(t.vil?3.5:6)*dp,0,7);x.fill();x.strokeStyle="#fff4dc";x.lineWidth=2*dp;x.stroke();
      x.font="700 "+(15*dp)+"px Georgia,serif";
      if(c.l.length===1||same){if(MZ.z>1.6||!t.vil)lbl(base(t.n),p,kn)}
      else{let rn="";try{rn=RN(region(t.x,t.z))||""}catch(e){}const nm=rn&&!c.l.some(u=>base(u.n)===rn)&&MZ.z<2.2?rn:base(t.n);x.font=(nm===base(t.n)?"700 ":"italic 700 ")+(15*dp)+"px Georgia,serif";lbl(nm,p,kn,nm!==base(t.n))}}
    if(A.id==="main"){const big=new Set(["givre","givremonts","desert","canyon","brasier","archipel","lacgele"]),lb=(t,wx,wz,sz,col)=>{const p=P2(wx,wz);if(p[0]<-200||p[0]>W+200||p[1]<-30||p[1]>Hh+30)return;x.font="italic 700 "+(sz*dp)+"px Georgia,serif";x.lineWidth=4*dp;x.lineJoin="round";x.strokeStyle="#f6ecd2d0";x.strokeText(t,p[0],p[1]);x.fillStyle=col;x.fillText(t,p[0],p[1])};
      x.textAlign="center";for(const k in ZONES){const Z=ZONES[k];if((Z.area||"main")!==A.id||Z.cx==null||!Z.n)continue;if(MZ.z<3.6&&!big.has(k))continue;lb(Z.n,Z.cx,Z.cz+30,MZ.z<2.2?13:11.5,"#6a4420c8")}
      for(const[t,a,b,sz]of[["Océan de l'Ouest",-2400,-300,16],["Mer de Tenrya",-1280,240,14],["Mer du Sud",400,1200,15],["Golfe de l'Est",1700,-900,15],["Mer de Corail",-5200,2400,16],["Mer des Glaces",-4200,-4600,15]]){const w=WF(a,b);lb(t,w[0],w[1],sz,"#3e5e6ec8")}}
    x.font=(14*dp)+"px system-ui";for(const d of DOCKS){if(areaAt(d.lx)!==A)continue;const p=P2(d.wx,d.wz);x.fillText("⚓",p[0],p[1]+5*dp)}if(P.boat&&A.id==="main"&&!BOAT.on){const p=P2(P.boat.x,P.boat.z);x.fillText("⛵",p[0],p[1]+5*dp)}
    x.fillStyle="#9ff";P.lac.forEach(i=>{const l=LAC[i];if(!l||areaAt(l[0])!==A)return;const p=P2(l[0],l[1]);x.fillText("✦",p[0],p[1]+5*dp)});
    actives().forEach(id=>{const q=stepPos(id);if(q&&areaAt(q[0])===A){const p=P2(q[0],q[1]);star(x,p[0],p[1],(Q[id].main?9:6)*dp,Q[id].main?"#ffd84a":"#e0e8f0")}});
    const p=P2(px,pz);x.save();x.translate(p[0],p[1]);x.rotate(-pl.ry);x.fillStyle="#ff3b5c";x.strokeStyle="#fff";x.lineWidth=2*dp;x.beginPath();x.moveTo(0,-11*dp);x.lineTo(7*dp,8*dp);x.lineTo(0,4*dp);x.lineTo(-7*dp,8*dp);x.closePath();x.fill();x.stroke();x.restore()};
  draw();c.onwheel=e=>{e.preventDefault();const r=c.getBoundingClientRect(),mx=(e.clientX-r.left)*dp,my=(e.clientY-r.top)*dp,wx=(mx-W/2)/S()+MZ.cx,wz=(my-Hh/2)/S()+MZ.cz;MZ.z*=e.deltaY<0?1.2:1/1.2;MZ.z=clamp(MZ.z,.8,40);MZ.cx=wx-(mx-W/2)/S();MZ.cz=wz-(my-Hh/2)/S();draw()};
  let dr=null;c.onpointerdown=e=>{dr=[e.clientX,e.clientY];c.setPointerCapture(e.pointerId)};c.onpointermove=e=>{if(!dr)return;MZ.cx-=(e.clientX-dr[0])*dp/S();MZ.cz-=(e.clientY-dr[1])*dp/S();dr=[e.clientX,e.clientY];draw()};c.onpointerup=()=>dr=null;
  $("mzi").onclick=()=>{MZ.z*=1.5;draw()};$("mzo").onclick=()=>{MZ.z/=1.5;draw()};$("mzc").onclick=()=>{MZ.cx=px;MZ.cz=pz;draw()}};

/* --- menu de jeu --- */
let gmCat="accueil";const GMC=[["accueil","🏠","Aventure"],["inv","🎒","Inventaire"],["equipe","⚔️","Équipe"],["look","👘","Apparence"],["journal","📜","Journal"],["carte","🗺️","Carte"],["ach","🏆","Succès"],["titre","🎖️","Titres"],["param","⚙️","Réglages"],["save","💾","Sauvegarder"],["quit","🚪","Quitter"]];
function gameMenu(){if(!P||BT||D)return;if(panel&&!$("gm")?.classList.contains("on")){closePanel()}unlock();panel=true;clearInput();let m=$("gm");if(!m){m=document.createElement("div");m.id="gm";m.className="gm";document.querySelector(".world").appendChild(m)}m.classList.add("on");rGm()}
function closeGm(){const m=$("gm");if(m)m.classList.remove("on");panel=false}
function rGm(){const m=$("gm"),hh=Math.floor((OPT.tod==="cycle"?P.time:+OPT.tod/24)*24),loc=INSIDE?"Intérieur":RN(region(pl.x,pl.z));
  let body="";if(gmCat==="accueil"){const dn=Object.keys(Q).filter(done).length;body='<div class="gmhero"><div class="gmname">'+esc(P.name)+(P.title?'<small>« '+esc(P.title)+" »</small>":"")+'</div><div class="gmstats">'+
      [["Niveau",P.lvl],["Joyaux",fmt(P.jw)],["Quêtes",dn+" / "+Object.keys(Q).length],["Lacrimas",P.lac.length+" / "+LAC.length],["Succès",P.ach.length+" / "+ACH.length],["Lieu",loc],["Météo",INSIDE?"À l'abri":WX.name],["Heure",(hh<10?"0":"")+hh+" h"]].map(s=>"<div><small>"+s[0]+"</small><b>"+esc(String(s[1]))+"</b></div>").join("")+
      '</div><div class="gmbars"><label>🍖 Faim <span class="g"><i style="width:'+P.food+'%"></i></span></label><label>💧 Soif <span class="g w"><i style="width:'+P.water+'%"></i></span></label></div><p class="muted">Astuce : les épiceries vendent nourriture et boissons, les tailleurs des tenues et coiffures. Ton bateau est amarré au port d\'Hargane : approche du quai et appuie sur '+keyName(BIND.interagir)+'.</p></div>'}
  else if(gmCat==="inv")body=invHTML();else if(gmCat==="ach")body=achHTML();else if(gmCat==="titre")body=titleHTML();
  m.innerHTML='<div class="gmside"><div class="gmlogo">Drakaina Tail<small>la légende des fées-dragons</small></div>'+GMC.map(c=>'<button class="'+(gmCat===c[0]?"on":"")+'" data-g="'+c[0]+'"><i>'+c[1]+"</i>"+c[2]+"</button>").join("")+'<button class="res" data-g="close"><i>▶</i>Reprendre</button></div><div class="gmmain"><h2>'+(GMC.find(c=>c[0]===gmCat)||[0,0,""])[2]+"</h2>"+body+"</div>";
  m.querySelectorAll("[data-g]").forEach(b=>b.onclick=()=>{const g=b.dataset.g;click();
    if(g==="close")return closeGm();if(g==="equipe"){closeGm();return teamPanel()}if(g==="journal"){closeGm();return journal()}if(g==="carte"){closeGm();return mapPanel()}if(g==="look"){closeGm();return styleEditor("menu")}
    if(g==="param")return settings();if(g==="save"){save();toast("Partie sauvegardée");return}if(g==="quit"){save();closeGm();exitFs();show("vTitle");return}gmCat=g;rGm()});
  if(gmCat==="inv")bindInv(m,rGm);if(gmCat==="titre")m.querySelectorAll("[data-t]").forEach(b=>b.onclick=()=>{P.title=b.dataset.t||null;click();save();rGm()})}
document.addEventListener("keydown",e=>{if(e.key!=="Escape"||setOpen||bindWait)return;const m=$("gm");if(m&&m.classList.contains("on")){e.stopImmediatePropagation();e.preventDefault();closeGm();return}
  if(STY){e.stopImmediatePropagation();e.preventDefault();$("styNo")&&$("styNo").click()}},true);

/* --- branchements dans la boucle du jeu --- */
let LI=false,achT=0,asT=0;
function ensureP(){if(!P)return;P.look=P.look||Object.assign({},LOOKDEF);P.own=P.own||[];P.st=P.st||{};if(P.food==null){P.food=100;P.water=100;P.items.pain=(P.items.pain||0)+3;P.items.eau=(P.items.eau||0)+3}P.hot=P.hot||["potion","pain","eau","ether"];P.lac=P.lac||[];P.ach=P.ach||[]}
function initLife(){LI=true;setHint();if(!$("mbtn")){const m=document.createElement("button");m.id="mbtn";m.className="mbtn";m.title="Menu (Échap)";m.textContent="☰";m.onclick=()=>gameMenu();document.querySelector(".world").appendChild(m)}applyOpt();for(const n of NPCS){if(!/^(tl_|ep_|vt|vf)/.test(n.id))continue;const free=(x,z)=>{let f=0;for(let a=0;a<8;a++){const xx=x+Math.cos(a)*2.5,zz=z+Math.sin(a)*2.5;if(!blocked(xx,zz,.5)&&ground(xx,zz)>-.3)f++}return f>2&&ground(x,z)>0};
    if(free(n.x,n.z))continue;outer:for(let r=2;r<30;r+=2)for(let a=0;a<12;a++){const x=n.x+Math.cos(a/12*6.28)*r,z=n.z+Math.sin(a/12*6.28)*r;if(free(x,z)&&!blocked(x,z,.8)){n.x=x;n.z=z;addC(x,z,.6);break outer}}}
buildDocks();registerEntrances();placeLacrimas();pickWeather();WX.t=rf(60,120);for(const k in WX.c)WX.c[k]=WX.g[k]}
const _begin=begin;begin=function(fresh){ensureP();BOAT.on=false;INSIDE=false;_begin(fresh);setHint();setTimeout(()=>{if(fresh)toast("Ton bateau t'attend au port d'Hargane : prends la mer quand tu veux !","gold")},4000)};
const _upd=update;update=function(dt){if(!LI)initLife();_upd(dt);boatUpdate(dt);wxUpdate(dt);survival(dt);lacCheck();achT-=dt;if(achT<0){achT=3;checkAch()}if(OPT.autosave){asT+=dt;if(asT>OPT.autosave*60&&!busy()&&!BOAT.on){asT=0;save()}}};
function nearHook(){if(INSIDE){doorNear();return}boatNear();if(!near&&!BOAT.on)doorNear()}
function drawExtra(sp,t){drawBoat(sp);drawInterior(sp);if(!sp)drawLac(t)}
function camHook(e,tg){if(STY){const cr0=STY.camRy!=null?STY.camRy:pl.ry,fx=-Math.sin(cr0),fz=-Math.cos(cr0),rx=Math.cos(cr0),rz=-Math.sin(cr0);const zd=STY.zd||3.4,zy=STY.zy||1,ox=zd<2?.35:1.0;tg[0]=pl.x-rx*ox;tg[1]=pl.y+zy;tg[2]=pl.z-rz*ox;return intCam([pl.x+fx*zd-rx*ox,pl.y+zy+.15,pl.z+fz*zd-rz*ox],tg)}
  if(INSIDE)return intCam(e,tg);if(BOAT.on)e[1]=Math.max(e[1],1.2);return e}
const _light=lighting;lighting=function(){return wxLight(_light())};
const _hud=hud;hud=function(){_hud();if(!P)return;$("hJ").textContent="💎 "+fmt(P.jw);let s=$("hSurv");if(!s){s=document.createElement("div");s.id="hSurv";s.className="chip surv";document.querySelector(".world .hud").appendChild(s)}
  s.innerHTML='<label title="Faim">🍖<span class="g'+(P.food<25?" low":"")+'"><i style="width:'+P.food+'%"></i></span></label><label title="Soif">💧<span class="g w'+(P.water<25?" low":"")+'"><i style="width:'+P.water+'%"></i></span></label>';
  let hb=$("hotbar");if(!hb){hb=document.createElement("div");hb.id="hotbar";hb.className="hotbar";document.querySelector(".world").appendChild(hb)}
  hb.innerHTML=[0,1,2,3].map(i=>{const k=P.hot[i];return'<button data-s="'+i+'"><kbd>'+keyName(BIND["slot"+(i+1)])+"</kbd><i>"+(k?ICON[k]||"📦":"")+"</i><small>"+(k?(P.items[k]||0):"")+"</small></button>"}).join("");hb.querySelectorAll("[data-s]").forEach(b=>b.onclick=()=>useSlot(+b.dataset.s))};
const _vic=victory;victory=function(){P.st.wins=(P.st.wins||0)+1;return _vic.apply(this,arguments)};
const _hide=hideWorldUI;hideWorldUI=function(b){_hide(b);document.querySelectorAll("#hotbar,#hSurv,#mbtn").forEach(e=>e.style.visibility=b?"hidden":"")};
function setHint(){const k=a=>keyName(BIND[a]);$("hint").textContent=touch?"Joystick : bouger · glisser : caméra · A : parler":k("avancer")+k("gauche")+k("reculer")+k("droite")+" : bouger · souris : caméra · "+k("sauter")+" : sauter · "+k("courir")+" : courir · "+k("interagir")+" : parler/entrer · "+k("inventaire")+" : inventaire · "+k("carte")+" : carte · 1-4 : raccourcis · Échap : menu"}

/* --- sauvegarde sûre : sur le bateau ou dans un bâtiment --- */
const _save=save;save=function(){if(!P)return _save();if(BOAT.on){P.boat={x:BOAT.x,z:BOAT.z,ry:BOAT.ry};P.onBoat=1}else P.onBoat=0;_save();if(INSIDE&&INT&&INT.back){P.pos={x:INT.back.x,z:INT.back.z};store.set("ft4-save",P)}};
let posFix=false;const _b3=begin;begin=function(fresh){posFix=!fresh;_b3(fresh)};
function fixPos(){posFix=false;if(P.onBoat&&P.boat&&water(P.boat.x,P.boat.z)){BOAT.on=true;BOAT.x=P.boat.x;BOAT.z=P.boat.z;BOAT.ry=P.boat.ry;BOAT.v=0;pl.x=BOAT.x;pl.z=BOAT.z;pl.ry=BOAT.ry;cam.dist=Math.max(cam.dist,13);eye=null;return}
  if(pl.x>INX||ground(pl.x,pl.z)<-.3){let best=null,bd=1e9;for(const d of DOCKS){const k=Math.hypot(d.lx-pl.x,d.lz-pl.z);if(k<bd){bd=k;best=d}}if(best&&bd<600){pl.x=best.lx;pl.z=best.lz}else{pl.x=TOWN.magnolia.x-3;pl.z=TOWN.magnolia.z-11.2}placeFollowers();eye=null;streamTick(pl.x,pl.z,1e9);save()}}
{const _u2=update;update=function(dt){if(posFix&&LI)fixPos();_u2(dt)}}
