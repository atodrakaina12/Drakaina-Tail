/* =====================================================================
   v11.js : V1.1, montures, tableau des scores, ALT pour la souris,
   fiche des joueurs (E), dômes invisibles
   ===================================================================== */

/* ---------- ALT : libérer la souris ---------- */
let ALTFREE=false;
document.addEventListener("keydown",e=>{if(e.key!=="Alt")return;e.preventDefault();if(!ALTFREE&&locked()){ALTFREE=true;unlock()}},true);
document.addEventListener("keyup",e=>{if(e.key!=="Alt")return;e.preventDefault();if(ALTFREE){ALTFREE=false;if(P&&built&&$("vPlay").classList.contains("on")&&!busy())tryLock()}},true);
window.addEventListener("blur",()=>{ALTFREE=false});
{const _tl=tryLock;tryLock=function(){if(ALTFREE)return;return _tl.apply(this,arguments)}}

/* ---------- MONTURES ---------- */
const MOUNTS={
  cheval:{n:"Cheval de Magnélia",sp:1.75,k:"cheval",c:["#8a5a3a","#3a2418","#f2e6d0"],d:"Ton fidèle compagnon depuis le début de l'aventure."},
  loup:{n:"Loup des neiges",sp:1.9,k:"loup",c:["#eef3f8","#9aa8b8","#5a6a7a"],price:18000,shop:"givrelune",d:"Rapide et infatigable dans le froid."},
  chameau:{n:"Chameau d'Ardéa",sp:1.85,k:"chameau",c:["#c8a060","#8a6a3a","#e8d8b0"],price:15000,shop:"sablor",d:"Le roi du désert, il ne craint pas la chaleur."},
  lezard:{n:"Salamandre de lave",sp:2,k:"lezard",c:["#3a2222","#ff6a2a","#ffb04a"],price:32000,shop:"forgerons",d:"Née dans le volcan de l'Île Brasier."},
  licorne:{n:"Licorne céleste",sp:2.15,k:"cheval",c:["#f8f4ff","#c08aff","#ffffff"],horn:1,price:60000,shop:"portcorail",d:"Une monture légendaire, rapide comme le vent."},
  griffon:{n:"Griffon des Abysses",sp:2.3,k:"griffon",c:["#c89a4a","#f4ecd8","#5a3a1a"],d:"Récompense : toucher le Cœur de Cristal des Abysses."},
  destrier:{n:"Destrier des Grands Jeux",sp:2.2,k:"cheval",c:["#1a1a22","#ffd86b","#3a3a4a"],d:"Récompense : remporter les Grands Jeux Magiques."}};
function mountsInit(){if(!P)return;if(!P.mounts)P.mounts=["cheval"];if(!P.mount)P.mount="cheval";
  if(P.abyss&&P.abyss.coeur&&!P.mounts.includes("griffon")){P.mounts.push("griffon");toast("🦅 Nouvelle monture : Griffon des Abysses !","gold")}
  try{if(typeof done==="function"&&Q.g1&&done("g1")&&!P.mounts.includes("destrier")){P.mounts.push("destrier");toast("🐎 Nouvelle monture : Destrier des Grands Jeux !","gold")}}catch(e){}}
const MMESH={};
function mountParts(id){if(MMESH[id])return MMESH[id];const M=MOUNTS[id],[c1,c2,c3]=M.c,k=M.k,g=new Geo(),L=new Geo();let hip=1.05,fz=-.62,bz=.62,lx=.24,seat=1.45,legL=1.0;
  if(k==="cheval"){box(g,T({y:.95,z:0}),.56,.6,1.55,c1);box(g,T({y:1.25,z:-.85,rx:-.75}),.32,.75,.34,c1);box(g,T({y:1.68,z:-1.25,rx:.35}),.26,.26,.56,c1);box(g,T({y:1.62,z:-1.5,rx:.35}),.2,.2,.14,c2);
    for(const s of[-1,1])box(g,T({x:s*.08,y:1.9,z:-1.06}),.05,.14,.05,c1);for(let i=0;i<6;i++)box(g,T({y:1.38+i*.08,z:-.75-i*.09,rx:-.75}),.08,.2,.12,c2);
    cyl(g,T({y:1.2,z:.75,rx:.9}),.07,.03,.8,6,c2);box(g,T({y:1.52,z:.05}),.6,.08,.6,"#7a1a2a");box(g,T({y:1.48,z:.05}),.64,.06,.68,"#c9a24a");
    if(M.horn)cyl(g,T({y:1.86,z:-1.42,rx:-.9,w:-1.2}),.05,0,.45,6,"#ffd86b")}
  else if(k==="loup"){hip=.85;seat=1.22;legL=.82;fz=-.55;bz=.55;box(g,T({y:.78,z:0}),.5,.5,1.35,c1);sph(g,T({y:1.12,z:-.82,sz:1.1}),.3,c1,8,5);box(g,T({y:1.02,z:-1.12}),.16,.16,.32,c1);box(g,T({y:1.06,z:-1.29}),.08,.07,.06,"#1a1a22");
    for(const s of[-1,1])cyl(g,T({x:s*.13,y:1.32,z:-.8}),.07,0,.2,4,c2);sph(g,T({y:1.0,z:.85,sz:2.2,rx:.5}),.14,c3,7,4);sph(g,T({y:1.05,z:-.4,sx:1.2}),.32,c3,7,4);box(g,T({y:1.27,z:0}),.5,.07,.55,"#3f6f9a")}
  else if(k==="chameau"){hip=1.2;seat=1.95;legL=1.15;box(g,T({y:1.1,z:0}),.55,.55,1.4,c1);sph(g,T({y:1.75,z:.32}),.34,c1,8,5);sph(g,T({y:1.75,z:-.32}),.3,c1,8,5);
    box(g,T({y:1.4,z:-.85,rx:-.4}),.2,.85,.24,c1);box(g,T({y:2.15,z:-1.12}),.22,.24,.46,c1);box(g,T({y:2.12,z:-1.34}),.16,.14,.12,c2);cyl(g,T({y:1.4,z:.72,rx:.6}),.04,.02,.5,5,c2);box(g,T({y:1.78,z:0}),.62,.07,.5,"#c04a2a");box(g,T({x:0,y:1.5,z:0}),.7,.3,.4,"#a03a2a")}
  else if(k==="lezard"){hip=.6;seat=1.0;legL=.55;lx=.36;fz=-.6;bz=.55;box(g,T({y:.48,z:0}),.62,.38,1.5,c1);box(g,T({y:.52,z:-.98}),.42,.3,.5,c1);box(g,T({y:.5,z:-1.26}),.3,.18,.2,c1);
    for(const s of[-1,1])sph(g,T({x:s*.17,y:.74,z:-1.05,w:-1.6}),.05,c3,5,3);for(let i=0;i<5;i++)box(g,T({y:.46-i*.04,z:.9+i*.3}),.38-i*.06,.24-i*.03,.32,c1);
    for(let i=0;i<7;i++)cyl(g,T({y:.86,z:-.6+i*.22,w:-1}),.07,0,.22,4,c2);box(g,T({y:.84,z:.05}),.56,.06,.5,"#2a1a1a")}
  else if(k==="griffon"){hip=1.0;seat=1.55;box(g,T({y:.9,z:.1}),.6,.6,1.45,c1);sph(g,T({y:1.4,z:-.75}),.38,c2,8,5);box(g,T({y:1.38,z:-1.1,rx:.3}),.16,.18,.26,"#ffb84a");
    for(const s of[-1,1]){box(g,T({x:s*.12,y:1.58,z:-.9}),.05,.05,.05,"#1a1a1a");box(g,T({x:s*.95,y:1.45,z:.0,rz:s*.35}),1.3,.06,.7,c2);box(g,T({x:s*1.55,y:1.68,z:.15,rz:s*.5}),.8,.05,.55,c2)}
    cyl(g,T({y:1.1,z:.85,rx:1.1}),.06,.03,.9,6,c1);box(g,T({y:1.5,z:.1}),.62,.07,.6,"#3f6f9a")}
  cyl(L,T({y:-legL}),.08,.11,legL,6,k==="griffon"?c1:c1);box(L,T({y:-legL-.02}),.17,.12,.2,c2);
  return MMESH[id]={body:upload(g),leg:upload(L),hip,fz,bz,lx,seat}}
function mountSpeed(run){const M=MOUNTS[P.mount]||MOUNTS.cheval;return run?M.sp:M.sp*1.25}
function mountOK(){return P&&!INSIDE&&!BT&&!BOAT.on&&!(typeof STUDIO!=="undefined"&&STUDIO)}
function toggleMount(force){if(!P)return;mountsInit();if(pl.mounted&&force!==true){pl.mounted=false;toast("Tu descends de ta monture");return}
  if(!mountOK())return toast("Impossible de monter ici.");pl.mounted=true;pl.mw=0;sfx&&sfx.click&&sfx.click();toast("🐎 "+(MOUNTS[P.mount]||MOUNTS.cheval).n+" · X pour descendre")}
function drawMounted(sp,t){const mp=mountParts(P.mount||"cheval"),x=pl.x,z=pl.z,y=pl.y+pl.jy,ph=pl.mw||0,mv=pl.mv&&!pl.air,amp=mv?.55:0,bob=mv?Math.abs(Math.sin(ph))*.07:Math.sin(t*1.6)*.01;
  const M=mdl(x,y+bob,z,pl.ry,1),d=sp?drawDepth:(m,MM)=>drawMesh(m,MM,null,.02);d(mp.body,M);
  const legs=[[-mp.lx,mp.fz,0],[mp.lx,mp.fz,Math.PI],[-mp.lx,mp.bz,Math.PI],[mp.lx,mp.bz,0]];
  for(const[lx,lz,o]of legs)d(mp.leg,mul(M,mul(trans(lx,mp.hip,lz),rotX(Math.sin(ph+o)*amp))));
  drawChar(heroParts,x,y+bob+mp.seat-.62,z+.05,pl.ry,1,0,null,.03,sp);if(!sp)try{heroOrbs(heroParts,t)}catch(e){}}
{const _up=update;update=function(dt){if(pl.mounted){if(!mountOK())pl.mounted=false;else if(pl.mv)pl.mw=(pl.mw||0)+dt*(pl.cv||8)*.95}return _up.apply(this,arguments)}}
document.addEventListener("keydown",e=>{const t=e.target;if(t&&(t.tagName==="INPUT"||t.tagName==="TEXTAREA"))return;if((e.key==="x"||e.key==="X")&&!e.ctrlKey&&P&&built&&$("vPlay").classList.contains("on")&&!busy()&&!BT){e.preventDefault();toggleMount()}});
{const _eb=enterBuilding;enterBuilding=function(){if(pl.mounted)pl.mounted=false;return _eb.apply(this,arguments)}}
{const _sb=startBattle;startBattle=function(){if(pl.mounted){pl.mounted=false;pl.remount=true}return _sb.apply(this,arguments)}}
{const _en=endBattle;endBattle=function(){const r=_en.apply(this,arguments);if(pl.remount){pl.remount=false;setTimeout(()=>{if(mountOK())pl.mounted=true},400)}return r}}
{const _bb=boardBoat;boardBoat=function(){pl.mounted=false;return _bb.apply(this,arguments)}}
/* écuries : un maître d'écurie dans plusieurs villes */
{const add=(id,town,dx,dz)=>NPCDEF.push([id,town,dx,dz,"Maître d'écurie",L("#6a4a2a","#3a2a1a","#3a2418",{hat:"#8a6a3a"}),{stable:1}]);
  add("ecurie_magnolia","magnolia",-24,20);add("ecurie_givre","givrelune",24,-16);add("ecurie_sablor","sablor",-22,-18);add("ecurie_forge","forgerons",6,-8);add("ecurie_corail","portcorail",-14,14)}
function stablePanel(n){mountsInit();const rows=Object.keys(MOUNTS).map(id=>{const M=MOUNTS[id],own=P.mounts.includes(id),here=M.shop&&n&&n.town===M.shop,sel=P.mount===id;
    const how=own?(sel?'<button class="ghost" disabled>Choisie</button>':'<button data-sel="'+id+'">Choisir</button>'):here?'<button data-buy="'+id+'"'+(P.jw<M.price?" disabled":"")+">Acheter · "+fmt(M.price)+" J</button>":'<span class="muted" style="font-size:12px">'+(M.shop?"En vente à "+esc((TOWN[M.shop]||{n:"?"}).n.split(",")[0]):"Récompense")+"</span>";
    return'<div class="mcard"><div class="tx"><b>'+(own?"✔ ":"")+esc(M.n)+' <small style="opacity:.7">· vitesse ×'+M.sp.toFixed(2)+'</small></b><small>'+esc(M.d)+"</small></div>"+how+"</div>"}).join("");
  openPanel('<h3>🐎 Écurie</h3><p class="muted">Appuie sur <b>X</b> pour monter ou descendre de ta monture. Tu ne peux pas monter dans les bâtiments ni en combat.</p><div class="mlist">'+rows+'</div><div class="prow"><button class="ghost" data-x>Fermer</button></div>');
  document.querySelectorAll("#pbox [data-sel]").forEach(b=>b.onclick=()=>{P.mount=b.dataset.sel;save();toast("Monture choisie : "+MOUNTS[P.mount].n,"gold");stablePanel(n)});
  document.querySelectorAll("#pbox [data-buy]").forEach(b=>b.onclick=()=>{const id=b.dataset.buy,M=MOUNTS[id];if(P.jw<M.price)return toast("Pas assez de joyaux.");P.jw-=M.price;P.mounts.push(id);P.mount=id;save();hud();sfx.gem&&sfx.gem();toast("Nouvelle monture : "+M.n+" !","gold");stablePanel(n)})}
{const _tk=talk;talk=function(n){if(n&&n.stable){click();return say(n.n,["Bienvenue à l'écurie ! Je garde les montures de tout le royaume."],[{t:"Voir les montures",f:()=>stablePanel(n)},{t:"Au revoir"}])}return _tk.apply(this,arguments)}}
GMC.splice(GMC.findIndex(c=>c[0]==="param"),0,["montures","🐎","Montures"]);
{const _r=rGm;rGm=function(){_r.apply(this,arguments);if(gmCat!=="montures")return;const m=$("gm"),main=m&&m.querySelector(".gmmain");if(!main)return;mountsInit();
  main.insertAdjacentHTML("beforeend",'<p class="muted">Touche <b>X</b> : monter / descendre. Achète d\'autres montures chez les maîtres d\'écurie (Magnélia, Givrelune, Sablor, Port-Corail, Village des Forgerons).</p><div class="mlist">'+P.mounts.map(id=>{const M=MOUNTS[id];return'<div class="mcard"><div class="tx"><b>'+esc(M.n)+'</b><small>Vitesse ×'+M.sp.toFixed(2)+" · "+esc(M.d)+"</small></div>"+(P.mount===id?'<button class="ghost" disabled>Choisie</button>':'<button data-msel="'+id+'">Choisir</button>')+"</div>"}).join("")+"</div>");
  main.querySelectorAll("[data-msel]").forEach(b=>b.onclick=()=>{click();P.mount=b.dataset.msel;save();rGm()})}}
{const _b=begin;begin=function(){const r=_b.apply(this,arguments);setTimeout(mountsInit,1500);return r}}

/* ---------- TABLEAU DES SCORES à Magnélia ---------- */
const SCB={x:0,z:0,m:null,ok:false};
function scoreboardInit(){const t=TOWN.magnolia;if(!t)return;let best=null;
  for(let r=10;r<34&&!best;r+=2)for(let a=0;a<6.28;a+=.26){const x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;if(blocked(x,z,2.4)||roadD(x,z)<2)continue;if(NPCS.some(n=>Math.hypot(n.x-x,n.z-z)<4))continue;if(ENTR.some(e=>Math.hypot(e.x-x,e.z-z)<5))continue;best=[x,z,Math.atan2(-(t.x-x),-(t.z-z))];break}
  if(!best)return;SCB.x=best[0];SCB.z=best[1];SCB.ry=best[2];const g=new Geo();
  for(const s of[-1,1])box(g,T({x:s*1.5,y:0}),.18,3.2,.18,"#5a3a1a");box(g,T({y:1.1}),3.4,1.9,.16,"#6a4a2a");box(g,T({y:1.18,z:-.09}),3.1,1.7,.04,"#f2e6c4");box(g,T({y:3.0}),3.8,.3,.5,"#7a1a2a");box(g,T({y:3.3}),3.8,.08,.6,"#c9a24a");
  for(let i=0;i<3;i++){box(g,T({x:-1.05,y:2.42-i*.42,z:-.12}),.3,.3,.03,["#ffd86b","#d8d8e8","#d8904a"][i]);box(g,T({x:.2,y:2.5-i*.42,z:-.12}),2,.12,.03,"#7a5a3a")}
  SCB.m=upload(g);addB(SCB.x-1.7,SCB.z-.4,SCB.x+1.7,SCB.z+.4);SIGNS.push({t:"🏆 Tableau des scores",x:SCB.x,y:ground(SCB.x,SCB.z)+4.4,z:SCB.z});SCB.ok=true;try{buildLabels()}catch(e){}}
{const _il=initLife;initLife=function(){const r=_il.apply(this,arguments);try{scoreboardInit()}catch(e){console.error(e)}return r}}
function openScores(){openPanel('<h3>🏆 Tableau des scores de Fiora</h3><div id="accP"></div><div class="prow"><button class="ghost" data-x>Fermer</button></div>');if(accOn()&&ACC.s)accRank();else $("accP").innerHTML='<p class="muted">Connecte-toi à ton compte pour voir le classement des joueurs.</p>'}
{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(SCB.ok&&!INSIDE&&!BT&&Math.hypot(SCB.x-pl.x,SCB.z-pl.z)<160){if(sp)drawDepth(SCB.m,mdl(SCB.x,ground(SCB.x,SCB.z),SCB.z,SCB.ry,1));else drawMesh(SCB.m,mdl(SCB.x,ground(SCB.x,SCB.z),SCB.z,SCB.ry,1))}}}

/* ---------- E : tableau des scores, fiche d'un joueur ---------- */
{const _nh=nearHook;nearHook=function(){_nh.apply(this,arguments);if(near||INSIDE||BT)return;
  if(SCB.ok&&Math.hypot(SCB.x-pl.x,SCB.z-pl.z)<3.4){near={act:openScores,lbl:"Lire le tableau des scores",n:"Tableau des scores"};return}
  if(typeof SOC!=="undefined")for(const id in SOC.ghosts){const g=SOC.ghosts[id];if(g.vis&&Math.hypot(g.x-pl.x,g.z-pl.z)<2.8){const p=SOC.prof[id]||{};near={act:()=>playerCard(id),lbl:"Voir · "+socN(p),n:p.pseudo||"Joueur"};return}}}}
function playerCard(id){const p=SOC.prof[id]||{id,pseudo:"?"},g=SOC.ghosts[id]||{},fr=SOC.friends.some(f=>f.p.id===id),inP=typeof PARTY!=="undefined"&&PARTY.members.includes(id),lead=typeof PARTY!=="undefined"&&PARTY.leader===accUid();
  const row=(k,v)=>'<div class="mcard"><div class="tx"><b>'+k+"</b></div><span>"+v+"</span></div>";
  openPanel('<h3>'+socAv(p)+" "+socNH(p)+"</h3>"+'<div class="mlist">'+row("Héros",esc(p.hero||"—"))+row("Niveau",(g.lvl||p.lvl||1))+row("Tour infinie","étage "+(p.tower||0))+row("Succès",(p.ach||0))+row("Statut",socOn(p)?"🟢 En ligne · "+esc(RN(region(g.x||0,g.z||0))||""):"Hors ligne")+(inP?row("Groupe",PARTY.leader===id?"👑 Chef du groupe":"Membre de ton groupe"):"")+"</div>"+
    '<div class="prow">'+(fr?'<button id="pcMsg">💬 Message</button>':"")+(fr&&!inP&&typeof partyInvite==="function"?'<button id="pcInv">👥 Inviter dans le groupe</button>':"")+(inP&&lead&&id!==accUid()?'<button id="pcKick" class="ghost">Expulser du groupe</button>':"")+'<button class="ghost" data-x>Fermer</button></div>');
  const b=(k,f)=>{const e=$(k);if(e)e.onclick=f};b("pcMsg",()=>{closePanel();socChatSel(socDM(id));socChatOpen(true)});b("pcInv",()=>{partyInvite(id);closePanel()});b("pcKick",()=>{partyKick(id);closePanel()})}

/* ---------- relief : corrige les hauteurs mal mémorisées au chargement (bosses dans les villes) ---------- */
function heightAudit(){const A=AREAS[0];if(!A||!A.g||A.gx0==null)return 0;const bad=[];INOLD++;try{for(let k=0;k<A.g.length;k++){const v=A.g[k];if(v!==v)continue;const i=k%A.gw,j=(k/A.gw)|0,x=A.gx0+i*CS,z=A.gz0+j*CS,h=H(x,z);if(Math.abs(h-v)>.2){A.g[k]=h;bad.push([x,z])}}}finally{INOLD--}
  if(bad.length){const ks=new Set();for(const[x,z]of bad){const p=WARP?WF(x,z):[x,z],i=Math.floor(p[0]/CK),j=Math.floor(p[1]/CK);for(let a=-1;a<=1;a++)for(let b=-1;b<=1;b++)ks.add((i+a)+","+(j+b))}
    for(const k of ks){const ch=TCH.get(k);if(ch){dropChunk(ch);TCH.delete(k)}}if(typeof pl!=="undefined")streamTick(pl.x,pl.z,1e9);
    for(const n of NPCS)if(n.x<IX)n.y=undefined;if(typeof pl!=="undefined"&&!INSIDE)pl.y=ground(pl.x,pl.z)}return bad.length}
{const _il=initLife;initLife=function(){const r=_il.apply(this,arguments);setTimeout(()=>{try{const n=heightAudit();window.HA_N=n;if(n)console.info("relief corrigé :",n)}catch(e){console.error(e)}},1200);return r}}
