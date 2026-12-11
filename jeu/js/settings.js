/* ===== Réglages complets (comme dans tous les jeux) ===== */
const OPTDEF={preset:"haut",dist:340,veg:1,shadows:true,shq:1,rs:1,fov:57,weather:true,rainfx:true,fogm:1,bright:1,contrast:1,sat:1,tod:"cycle",daylen:18,fpscap:240,
  vol:.8,sound:true,music:true,mvol:.6,amb:.7,steps:true,uisnd:true,thunder:true,sens:1,invY:false,smooth:14,camd:9,krot:1,minimap:true,qside:true,names:true,showTitle:true,hotbar:true,surv:true,toasts:"tout",uis:1,fps:false,
  diff:"normal",bs:1,hunger:"normal",autosave:3,txt:1,flash:1,motion:1};
for(const k in OPTDEF)if(OPT[k]==null)OPT[k]=OPTDEF[k];
const PRESETS={bas:{dist:220,veg:.5,shadows:false,shq:1,rs:.75,low:true},moyen:{dist:300,veg:.75,shadows:true,shq:1,rs:1,low:false},haut:{dist:380,veg:1,shadows:true,shq:1,rs:1,low:false},ultra:{dist:520,veg:1.3,shadows:true,shq:2,rs:1.25,low:false}};
function applyOpt(){const sh=(id,on)=>{const e=$(id);if(e)e.style.display=on?"":"none"};sh("mm",OPT.minimap);sh("qside",OPT.qside);sh("hotbar",OPT.hotbar);sh("hSurv",OPT.surv&&OPT.hunger!=="off");sh("clock",OPT.minimap);
  const z=String(OPT.uis);document.querySelectorAll(".world .hud,#qside,#mm,#clock,#bt,#hotbar").forEach(e=>{e.style.zoom=z});
  document.querySelectorAll("#dlg,#pbox,.gm,.sty").forEach(e=>{e.style.zoom=String(OPT.txt)});
  const c=$("cv3");if(c)c.style.filter=(OPT.bright!==1||OPT.contrast!==1||OPT.sat!==1)?"brightness("+OPT.bright+") contrast("+OPT.contrast+") saturate("+OPT.sat+")":"";
  let f=$("fps");if(!f){f=document.createElement("div");f.id="fps";f.className="fpsc";(document.querySelector(".world")||document.body).appendChild(f)}f.style.display=OPT.fps?"block":"none";saveOpt()}
let setTab="gfx",setOpen=false;
const SCATS=[["gfx","🖥️","Graphismes"],["aff","🌗","Affichage"],["aud","🔊","Audio"],["ctl","🎮","Commandes"],["ui","🧭","Interface"],["game","⚔️","Jeu"],["acc","♿","Accessibilité"],["sys","💾","Système"]];
function settings(){setOpen=true;let ov=$("setv");if(!ov){ov=document.createElement("div");ov.id="setv";ov.className="setv";document.body.appendChild(ov)}ov.classList.add("on");if(document.pointerLockElement)document.exitPointerLock();rSet()}
function closeSettings(){setOpen=false;bindWaitOff();const ov=$("setv");if(ov)ov.classList.remove("on");applyOpt()}
function bindWaitOff(){if(typeof bindWait!=="undefined")bindWait=null}
const RF={},pct=v=>Math.round(v*100)+" %",xf=v=>"×"+(+v).toFixed(2).replace(/\.?0+$/,"");
function rSet(){const ov=$("setv");if(!ov)return;
  const sel=(id,k,lab,opts,help)=>'<div class="srow"><label for="'+id+'">'+lab+(help?'<small>'+help+'</small>':'')+'</label><select id="'+id+'" data-o="'+k+'">'+opts.map(o=>'<option value="'+o[0]+'"'+(String(o[0])===String(OPT[k])?" selected":"")+">"+o[1]+"</option>").join("")+"</select></div>";
  const rng=(id,k,lab,mn,mx,st,f,help)=>{RF[id]=f;return'<div class="srow"><label for="'+id+'">'+lab+(help?'<small>'+help+'</small>':'')+'</label><span class="rg"><input type="range" id="'+id+'" data-o="'+k+'" min="'+mn+'" max="'+mx+'" step="'+st+'" value="'+OPT[k]+'"><output id="'+id+'v">'+f(OPT[k])+'</output></span></div>'};
  const chk=(id,k,lab,help)=>'<div class="srow"><label for="'+id+'">'+lab+(help?'<small>'+help+'</small>':'')+'</label><label class="sw"><input type="checkbox" id="'+id+'" data-o="'+k+'"'+(OPT[k]?" checked":"")+"><i></i></label></div>";
  const btn=(id,lab,txt,help)=>'<div class="srow"><label>'+lab+(help?'<small>'+help+'</small>':'')+'</label><button class="ghost" id="'+id+'">'+txt+"</button></div>";
  const H=t=>"<h4>"+t+"</h4>";let b="";
  if(setTab==="gfx")b=H("Qualité")+chk("sAq","autoq","Qualité automatique","Baisse tout seul la qualité si le jeu rame")+chk("sSty","style","Graphismes stylisés","Grand ciel bleu, nuages, montagnes au loin, couleurs vives, textures du sol (désactive si le jeu rame)")+sel("sPre","preset","Préréglage",[["bas","Bas"],["moyen","Moyen"],["haut","Haut"],["ultra","Ultra"],["perso","Personnalisé"]],"Règle tout d'un coup selon ton PC")+
    rng("sDist","dist","Distance d'affichage",180,700,20,v=>v+" m","Plus loin = plus beau mais plus lourd")+rng("sVeg","veg","Densité de végétation",.3,1.5,.1,pct,"Pour les zones chargées ensuite")+rng("sRs","rs","Échelle de rendu",.5,1.5,.05,pct,"Moins de 100 % = plus fluide")+
    H("Ombres")+chk("sSh","shadows","Ombres en temps réel")+sel("sShq","shq","Qualité des ombres",[[1,"Normale"],[2,"Haute (au prochain lancement)"]])+
    H("Ambiance")+chk("sWx","weather","Météo dynamique","Pluie, orages, brume, neige, tempêtes en mer")+chk("sRain","rainfx","Effets de pluie et de neige à l'écran")+rng("sFog","fogm","Visibilité dans le brouillard",.6,1.6,.1,xf,"Plus haut = brouillard moins épais");
  else if(setTab==="aff")b=H("Écran")+btn("sFs","Plein écran",document.fullscreenElement?"Quitter le plein écran":"Passer en plein écran","Dans le navigateur, maintiens Échap pour sortir")+rng("sFov","fov","Champ de vision",45,95,1,v=>v+"°")+
    sel("sCap","fpscap","Images par seconde max.",[[0,"Illimité"],[30,"30 i/s"],[60,"60 i/s"],[120,"120 i/s"],[144,"144 i/s"],[165,"165 i/s"],[240,"240 i/s"]],"Au-delà de la fréquence de ton écran, utilise le launcher (il débloque la limite). Limiter soulage les PC portables")+H("Image")+rng("sBr","bright","Luminosité",.6,1.5,.05,pct)+rng("sCo","contrast","Contraste",.7,1.4,.05,pct)+rng("sSa","sat","Saturation des couleurs",0,1.6,.05,pct)+
    H("Temps")+sel("sTod","tod","Heure du jour",[["cycle","Cycle jour/nuit"],[8,"Toujours le matin"],[13,"Toujours midi"],[18.5,"Toujours le coucher du soleil"],[23,"Toujours la nuit"]])+sel("sDay","daylen","Durée d'une journée",[[9,"9 minutes"],[18,"18 minutes"],[36,"36 minutes"],[60,"1 heure"]]);
  else if(setTab==="aud")b=H("Volume")+chk("sSnd","sound","Son activé")+rng("sVol","vol","Volume général",0,1,.05,pct)+H("Musique")+chk("sMu","music","Musique du menu principal")+rng("sMv","mvol","Volume de la musique",0,1,.05,pct)+H("Ambiance")+rng("sAm","amb","Sons d'ambiance",0,1,.05,pct,"Vent, oiseaux, vagues, pluie, grillons, feu de cheminée…")+chk("sSt","steps","Bruits de pas")+H("Sons")+chk("sUi","uisnd","Sons de l'interface","Clics des menus")+chk("sTh","thunder","Tonnerre pendant les orages")+'<p class="muted">Le saut est silencieux. Les bruitages de combat et de quêtes suivent le volume général.</p>';
  else if(setTab==="ctl")b=H("Souris et caméra")+rng("sSens","sens","Sensibilité de la souris",.3,2.5,.1,xf)+chk("sInv","invY","Inverser l'axe vertical")+rng("sSm","smooth","Réactivité de la caméra",4,24,1,v=>v<9?"Douce":v<17?"Normale":"Vive")+
    rng("sCd","camd","Distance de la caméra",4,20,1,v=>v+" m","La molette la change aussi en jeu")+rng("sKr","krot","Rotation au clavier (← →)",.4,2.5,.1,xf);
  else if(setTab==="ui")b=H("Affichage en jeu")+chk("sMm","minimap","Mini-carte et horloge")+chk("sQs","qside","Suivi des quêtes")+chk("sHb","hotbar","Barre de raccourcis 1 à 4")+chk("sSv","surv","Jauges de faim et de soif")+chk("sNm","names","Noms des personnages")+chk("sTi","showTitle","Ton titre au-dessus de la tête")+
    sel("sTo","toasts","Notifications",[["tout","Toutes"],["important","Importantes seulement"]])+H("Taille")+rng("sUis","uis","Taille de l'interface",.8,1.3,.05,pct)+chk("sFps","fps","Compteur d'images par seconde");
  else if(setTab==="game")b=H("Difficulté")+sel("sDiff","diff","Difficulté des combats",[["facile","Facile"],["normal","Normal"],["difficile","Difficile"]],"Force des ennemis")+rng("sBs","bs","Vitesse des animations de combat",.75,2,.25,xf)+
H("Sauvegarde")+sel("sAs","autosave","Sauvegarde automatique",[[0,"Désactivée"],[1,"Toutes les minutes"],[3,"Toutes les 3 minutes"],[5,"Toutes les 5 minutes"]],"En plus des sauvegardes aux auberges et aux quêtes");
  else if(setTab==="acc")b=H("Lisibilité")+rng("sTx","txt","Taille du texte des menus et dialogues",.85,1.4,.05,pct)+H("Confort")+rng("sFl","flash","Intensité des éclairs",0,1,.1,pct,"0 % = aucun flash lumineux")+rng("sMo","motion","Roulis du bateau",0,1,.1,pct,"Baisse-le si tu as le mal de mer");
  else b=H("Sauvegarde")+btn("sExp","Exporter ma partie","Télécharger","Fichier de sauvegarde à garder en lieu sûr")+btn("sImp","Importer une partie","Choisir un fichier")+btn("sDel","Effacer la sauvegarde","Effacer","Action définitive")+
    H("Réglages")+btn("sRst","Tous les réglages par défaut","Réinitialiser")+'<p class="muted">Drakaina Tail · jeu de fan non officiel. Version '+new Date().getFullYear()+".</p>";
  ov.innerHTML='<div class="sfull" role="dialog" aria-label="Réglages"><aside><div class="slogo">Réglages</div>'+SCATS.map(c=>'<button class="'+(c[0]===setTab?"on":"")+'" data-t="'+c[0]+'"><i>'+c[1]+"</i>"+c[2]+"</button>").join("")+
    '<button class="sback" id="sOk">◂ Retour</button></aside><section><h2>'+SCATS.find(c=>c[0]===setTab)[2]+'</h2><div class="sbody">'+b+"</div></section></div>";
  ov.querySelectorAll("[data-t]").forEach(e=>e.onclick=()=>{setTab=e.dataset.t;bindWaitOff();click();rSet()});
  ov.querySelectorAll("[data-o]").forEach(e=>{const k=e.dataset.o,ev=e.type==="range"?"input":"change";e.addEventListener(ev,()=>{let v=e.type==="checkbox"?e.checked:e.value;if(e.type==="range"||(e.tagName==="SELECT"&&v!==""&&!isNaN(+v)&&k!=="tod"))v=+v;
    OPT[k]=v;if(["dist","veg","shadows","shq","rs"].includes(k)){OPT.preset="perso";const p=$("sPre");if(p)p.value="perso"}if(k==="preset"&&PRESETS[v]){Object.assign(OPT,PRESETS[v]);rSet()}
    if(k==="camd"&&typeof cam!=="undefined")cam.dist=v;if(k==="sound"&&typeof setSnd==="function")setSnd();if(k==="weather"&&typeof pickWeather==="function"&&P)pickWeather();
    const o=$(e.id+"v");if(o&&RF[e.id])o.textContent=RF[e.id](v);applyOpt();if(k==="vol"&&ev==="input")clearTimeout(rSet.t),rSet.t=setTimeout(()=>beep(660,.08,"triangle",.05),120)})});
  $("sOk").onclick=()=>{click();closeSettings()};
  const on=(id,f)=>{const e=$(id);if(e)e.onclick=f};
  on("sFs",()=>{toggleFs();setTimeout(rSet,400)});
  on("sExp",()=>{const s=store.get("ft4-save");if(!s)return toast("Aucune partie à exporter");const a=document.createElement("a");a.href=URL.createObjectURL(new Blob([JSON.stringify(s)],{type:"application/json"}));a.download="drakaina-tail-sauvegarde.json";a.click();toast("Sauvegarde exportée")});
  on("sImp",()=>{const i=document.createElement("input");i.type="file";i.accept=".json,application/json";i.onchange=()=>{const f=i.files[0];if(!f)return;f.text().then(t=>{try{const s=JSON.parse(t);if(!s||!s.name||!s.team)throw 0;store.set("ft4-save",s);toast("Partie importée : "+s.name+" (Continuer l'aventure)","gold")}catch(e){toast("Fichier de sauvegarde invalide")}})};i.click()});
  on("sDel",()=>{const b=$("sDel");if(b.dataset.c){store.set("ft4-save",null);try{localStorage.removeItem("ft4-save")}catch(e){}toast("Sauvegarde effacée");b.textContent="Effacée";b.disabled=true}else{b.dataset.c=1;b.textContent="Confirmer : effacer pour de bon"}});
  on("sRst",()=>{const bind=OPT.bind;Object.assign(OPT,OPTDEF,PRESETS.haut,{preset:"haut",bind});click();applyOpt();rSet();toast("Réglages par défaut rétablis")})}
document.addEventListener("keydown",e=>{if(setOpen&&e.key==="Escape"&&!(typeof bindWait!=="undefined"&&bindWait)){e.stopImmediatePropagation();e.preventDefault();closeSettings()}},true);
{const m=document.querySelector("#vTitle .menu"),bs=$("bSnd");if(m&&bs&&!$("bSet")){const b=document.createElement("button");b.className="ghost";b.id="bSet";b.textContent="Réglages";m.insertBefore(b,bs);b.onclick=()=>{click();settings()}}}
let fpsN=0,fpsT=0;function fpsTick(){fpsN++;const t=performance.now();if(t-fpsT>500){const f=$("fps");if(f&&OPT.fps)f.textContent=Math.round(fpsN*1000/(t-fpsT))+" i/s";fpsN=0;fpsT=t}}
applyOpt();

/* --- musique : thème au menu, ambiance en jeu --- */
const MUS={titre:new Audio("audio/titre.mp3"),ok:false};for(const k of["titre"]){MUS[k].loop=true;MUS[k].preload="auto";MUS[k].volume=0}
function musTick(){if(!MUS.ok)return;const want=$("vPlay").classList.contains("on")?"":"titre",tv=OPT.music&&OPT.sound?OPT.mvol*(OPT.vol==null?1:OPT.vol):0;
  for(const k of["titre"]){const a=MUS[k],t=k===want?tv:0;let v=a.volume+(t-a.volume)*.25;if(Math.abs(t-v)<.01)v=t;try{a.volume=clamp(v,0,1)}catch(e){}if(t>0&&a.paused){const r=a.play();if(r&&r.catch)r.catch(()=>{})}if(t===0&&v===0&&!a.paused)a.pause()}}
const musGo=()=>{if(MUS.ok)return;MUS.ok=true;musTick()};document.addEventListener("pointerdown",musGo,true);document.addEventListener("keydown",musGo,true);setInterval(musTick,150);
