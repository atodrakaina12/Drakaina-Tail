/* =====================================================================
   v12.js : V1.3, menu Échap réorganisé, interface en jeu plus claire,
   heure et évènements communs à tous les joueurs, corrections Alt+Tab
   ===================================================================== */
const V12={ret:null,userClose:false,force:null,svT:0,evDone:{},trkT:0};
try{if(OPT.qmax==null)OPT.qmax=3;if(OPT.engine==null)OPT.engine="babylon";if(OPT.npcvrm==null)OPT.npcvrm=true;for(const k of["gmus","voices","dodge"])if(OPT[k]==null)OPT[k]=true}catch(e){}
const v12hm=t=>{const H=Math.floor(t*24)%24,M=Math.floor((t*24-Math.floor(t*24))*60);return(H<10?"0":"")+H+":"+(M<10?"0":"")+M};
const v12dist=p=>{if(!p||INSIDE)return null;const A=areaAt(pl.x);if(areaAt(p[0])!==A)return -1;return Math.hypot(p[0]-pl.x,p[1]-pl.z)};
const v12place=p=>{try{return RN(region(p[0],p[1]))||""}catch(e){return""}};
const v12m=d=>d==null?"":d<0?"autre région":d<1000?Math.round(d)+" m":(d/1000).toFixed(1).replace(".",",")+" km";

/* ---------------- 1. Alt+Tab : rien ne reste bloqué ---------------- */
function v12unstick(){
  try{if(document.body.classList.contains("cine")){if(!CINE)document.body.classList.remove("cine");else{const tot=CINE.shots.reduce((a,s)=>a+s.d,0);if((performance.now()-CINE.t0)/1000>tot+1)cineEnd()}}}catch(e){}
  try{if(document.body.classList.contains("talkcam")&&(!D||BT))document.body.classList.remove("talkcam")}catch(e){}
  try{drag=null}catch(e){}
  try{for(const k in keys)keys[k]=false}catch(e){}
  try{if(!document.body.classList.contains("cine")){const c=$("cineK");if(c)c.style.display="none"}}catch(e){}}
window.addEventListener("focus",v12unstick);document.addEventListener("visibilitychange",()=>{if(!document.hidden)v12unstick()});
setInterval(()=>{try{if(document.body.classList.contains("cine")&&!CINE)document.body.classList.remove("cine");if(document.body.classList.contains("talkcam")&&!D)document.body.classList.remove("talkcam")}catch(e){}},1000);

/* ---------------- 2. Heure commune à tous les joueurs ---------------- */
// une journée = 24 minutes réelles (1 heure du jeu = 1 minute), calée sur l'horloge réelle
const V12DAY=24*60;
const wTime=()=>window.TFIX!=null?window.TFIX:((Date.now()/1000/V12DAY)+.3)%1;
{const _u=update;update=function(dt){const r=_u.apply(this,arguments);if(P){const w=wTime(),d=Math.abs(P.time-w);if(d>.02&&d<.98)P.lastT=w;P.time=w}return r}}
try{OPT.tod="cycle";OPT.daylen=24}catch(e){}

/* ---------------- 3. Évènements communs, planning ---------------- */
// mêmes évènements, aux mêmes heures, pour tout le monde (calculés depuis l'horloge réelle)
const V12EV={slot:20*60000,len:5*60000};
const V12EVT={etoiles:["🌠","Pluie d'étoiles filantes","XP des combats × 1,5 partout"],lune:["🌙","Lune bleue","La jauge ultime se remplit plus vite et commence à 50 %"],
  fete:["🎉","Fête","Rends-toi dans la ville : toute l'équipe récupère ses forces"],marche:["🧺","Jour de marché","Passe en ville : un marchand ambulant t'offre des matériaux"]};
const v12rnd=n=>{let t=(n*2654435761)>>>0;t+=0x6D2B79F5;t=Math.imul(t^t>>>15,t|1);t^=t+Math.imul(t^t>>>7,t|61);return((t^t>>>14)>>>0)/4294967296};
let V12TOWNS=null;
function v12towns(){if(V12TOWNS)return V12TOWNS;V12TOWNS=(TOWNS||[]).filter(t=>!t.vil&&t.n&&areaAt(t.x)&&areaAt(t.x).id==="main").map(t=>({id:t.id,n:t.n.split(",")[0]}));
  const seen=new Set();V12TOWNS=V12TOWNS.filter(t=>!seen.has(t.n)&&seen.add(t.n));return V12TOWNS}
function v12evAt(s){const r=v12rnd(s);if(r>.72)return null;const ks=Object.keys(V12EVT),k=ks[Math.floor(v12rnd(s*7+3)*ks.length)],T=v12towns(),town=(k==="fete"||k==="marche")&&T.length?T[Math.floor(v12rnd(s*13+5)*T.length)]:null;
  const t0=s*V12EV.slot+Math.floor(v12rnd(s*3+1)*10)*60000;return{s,k,town,t0,t1:t0+V12EV.len}}
function v12evList(n){const now=Date.now(),s0=Math.floor(now/V12EV.slot)-1,L=[];for(let s=s0;L.length<n&&s<s0+400;s++){const e=v12evAt(s);if(e&&e.t1>now)L.push(e)}return L}
function v12evNow(){const now=Date.now();return v12evList(2).find(e=>e.t0<=now&&now<e.t1)||null}
const v12clock=t=>{const d=new Date(t);return(d.getHours()<10?"0":"")+d.getHours()+"h"+(d.getMinutes()<10?"0":"")+d.getMinutes()};
try{EVT.next=Infinity}catch(e){}
setInterval(()=>{if(!P||!built)return;try{EVT.next=Infinity}catch(e){}const e=v12evNow(),play=$("vPlay").classList.contains("on");
  let c=$("v12ev");if(!c){c=document.createElement("div");c.id="v12ev";document.body.appendChild(c)}
  if(!e||!play||BT){c.style.display="none";if(EVT.on&&!e)EVT.on=null;return}
  const V=V12EVT[e.k],min=Math.max(1,Math.ceil((e.t1-Date.now())/60000));c.style.display="";c.innerHTML="<b>"+V[0]+" "+V[1]+(e.town?" à "+esc(e.town.n):"")+"</b> · encore "+min+" min";
  if(e.k==="etoiles"||e.k==="lune"){EVT.on=e.k;EVT.until=performance.now()+(e.t1-Date.now())}else EVT.on=null;
  if(!V12.evDone["a"+e.s]){V12.evDone["a"+e.s]=1;banner(V[1]+(e.town?" à "+e.town.n:""),"gold");toast(V[2],"gold")}
  if(e.town&&!V12.evDone["g"+e.s]&&!INSIDE){let here="";try{here=RN(region(pl.x,pl.z))}catch(x){}if(here&&here.split(",")[0]===e.town.n){V12.evDone["g"+e.s]=1;
    if(e.k==="fete"){P.team.forEach(m=>{m.hp=mhp(m.id);m.mp=mmp(m.id)});sfx.heal&&sfx.heal();toast("🎉 La fête te redonne des forces : équipe soignée !","gold");hud()}
    else{P.mat=P.mat||{};const ms=Object.values(MATN);const m=ms[Math.floor(Math.random()*ms.length)];P.mat[m]=(P.mat[m]||0)+3;toast("🧺 Un marchand ambulant t'offre 3 × "+m,"gold");save()}}}},1000);
function v12evHTML(){const T=v12towns(),f=V12.evF||"",L=v12evList(40).filter(e=>!f||(e.town?e.town.id===f:f==="*")).slice(0,14),now=Date.now();
  return'<p class="muted">Les évènements sont les mêmes pour tous les joueurs, aux mêmes heures. Étoiles filantes et lune bleue touchent tout le royaume ; fêtes et marchés ont lieu dans une ville : sois-y à temps.</p>'+
    '<div class="v12f"><label>Afficher : <select id="v12evf"><option value="">Tous les évènements</option><option value="*"'+(f==="*"?" selected":"")+'>Tout le royaume</option>'+T.map(t=>'<option value="'+t.id+'"'+(f===t.id?" selected":"")+">"+esc(t.n)+"</option>").join("")+'</select></label></div>'+
    '<div class="v12evl">'+(L.length?L.map(e=>{const V=V12EVT[e.k],on=e.t0<=now;return'<div class="v12evr'+(on?" on":"")+'"><span class="t">'+(on?"En cours":v12clock(e.t0))+'</span><span class="i">'+V[0]+'</span><div><b>'+V[1]+'</b><small>'+(e.town?"📍 "+esc(e.town.n)+" · ":"🌍 Tout le royaume · ")+V[2]+" · "+Math.round(V12EV.len/60000)+" min</small></div></div>"}).join(""):'<p class="muted">Aucun évènement prévu ici pour l\'instant.</p>')+"</div>"}

/* ---------------- 4. Interface en jeu ---------------- */
{const st=document.createElement("style");st.textContent=`
#evC{display:none!important}
#v12ev{position:fixed;left:50%;top:94px;transform:translateX(-50%);z-index:30;padding:5px 14px;border-radius:10px;background:linear-gradient(180deg,#2a1e08e6,#1a1206e6);border:1px solid #e9c46f99;color:#fbe7a6;font:600 13px "DT Alegreya",system-ui;pointer-events:none;box-shadow:0 4px 14px #0008;white-space:nowrap}
#v12ev b{font-family:"DT Cinzel",Georgia,serif;letter-spacing:.04em}
body.cine #v12ev,body:has(#gm.on) #v12ev{display:none!important}
#v12wx{position:absolute;top:30px;right:calc(min(240px,32%) + 16px);font:700 12px "DT Alegreya",system-ui;color:#fff;text-shadow:0 1px 3px #000,0 0 6px #000a;pointer-events:none;white-space:nowrap;text-align:right}
body.cine #v12wx{visibility:hidden}
#hTeam .pm .g{position:relative;height:13px!important;margin-top:2px}
#hTeam .pm .g em{position:absolute;inset:0;font:800 9.5px/13px "DT Alegreya",system-ui;font-style:normal;color:#fff;text-align:center;text-shadow:0 1px 2px #000,0 0 3px #000;letter-spacing:.02em}
#hTeam{min-width:290px;box-sizing:border-box}#hTeam .pm{grid-template-columns:minmax(40px,78px) 1fr 1fr!important;min-width:270px;gap:2px 6px}#hTeam .pm span{color:#fff!important;font:800 12px "DT Alegreya",system-ui;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;text-shadow:0 1px 2px #000;visibility:visible!important;opacity:1!important}
#hotbar button{position:relative}
#hotbar .hn{position:absolute;left:calc(100% + 6px);top:50%;transform:translateY(-50%);padding:2px 8px;border-radius:6px;background:#0a1230c8;border:1px solid #e9c46f44;color:#f1ece0;font:700 11.5px "DT Alegreya",system-ui;white-space:nowrap;pointer-events:none}
#qside{pointer-events:auto}
#qside .qs .loc{display:block;margin-top:2px;font-size:11.5px;color:#bcd2ff}
#qside .qs.trk{box-shadow:inset 3px 0 0 #e9c46f}
#qside .qmore{display:block;width:100%;margin-top:4px;padding:5px;border:1px solid #e9c46f55;border-radius:8px;background:#0a1230b0;color:#fbe7a6;font:700 12px "DT Alegreya",system-ui;cursor:pointer}
#qside .qmore:hover{background:#1a2550d0}
/* menu Échap : contenus */
.gm .v12id{display:flex;align-items:center;gap:14px;margin-bottom:12px}
.gm .v12id .port,.gm .v12id svg{width:64px;height:64px;flex:none}
.gm .v12id .gmname{margin:0}
.gm .v12id small{display:block;color:#c9d6f2}
.gm .v12id .sp{flex:1}
.gm .v12xp{height:6px;background:#0a1230;box-shadow:inset 0 0 0 1px #e9c46f55;margin-top:6px;width:220px}.gm .v12xp i{display:block;height:100%;background:linear-gradient(90deg,#8d6a2b,#e9c46f)}
.gm h3.v12h{font-family:"DT Cinzel",Georgia,serif;letter-spacing:.2em;font-size:14px;color:#e9c46f;display:flex;align-items:center;gap:10px;margin:22px 0 10px;text-transform:uppercase}
.gm h3.v12h:after{content:"";flex:1;height:1px;background:linear-gradient(90deg,#e9c46f88,transparent)}
.gm .v12team{display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:10px}
.gm .v12mem{display:flex;gap:10px;padding:10px;background:linear-gradient(180deg,#1a2550cc,#0c1430cc);box-shadow:inset 0 0 0 1px #e9c46f40;clip-path:polygon(8px 0,100% 0,100% calc(100% - 8px),calc(100% - 8px) 100%,0 100%,0 8px)}
.gm .v12mem .port,.gm .v12mem svg{width:46px;height:46px;flex:none}
.gm .v12mem>div{flex:1;min-width:0}.gm .v12mem b{font-family:"DT Cinzel",Georgia,serif}.gm .v12mem small{display:block;color:#aab6d3;font-size:12px}
.gm .v12bar{position:relative;height:14px;margin-top:4px;background:#070c20;box-shadow:inset 0 0 0 1px #ffffff22}.gm .v12bar i{display:block;height:100%;background:linear-gradient(90deg,#c0303a,#ff6a5a)}.gm .v12bar.m i{background:linear-gradient(90deg,#2a5ad8,#5ab0ff)}
.gm .v12bar em{position:absolute;inset:0;font:800 10.5px/14px "DT Alegreya",system-ui;font-style:normal;text-align:center;color:#fff;text-shadow:0 1px 2px #000}
.gm .v12items{display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:8px}
.gm .v12it{display:flex;align-items:center;gap:9px;padding:8px 10px;background:#0c1430b0;box-shadow:inset 0 0 0 1px #e9c46f30}
.gm .v12it i{font-size:22px;font-style:normal}.gm .v12it div{flex:1;min-width:0}.gm .v12it small{display:block;color:#aab6d3;font-size:11.5px}
.gm .v12it button,.gm .v12btn{font-family:"DT Cinzel",Georgia,serif;font-weight:700;font-size:12px;letter-spacing:.05em;padding:6px 12px;border:1px solid #e9c46f77;background:linear-gradient(180deg,#1f2c5c,#101a3c);color:#fbe7a6;cursor:pointer;clip-path:polygon(6px 0,100% 0,100% calc(100% - 6px),calc(100% - 6px) 100%,0 100%,0 6px)}
.gm .v12it button:disabled,.gm .v12btn:disabled{opacity:.45;cursor:default}
.gm .v12btn.gold{background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f);color:#241606;border:0;box-shadow:inset 0 -3px 0 #8d6a2b}
.gm .v12bag{display:flex;flex-wrap:wrap;gap:6px;align-items:center}.gm .v12bag span{padding:5px 9px;background:#0c1430b0;box-shadow:inset 0 0 0 1px #e9c46f30;font-weight:700}
.gm .v12tabs{display:flex;gap:6px;margin:-4px 0 14px}.gm .v12tabs button{font-family:"DT Cinzel",Georgia,serif;font-weight:700;letter-spacing:.08em;text-transform:uppercase;font-size:12.5px;padding:8px 16px;border:1px solid #e9c46f55;background:linear-gradient(180deg,#1a2550,#0c1430);color:#ddd8c8;cursor:pointer;clip-path:polygon(7px 0,100% 0,100% calc(100% - 7px),calc(100% - 7px) 100%,0 100%,0 7px)}
.gm .v12tabs button.on{background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f);color:#241606;border-color:transparent}
.gm .v12q{padding:10px 12px;margin-bottom:8px;background:linear-gradient(180deg,#1a2550b0,#0c1430b0);box-shadow:inset 0 0 0 1px #e9c46f33;display:flex;gap:12px;align-items:center}
.gm .v12q.main{box-shadow:inset 0 0 0 1px #e9c46f88,inset 3px 0 0 #e9c46f}.gm .v12q.trk{background:linear-gradient(90deg,#e9c46f26,#0c1430b0)}
.gm .v12q>div{flex:1}.gm .v12q b{font-family:"DT Cinzel",Georgia,serif}.gm .v12q small{display:block;color:#aab6d3}.gm .v12q .loc{color:#bcd2ff}
.gm .v12save{display:flex;align-items:center;gap:16px;flex-wrap:wrap;padding:16px;background:linear-gradient(180deg,#1a2550b0,#0c1430b0);box-shadow:inset 0 0 0 1px #e9c46f55;margin-bottom:12px}
.gm .v12save .ok{color:#a9e8c2;font-weight:700}
.gm .v12f{margin:6px 0 12px}.gm .v12f select{padding:6px 10px;background:#0c1430;color:#fbe7a6;border:1px solid #e9c46f77;font:700 14px "DT Alegreya",system-ui}
.gm .v12evr{display:flex;align-items:center;gap:12px;padding:9px 12px;margin-bottom:6px;background:#0c1430b0;box-shadow:inset 0 0 0 1px #e9c46f30}
.gm .v12evr.on{box-shadow:inset 0 0 0 1px #e9c46faa,inset 3px 0 0 #e9c46f;background:linear-gradient(90deg,#e9c46f22,#0c1430b0)}
.gm .v12evr .t{width:74px;font-family:"DT Cinzel",Georgia,serif;font-weight:700;color:#fbe7a6}.gm .v12evr .i{font-size:22px}.gm .v12evr small{display:block;color:#aab6d3}
.idesc{margin-top:12px;padding:10px 14px;background:#ffffff0a;border:1px solid #ffffff18;border-radius:10px;font-size:14px}.idesc p{margin:4px 0}
.gmside button i{width:24px;text-align:center;flex:none;display:inline-block}
.gmside .res,.gmside button[data-g="quit"]{justify-content:center!important;text-align:center}
.gmside .res i,.gmside button[data-g="quit"] i{width:auto;margin-right:8px}
`;document.head.appendChild(st)}

function v12team(){const h=$("hTeam");if(!h||!P)return;h.innerHTML=P.team.map(t=>{const H=mhp(t.id),M=mmp(t.id);return'<div class="pm"><span>'+esc(tName(t.id))+'</span><div class="g"><i style="width:'+Math.max(0,t.hp/H*100)+'%"></i><em>PV '+t.hp+" / "+H+'</em></div><div class="g m"><i style="width:'+Math.max(0,t.mp/M*100)+'%"></i><em>PM '+t.mp+" / "+M+"</em></div></div>"}).join("")}
function v12qList(){const act=actives(),main=act.find(id=>Q[id].main),side=act.filter(id=>!Q[id].main),nm=nextMain(),L=[];
  if(main)L.push({id:main,main:1,t:"Ch. "+Q[main].ch+" · "+Q[main].t,p:stepText(main),pos:stepPos(main)});
  else if(nm){const n=npcBy(Q[nm].g);L.push({id:nm,main:1,t:Q[nm].t,p:"Parle à "+n.n+" (« ! » doré)",pos:[n.x,n.z]})}
  else L.push({id:null,main:1,t:"Histoire terminée",p:"Tu es mage de rang S !"});
  side.forEach(id=>L.push({id,t:Q[id].t,p:stepText(id),pos:stepPos(id)}));
  if(P.trk&&!L.some(q=>q.id===P.trk))P.trk=null;
  if(P.trk)L.sort((a,b)=>(b.id===P.trk)-(a.id===P.trk));return L}
function v12q(){const box=$("qside");if(!box||!P)return;const L=v12qList(),max=OPT.qmax||3,all=P.qall||L.length<=max,show=all?L:L.slice(0,max);
  box.innerHTML=show.map(q=>{const d=q.pos?v12dist(q.pos):null;return'<div class="qs'+(q.main?" main":"")+(q.id&&q.id===P.trk?" trk":"")+'"><h5>'+(q.id&&q.id===P.trk?"📍 Quête suivie":q.main?"Quête principale":"Quête secondaire")+"</h5><b>"+esc(q.t)+"</b><p>"+esc(q.p)+"</p>"+(q.pos?'<span class="loc">📍 '+esc(v12place(q.pos))+(d!=null&&d>=0?" · "+v12m(d):d<0?" · autre région":"")+"</span>":"")+"</div>"}).join("")+
    (L.length>max?'<button class="qmore" id="v12qm">'+(P.qall?"− Réduire la liste":"+ "+(L.length-max)+" autre"+(L.length-max>1?"s":"")+" quête"+(L.length-max>1?"s":""))+"</button>":"");
  const b=$("v12qm");if(b)b.onclick=e=>{e.stopPropagation();P.qall=!P.qall;click();v12q()};box.classList.toggle("hid",!!P.hideQ)}
{const _h=hud;hud=function(){const r=_h.apply(this,arguments);try{v12team();v12q()}catch(e){}return r}}
setInterval(()=>{if(!P||!built||!$("vPlay").classList.contains("on"))return;try{v12q()}catch(e){}
  let w=$("v12wx");if(!w){const c=$("clock");if(!c)return;w=document.createElement("div");w.id="v12wx";c.parentNode.appendChild(w)}
  const c=$("clock");w.style.display=c&&getComputedStyle(c).display==="none"?"none":"";const n=INSIDE?"À l'abri":WX.name||"",l=n.toLowerCase(),ic=INSIDE?"🏠":/orage/.test(l)?"⛈️":/neige|blizzard/.test(l)?"🌨️":/pluie|averse|bruine/.test(l)?"🌧️":/brume|brouillard/.test(l)?"🌫️":/tempête|vent/.test(l)?"🌬️":/nuage|couvert/.test(l)?"☁️":(P.time<.23||P.time>.79)?"🌙":"☀️";w.textContent=ic+" "+n;
  const hb=$("hotbar");if(hb)hb.querySelectorAll("[data-s]").forEach(b=>{const k=P.hot&&P.hot[+b.dataset.s],nm=k&&ITEMS[k]?ITEMS[k].n:"vide";let s=b.querySelector(".hn");if(!s){s=document.createElement("span");s.className="hn";b.appendChild(s)}if(s.textContent!==nm)s.textContent=nm;b.title=nm})},1000);

/* ---------------- 5. Menu Échap ---------------- */
GMC.length=0;GMC.push(["accueil","🏠","Aventure"],["save","💾","Sauvegarde"],["quetes","📜","Quêtes"],["events","📅","Évènements"],["carte","🗺️","Carte"],["ach","🏆","Succès"],["titre","🎖️","Titres"],["talents","🌟","Talents"],["liens","💞","Relations"],["compte","👤","Compte"],["classement","🏅","Classement"],["amis","🤝","Amis"],["param","⚙️","Réglages"],["quit","🚪","Quitter"]);
const V12HID={inv:"Inventaire",montures:"Inventaire",forge:"Inventaire"};
function v12open(cat,anchor){if(!P||BT||D)return;V12.force=cat;gameMenu();if(anchor)setTimeout(()=>{const a=$(anchor);if(a)a.scrollIntoView({block:"start"})},30)}
{const _gm=gameMenu;gameMenu=function(){if(!P||BT||D)return;const was=$("gm")&&$("gm").classList.contains("on");if(!was||V12.force){gmCat=V12.force||(OPT.autosave==0?"save":"accueil")}V12.force=null;return _gm.apply(this,arguments)}}
teamPanel=function(){v12open("accueil","v12teamA")};journal=function(){v12open("quetes")};invPanel=function(){v12open("inv")};
// fermer un sous-menu ramène au menu Échap
document.addEventListener("click",e=>{if(e.target&&e.target.closest&&e.target.closest("#panel [data-x]"))V12.userClose=true},true);
document.addEventListener("keydown",e=>{if(e.key==="Escape"&&$("panel")&&$("panel").classList.contains("on"))V12.userClose=true},true);
{const _cp=closePanel;closePanel=function(){const pn=$("panel"),was=pn&&pn.classList.contains("on"),gmOn=$("gm")&&$("gm").classList.contains("on");
  if(!was&&gmOn){V12.ret=null;V12.userClose=false;return closeGm()}const r=_cp.apply(this,arguments);V12.shop=null;
  const back=V12.ret,uc=V12.userClose;V12.userClose=false;if(was&&back){V12.ret=null;if(uc)setTimeout(()=>{if(!panel&&!D&&!BT)v12open(back)},0)}return r}}
{const _cs=closeSty;closeSty=function(){const r=_cs.apply(this,arguments);if(V12.ret){const c=V12.ret;V12.ret=null;setTimeout(()=>{if(!STY&&!D&&!BT)v12open(c)},60)}return r}}
// Échap ferme le Social au lieu d'ouvrir le menu derrière
document.addEventListener("keydown",e=>{if(e.key!=="Escape")return;const h=$("socHub");if(h&&h.classList.contains("on")){e.stopImmediatePropagation();e.preventDefault();closeSoc()}},true);
// sauvegarde : heure de la dernière sauvegarde
{const _s=save;save=function(){const r=_s.apply(this,arguments);if(P)V12.svT=Date.now();return r}}

function v12canUse(k){const it=ITEMS[k];if(!it||!(P.items[k]>0))return[false,""];
  if(it.cat){const full=P.food>=99&&P.water>=99&&!(it.hp&&P.team.some(t=>t.hp<mhp(t.id)))&&!(it.mp&&P.team.some(t=>t.mp<mmp(t.id)));return full?[false,"Tu n'as ni faim ni soif"]:[true,""]}
  if(k==="potion"||k==="hipot")return P.team.some(t=>t.hp<mhp(t.id))?[true,""]:[false,"PV déjà au maximum"];
  if(k==="ether"||k==="hiether")return P.team.some(t=>t.mp<mmp(t.id))?[true,""]:[false,"PM déjà au maximum"];
  return[false,"Seulement en combat"]}
function v12home(){const hh=v12hm(P.time),dn=Object.keys(Q).filter(done).length,loc=INSIDE?"Intérieur":RN(region(pl.x,pl.z)),cl=(CLS[P.cls]||{}).n||"Mage",el=(E[P.elem]||{}).name||"";
  let h='<div class="v12id">'+portrait("hero")+'<div><div class="gmname">'+esc(P.name)+(P.title?' <small style="display:inline">« '+esc(P.title)+" »</small>":"")+'</div><small>'+esc(cl)+(el?" · magie "+esc(el.toLowerCase()):"")+" · niveau "+P.lvl+(P.lvl>=50?" (max)":"")+'</small><div class="v12xp"><i style="width:'+(P.lvl>=50?100:Math.min(100,P.xp/needXP()*100))+'%"></i></div><small>XP '+fmt(P.xp)+" / "+fmt(needXP())+'</small></div><span class="sp"></span><button class="v12btn" id="v12look">👘 Apparence</button></div>'+
    '<div class="gmstats">'+[["Joyaux",fmt(P.jw)],["Quêtes",dn+" / "+Object.keys(Q).length],["Lacrimas",P.lac.length+" / "+LAC.length],["Succès",P.ach.length+" / "+ACH.length],["Lieu",loc],["Météo",INSIDE?"À l'abri":WX.name],["Heure",hh],["Saison",(typeof SEAS!=="undefined"?SEAS[seasNow()]+" · jour "+seasDay()+"/7":"—")]].map(s=>"<div><small>"+s[0]+"</small><b>"+esc(String(s[1]))+"</b></div>").join("")+"</div>"+
    '<div class="gmbars"><label>🍖 Faim <span class="g"><i style="width:'+P.food+'%"></i></span></label><label>💧 Soif <span class="g w"><i style="width:'+P.water+'%"></i></span></label></div>';
  h+='<h3 class="v12h" id="v12teamA">Équipe</h3><div class="v12team">'+P.team.map(t=>{const g=gearOf(t.id),H=mhp(t.id),M=mmp(t.id);return'<div class="v12mem">'+portrait(t.id)+"<div><b>"+esc(tName(t.id))+"</b><small>"+(t.id==="hero"?esc(cl):esc(TEAM[t.id].role))+'</small><div class="v12bar"><i style="width:'+t.hp/H*100+'%"></i><em>PV '+t.hp+" / "+H+'</em></div><div class="v12bar m"><i style="width:'+t.mp/M*100+'%"></i><em>PM '+t.mp+" / "+M+"</em></div><small>Att. "+stat(t.id,"atk")+" · Mag. "+stat(t.id,"mag")+" · Déf. "+stat(t.id,"def")+"</small><small>"+(g.a?esc(GEAR[g.a-1].arme):"Pas d'arme")+" · "+(g.t?esc(GEAR[g.t-1].tenue):"Pas de tenue")+"</small></div></div>"}).join("")+"</div>";
  const ks=Object.keys(P.items).filter(k=>P.items[k]>0&&ITEMS[k]&&k!=="plume");
  h+='<h3 class="v12h">Utiliser un objet</h3>'+(ks.length?'<div class="v12items">'+ks.map(k=>{const[ok,why]=v12canUse(k);return'<div class="v12it"><i>'+(ICON[k]||"📦")+"</i><div><b>"+esc(ITEMS[k].n)+" ×"+P.items[k]+"</b><small>"+esc(ok?ITEMS[k].d:why)+'</small></div><button data-v12use="'+k+'"'+(ok?"":" disabled")+">Utiliser</button></div>"}).join("")+"</div>":'<p class="muted">Ton sac est vide. Les épiceries vendent à manger, à boire et des potions.</p>');
  h+='<h3 class="v12h">Formation</h3>'+formHTML();
  const bag=Object.keys(P.items).filter(k=>P.items[k]>0&&ITEMS[k]).slice(0,10);
  h+='<h3 class="v12h">Sac</h3><div class="v12bag">'+bag.map(k=>"<span>"+(ICON[k]||"📦")+" "+P.items[k]+"</span>").join("")+'<button class="v12btn" id="v12inv">🎒 Ouvrir l\'inventaire ('+keyName(BIND.inventaire)+")</button></div>";
  return h}
function v12quests(){const L=v12qList(),dn=Object.keys(Q).filter(done);
  let h='<p class="muted">Clique sur « Suivre » pour garder une quête en haut de la liste à droite de l\'écran. ★ dorée sur la carte : quête principale · ★ argentées : secondaires.</p>'+
    L.map(q=>{const d=q.pos?v12dist(q.pos):null,tr=q.id&&q.id===P.trk;return'<div class="v12q'+(q.main?" main":"")+(tr?" trk":"")+'"><div><small>'+(q.main?"Quête principale":"Quête secondaire")+(q.id&&Q[q.id]&&Q[q.id].rl?" · niveau conseillé "+Q[q.id].rl:"")+"</small><b>"+esc(q.t)+"</b><small>"+esc(q.p)+"</small>"+(q.pos?'<small class="loc">📍 '+esc(v12place(q.pos))+(d!=null&&d>=0?" · à "+v12m(d):d<0?" · dans une autre région":"")+"</small>":"")+"</div>"+(q.id?'<button class="v12btn'+(tr?" gold":"")+'" data-v12trk="'+q.id+'">'+(tr?"✓ Suivie":"📍 Suivre")+"</button>":"")+"</div>"}).join("")+
    '<p class="muted">Quêtes terminées : '+dn.length+" / "+Object.keys(Q).length+" · Éclats de lacrima : "+P.shards.length+" / "+SHARDS.length+" · Coffres : "+P.chests.length+" / "+CHESTS.length+"</p>";
  h+='<h3 class="v12h">Missions de la guilde</h3><p class="muted">Des petites missions qui changent chaque jour, à accepter et rendre ici.</p><div id="misP">'+misHTML()+"</div>";return h}
function v12save(){const t=V12.svT?new Date(V12.svT):null,ac=typeof ACC!=="undefined"&&ACC.s;
  return'<div class="v12save"><button class="v12btn gold" id="v12sv" style="font-size:15px;padding:12px 22px">💾 Sauvegarder maintenant</button><div><b id="v12svm" class="'+(t?"ok":"")+'">'+(t?"✔ Dernière sauvegarde à "+v12clock(V12.svT):"Pas encore sauvegardé pendant cette session")+'</b><small style="display:block;color:#aab6d3">'+(ac?"Ta partie est aussi envoyée sur ton compte (sauvegarde en ligne).":"Sauvegarde sur cet ordinateur.")+"</small></div></div>"+
    '<div class="mlist"><div class="mcard"><div class="tx"><b>Sauvegarde automatique</b><small>En plus des sauvegardes aux auberges et aux quêtes</small></div><select id="v12as" style="padding:6px 10px;background:#0c1430;color:#fbe7a6;border:1px solid #e9c46f77;font:700 14px \'DT Alegreya\',system-ui">'+[[0,"Désactivée"],[1,"Toutes les minutes"],[3,"Toutes les 3 minutes"],[5,"Toutes les 5 minutes"]].map(o=>'<option value="'+o[0]+'"'+(+OPT.autosave===o[0]?" selected":"")+">"+o[1]+"</option>").join("")+"</select></div>"+
    '<div class="mcard"><div class="tx"><b>Exporter la sauvegarde</b><small>Télécharge un fichier pour garder ta partie ou la mettre sur un autre PC</small></div><button data-tool="exp">Exporter</button></div>'+
    '<div class="mcard"><div class="tx"><b>Importer une sauvegarde</b><small>Remplace la partie actuelle par un fichier exporté (le jeu redémarre)</small></div><button data-tool="imp">Importer</button></div></div>'}
function v12bind(m){const main=m.querySelector(".gmmain");
  m.querySelectorAll(".gmside [data-g]").forEach(b=>b.onclick=()=>{const g=b.dataset.g;click();
    if(g==="close")return closeGm();if(g==="quit"){save();closeGm();exitFs();show("vTitle");return}if(g==="param")return settings();
    if(g==="carte"){V12.ret=gmCat;closeGm();return mapPanel()}
    if(g==="amis"&&typeof openSoc==="function"&&typeof ACC!=="undefined"&&ACC.s){closeGm();return openSoc("amis")}
    gmCat=g;rGm()});
  if(!main)return;const q=s=>main.querySelectorAll(s);
  q("[data-v12use]").forEach(b=>b.onclick=()=>{click();useItem(b.dataset.v12use);rGm()});
  const lk=$("v12look");if(lk)lk.onclick=()=>{click();V12.ret="accueil";closeGm();styleEditor("menu")};
  const iv=$("v12inv");if(iv)iv.onclick=()=>{click();gmCat="inv";rGm()};
  q("[data-form]").forEach(b=>b.onclick=()=>{click();const[op,id]=b.dataset.form.split(":");doForm(op,id);rGm()});
  q("[data-v12trk]").forEach(b=>b.onclick=()=>{click();const id=b.dataset.v12trk;P.trk=P.trk===id?null:id;save();hud();rGm()});
  q("[data-v12tab]").forEach(b=>b.onclick=()=>{click();gmCat=b.dataset.v12tab;rGm()});
  const sv=$("v12sv");if(sv)sv.onclick=()=>{save();try{if(typeof accUpload==="function")accUpload(true)}catch(e){}sfx.gem&&sfx.gem();const ms=$("v12svm");if(ms){ms.className="ok";ms.textContent="✔ Partie sauvegardée à "+v12clock(Date.now())}toast("💾 Partie sauvegardée","gold")};
  const as=$("v12as");if(as)as.onchange=()=>{OPT.autosave=+as.value;saveOpt();toast("Sauvegarde automatique : "+as.options[as.selectedIndex].text)};
  q("[data-tool]").forEach(b=>b.onclick=()=>{click();const k=b.dataset.tool;
    if(k==="exp"){save();const bl=new Blob([JSON.stringify(store.get("ft4-save"))],{type:"application/json"}),a=document.createElement("a");a.href=URL.createObjectURL(bl);a.download="Drakaina-Tail-sauvegarde-"+(P.name||"heros")+".json";a.click();toast("Sauvegarde exportée")}
    if(k==="imp"){const i=document.createElement("input");i.type="file";i.accept=".json,application/json";i.onchange=()=>{const f=i.files[0];if(!f)return;f.text().then(s=>{try{const d=JSON.parse(s);if(!d||!d.team)throw 0;store.set("ft4-save",d);toast("Sauvegarde importée : le jeu redémarre…","gold");setTimeout(()=>location.reload(),1200)}catch(e){toast("Ce fichier n'est pas une sauvegarde valide.")}})};i.click()}});
  const ef=$("v12evf");if(ef)ef.onchange=()=>{V12.evF=ef.value;rGm()}}
{const _r=rGm;rGm=function(){const r=_r.apply(this,arguments);const m=$("gm"),main=m&&m.querySelector(".gmmain");if(!main)return r;
  const h2=main.querySelector("h2");if(h2&&V12HID[gmCat])h2.textContent=V12HID[gmCat];
  if(gmCat==="accueil")main.innerHTML="<h2>Aventure</h2>"+v12home();
  else if(gmCat==="quetes"){main.insertAdjacentHTML("beforeend",v12quests());try{bindMis()}catch(e){}}
  else if(gmCat==="save")main.insertAdjacentHTML("beforeend",v12save());
  else if(gmCat==="events")main.insertAdjacentHTML("beforeend",v12evHTML());
  else if(gmCat==="liens"){main.querySelectorAll("h4").forEach(e=>{if(/Déplacements/.test(e.textContent)){const n=e.nextElementSibling;if(n&&n.tagName==="P")n.remove();e.remove()}})}
  else if(gmCat==="amis"&&!(typeof ACC!=="undefined"&&ACC.s))main.insertAdjacentHTML("beforeend",'<p class="muted">Connecte-toi à ton compte pour retrouver tes amis.</p>');
  if(V12HID[gmCat])main.querySelector("h2").insertAdjacentHTML("afterend",'<div class="v12tabs">'+[["inv","🎒 Objets"],["montures","🐎 Montures"],["forge","🔨 Artisanat"]].map(t=>'<button data-v12tab="'+t[0]+'" class="'+(gmCat===t[0]?"on":"")+'">'+t[1]+"</button>").join("")+"</div>");
  if(gmCat==="forge"){main.querySelectorAll("button[data-forge]").forEach(b=>{if(b.textContent==="Forger")b.textContent="Fabriquer"});const p=main.querySelector(".v12tabs");if(p)p.insertAdjacentHTML("afterend",'<p class="muted">Fabrique de meilleures armes et tenues pour ton équipe avec des Joyaux et les matériaux laissés par les monstres. Possible dans toutes les villes.</p>');main.innerHTML=main.innerHTML.replace("Rends-toi dans une ville ou une guilde pour utiliser une forge.","Rends-toi dans une ville ou une guilde pour fabriquer de l'équipement.");main.querySelectorAll("button[data-forge]").forEach(b=>b.onclick=()=>{click();const[id,sl]=b.dataset.forge.split(":");doForge(id,sl);rGm()})}
  if(gmCat==="inv")bindInv(m,rGm);
  v12bind(m);return r}}

/* ---------------- 6. Talents : choix qui comptent ---------------- */
// 1 point tous les 2 niveaux (24 au niveau 50) pour 50 rangs : impossible de tout monter, et chaque talent est plafonné
talP=()=>{const t=(P&&P.tal)||{},spent=Object.values(t).reduce((a,b)=>a+b,0);return Math.max(0,Math.floor(((P?P.lvl:1)-1)/2)-spent)};
setInterval(()=>{if(!P||P.talOK)return;P.tal=P.tal||{};const spent=Object.values(P.tal).reduce((x,y)=>x+y,0);if(spent>Math.floor((P.lvl-1)/2)){P.tal={};toast("🌟 Nouveau système de talents : tes points t'ont été rendus, choisis-les à nouveau (menu Échap › Talents)","gold")}P.talOK=1},3000);
talHTML=function(){const t=P.tal||(P.tal={}),pts=talP(),tot=Math.floor((P.lvl-1)/2),cur={f:(t.f||0)*4+" % d'attaque",a:(t.a||0)*4+" % de magie et de PM",g:(t.g||0)*3+" % de défense et de PV",v:(t.v||0)*3+" % de vitesse",l:(t.l||0)*2+" % à toute l'équipe"};
  return'<p>Points disponibles : <b>'+pts+"</b> sur "+tot+' <span class="muted">· tu gagnes 1 point tous les 2 niveaux (24 au niveau maximum 50) · chaque talent monte jusqu\'à 10 rangs</span></p><p class="muted">Tu ne pourras pas tout monter : choisis ce qui va avec ta façon de jouer. La réinitialisation est gratuite.</p><div class="tal">'+
    TAL.map(([k,n,d])=>{const r=t[k]||0;return"<div><h4>"+n+"</h4><small>"+d+'</small><p class="pips">'+"★".repeat(r)+"☆".repeat(10-r)+"</p><small>Actuel : +"+cur[k]+"</small>"+(r>=10?"<small><b>Rang maximum</b></small>":'<button class="pbtn" data-tal="'+k+'"'+(pts<1?" disabled":"")+">+1 rang</button>")+"</div>"}).join("")+
    '</div><p><button class="pbtn" data-tal="reset">Réinitialiser (gratuit)</button></p>'};

/* ---------------- 7. Vendre aux marchands ---------------- */
const v12price=k=>Math.max(1,Math.floor((ITEMS[k].p||20)*.4));
{const _sh=shop;shop=function(n,msg){V12.shop=n;return _sh.apply(this,arguments)}}
{const _op=openPanel;openPanel=function(h){const r=_op.apply(this,arguments);const n=V12.shop,pb=$("pbox");if(n&&pb&&pb.querySelector("[data-b]")&&!pb.querySelector("#v12sell")){const row=pb.querySelector(".prow");if(row)row.insertAdjacentHTML("afterbegin",'<button class="cta" id="v12sell">💰 Vendre des objets</button>');const b=$("v12sell");if(b)b.onclick=()=>{click();v12sell(n)}}return r}}
function v12sell(n,msg){const ks=Object.keys(P.items).filter(k=>P.items[k]>0&&ITEMS[k]&&ITEMS[k].p);V12.shop=null;
  openPanel("<h3>"+esc(n.n)+" · vendre</h3><p class=\"muted\">"+esc(msg||"Je te rachète tes objets à 40 % de leur prix.")+" · Tu as <b>"+fmt(P.jw)+" Joyaux</b></p>"+(ks.length?'<div class="slist">'+ks.map(k=>'<div class="srowb"><i>'+(ICON[k]||"")+"</i><div><b>"+esc(ITEMS[k].n)+"</b><small>tu en as "+P.items[k]+'</small></div><span class="pr">'+v12price(k)+' J</span><button class="ghost" data-sl="'+k+'" data-q="1">Vendre ×1</button>'+(P.items[k]>=5?'<button class="ghost" data-sl="'+k+'" data-q="5">×5</button>':"")+"</div>").join("")+"</div>":'<p class="muted">Tu n\'as rien à vendre.</p>')+'<div class="prow"><button class="ghost" id="v12buy">◂ Acheter</button><button class="ghost" data-x>Au revoir</button></div>');
  $("pbox").querySelectorAll("[data-sl]").forEach(b=>b.onclick=()=>{const k=b.dataset.sl,q=Math.min(+b.dataset.q,P.items[k]||0);if(q<1)return;P.items[k]-=q;P.jw+=v12price(k)*q;beep(760,.07);P.hot=P.hot||[];hud();save();v12sell(n,q+" × "+ITEMS[k].n+" vendu"+(q>1?"s":"")+" pour "+v12price(k)*q+" Joyaux")});
  $("v12buy").onclick=()=>{click();shop(n)}}

/* ---------------- 8. Montures : touche X inchangée, accès depuis l'inventaire ---------------- */
/* ---------------- 9. Réglages : la page ne remonte plus en haut ---------------- */
{const _rs=rSet;rSet=function(){const sc=document.querySelector("#setv .sfull section"),y=sc?sc.scrollTop:0,t=setTab;const r=_rs.apply(this,arguments);if(t===setTab){const s2=document.querySelector("#setv .sfull section");if(s2)s2.scrollTop=y}return r}}
