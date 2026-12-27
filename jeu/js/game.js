let RU={};
/* ===== Son ===== */
const OPT=Object.assign({shadows:true,low:matchMedia("(pointer:coarse)").matches,sens:1,invY:false,sound:true},store.get("ft4-opt")||{});
const saveOpt=()=>store.set("ft4-opt",OPT);
let ac=null;
function beep(f,d,t,v){if(!OPT.sound)return;try{ac=ac||new(window.AudioContext||window.webkitAudioContext)();const o=ac.createOscillator(),g=ac.createGain();o.type=t||"square";o.frequency.value=f;g.gain.setValueAtTime((v||.05)*(OPT.vol==null?1:OPT.vol)+1e-4,ac.currentTime);g.gain.exponentialRampToValueAtTime(.001,ac.currentTime+d);o.connect(g).connect(ac.destination);o.start();o.stop(ac.currentTime+d)}catch(e){}}
const click=()=>{if(OPT.uisnd!==false)beep(600,.05,"triangle")};
const sfx={hit(){beep(200,.12,"sawtooth")},spell(){beep(520,.1);setTimeout(()=>beep(880,.16),90)},heal(){beep(660,.1,"triangle");setTimeout(()=>beep(990,.18,"triangle"),100)},hurt(){beep(130,.25,"sawtooth")},win(){[523,659,784,1046].forEach((f,i)=>setTimeout(()=>beep(f,.2),i*120))},lose(){[392,330,262].forEach((f,i)=>setTimeout(()=>beep(f,.3,"triangle"),i*180))},enc(){[330,440,550,660].forEach((f,i)=>setTimeout(()=>beep(f,.07),i*60))},lvl(){[660,880,1320].forEach((f,i)=>setTimeout(()=>beep(f,.15,"triangle"),i*110))},ok(){beep(660,.12);setTimeout(()=>beep(990,.18),110)},ko(){beep(170,.3,"sawtooth")},gem(){[880,1175,1568].forEach((f,i)=>setTimeout(()=>beep(f,.12,"sine",.07),i*70))}};
const now=()=>performance.now()/1000;

/* ===== Joueur et équipe ===== */
let P=null,lastInn=null;
const tName=id=>id==="hero"?P.name:TEAM[id].name;
const gearOf=id=>(P.gear&&P.gear[id])||{a:0,t:0};
const mhp=id=>Math.round((TEAM[id].hp(P.lvl)+(P.lvl-1)*4+(gearOf(id).t?GEAR[gearOf(id).t-1].hp:0))*cm(id,"hp")),mmp=id=>Math.round((TEAM[id].mp(P.lvl)+(P.lvl-1)*2)*cm(id,"mp"));
function stat(id,k){const g=gearOf(id);let v=TEAM[id][k](P.lvl);if((k==="atk"||k==="mag")&&g.a)v+=GEAR[g.a-1].a;if(k==="def"&&g.t)v+=GEAR[g.t-1].d;return Math.round(v)}
const needXP=()=>Math.round(30*Math.pow(P.lvl,1.9)+20);
function teamFull(){P.team.forEach(t=>{t.hp=mhp(t.id);t.mp=mmp(t.id)})}
function gainXP(n){P.xp+=n;const o=[],m0={};P.team.forEach(t=>m0[t.id]=[mhp(t.id),mmp(t.id)]);while(P.xp>=needXP()&&P.lvl<50){P.xp-=needXP();const oh=mhp("hero"),om=mmp("hero");P.lvl++;o.push("Niveau "+P.lvl+" ! PV max +"+(mhp("hero")-oh)+", PM max +"+(mmp("hero")-om)+".");const ns=[];P.team.forEach(t=>spells(t.id).forEach(s=>{if(s.lv===P.lvl)ns.push(tName(t.id)+" apprend "+s.n)}));o.push(...ns)}if(o.length){const dl=id=>m0[id]?[mhp(id)-m0[id][0],mmp(id)-m0[id][1]]:[0,0];P.team.forEach(t=>{const d=dl(t.id);if(t.hp>0)t.hp=Math.min(mhp(t.id),t.hp+d[0]);t.mp=Math.min(mmp(t.id),t.mp+d[1])});if(BT)BT.team.forEach(u=>{const d=dl(u.id);u.max=mhp(u.id);u.mmax=mmp(u.id);if(u.hp>0)u.hp=Math.min(u.max,u.hp+d[0]);u.mp=Math.min(u.mmax,u.mp+d[1])});sfx.lvl()}return o}
function recruit(id){if(P.team.some(t=>t.id===id))return;P.team.push({id,hp:mhp(id),mp:mmp(id)});P.gear[id]=P.gear[id]||{a:0,t:0};addFollower(id);toast(TEAM[id].name+" rejoint ton équipe !");sfx.lvl()}
function save(){if(!P)return;P.pos={x:pl.x,z:pl.z};P.lastInn=lastInn;store.set("ft4-save",P)}
function toast(t,cls){if(OPT.toasts==="important"&&!cls)return;const d=document.createElement("div");d.className="toast"+(cls?" "+cls:"");d.textContent=t;$("toasts").appendChild(d);setTimeout(()=>d.remove(),3800)}

/* ===== Quêtes ===== */
const done=id=>P.q[id]&&P.q[id].st==="done",active=id=>P.q[id]&&P.q[id].st==="on";
const qAvail=id=>!P.q[id]&&(!Q[id].req||Q[id].req.every(done));
const step=id=>Q[id].steps[P.q[id].s];
const npcBy=id=>NPCS.find(n=>n.id===id);
const actives=()=>Object.keys(Q).filter(active);
function stepText(id){const s=step(id),q=P.q[id];if(s.k==="kill")return s.o+" ("+q.n+"/"+s.n+")";if(s.k==="collect")return s.o+" ("+P.shards.length+"/"+s.n+")";return s.o}
function stepPos(id){const s=step(id);if(s.k==="talk"){const n=npcBy(s.npc);return n?[n.x,n.z]:null}if(s.k==="boss")return s.boss==="champion"?[npcBy("organisateur").x,npcBy("organisateur").z]:[BOSS[s.boss].x,BOSS[s.boss].z];if(s.k==="goto")return[s.x,s.z];
  if(s.k==="kill"){const z=ZONES[s.zone]||Object.values(ZONES).find(z2=>s.kinds.some(k=>z2.kinds.includes(k)));return z?[z.cx,z.cz]:null}
  if(s.k==="collect"){let b=null,bd=1e9;SHARDS.forEach((p,i)=>{if(P.shards.includes(i))return;const d=Math.hypot(p[0]-pl.x,p[1]-pl.z);if(d<bd){bd=d;b=p}});return b}return null}
function nextMain(){return Object.keys(Q).find(id=>Q[id].main&&qAvail(id))}
function advance(id,msgs){const q=P.q[id];q.s++;q.n=0;if(q.s>=Q[id].steps.length){complete(id,msgs);return}const t="Objectif : "+stepText(id);msgs?msgs.push(t):toast(t);autoCheck(id,msgs)}
function autoCheck(id,msgs){if(!active(id))return;const s=step(id);if(s.k==="collect"&&P.shards.length>=s.n)advance(id,msgs);if(s.k==="boss"&&P.boss[s.boss])advance(id,msgs)}
function complete(id,msgs){const d=Q[id];P.q[id].st="done";P.jw+=d.jw;for(const k in d.items||{})P.items[k]=(P.items[k]||0)+d.items[k];
  const it=Object.entries(d.items||{}).map(([k,v])=>v+" × "+ITEMS[k].n).join(", ");const lv=gainXP(Math.round(d.xp*.55));
  const lines=["Quête terminée : "+d.t,"Récompense : +"+fmt(d.xp)+" XP, +"+fmt(d.jw)+" J"+(it?", "+it:""),...lv];if(msgs)msgs.push(...lines);else pending.push(...lines);
  if(d.join&&d.joinAt==="done")joinLater=d.join;if(d.ending)endingLater=1;if(d.ending2)endingLater=2;toast("Quête terminée : "+d.t,"gold");sfx.ok();save();hud()}
let pending=[],joinLater=null,endingLater=false;
function flushPending(after){const ls=pending.splice(0);const go=()=>{if(joinLater){const j=joinLater;joinLater=null;recruit(j);hud();save()}if(endingLater){const e2=endingLater===2;endingLater=false;return e2?ending2():ending()}if(after)after()};
  if(ls.length)say("Drakaina Tail",ls,null,go);else go()}
function questKill(k,msgs){for(const id of actives()){const s=step(id);if(s.k==="kill"&&s.kinds.includes(k)){P.q[id].n++;if(P.q[id].n>=s.n)advance(id,msgs);else msgs.push(Q[id].t+" : "+P.q[id].n+"/"+s.n)}}}
function questBoss(k,msgs){P.boss[k]=1;for(const id of actives()){const s=step(id);if(s.k==="boss"&&s.boss===k)advance(id,msgs)}}
function accept(id){P.q[id]={st:"on",s:0,n:0};const d=Q[id];toast((d.main?"Quête principale : ":"Nouvelle quête : ")+d.t,"gold");sfx.spell();if(d.join&&!d.joinAt)recruit(d.join);autoCheck(id);save();hud()}
function ending2(){sfx.win();openPanel('<h3>Fin du chapitre 10</h3><p>Le colosse royal est détruit et Anima se referme lentement. Edoria et Earthland sont sauvés, et la faille reste ouverte assez longtemps pour revenir voir tes amis de la résistance.</p><p>Bravo ! Toute l\'histoire actuelle est terminée. Il reste des quêtes secondaires, des boss optionnels, des coffres et des éclats à trouver dans les trois mondes.</p><div class="prow"><button class="cta" data-x>Continuer l\'aventure</button></div>')}
function ending(){sfx.win();openPanel('<h3>Fin de l\'histoire principale</h3><p>Nox est vaincu, les lacrimas sacrées sont rendues au Conseil de la magie, et '+esc(P.name)+' devient mage de rang S de Drakaina Tail.</p><p>Merci d\'avoir joué ! Fiora reste ouvert : quêtes secondaires, éclats de lacrima, coffres, boss optionnels et Grands Jeux Magiques t\'attendent encore.</p><div class="prow"><button class="cta" data-x>Continuer l\'aventure</button></div>')}

/* ===== Dialogues ===== */
let D=null,panel=false;
function say(name,ls,choices,end){D={name,ls,i:0,choices,end};clearInput();rDlg()}
function rDlg(){const d=$("dlg");if(!D){d.classList.remove("on");return}d.classList.add("on");$("dN").textContent=D.name;$("dT").textContent=D.ls[D.i];const last=D.i>=D.ls.length-1;
  $("dC").innerHTML=last&&D.choices?D.choices.map((c,i)=>'<button data-i="'+i+'"'+(c.off?" disabled":"")+'><span>'+(i+1)+"</span>"+esc(c.t)+"</button>").join(""):'<button class="nx" data-i="-1">'+(last?"Fermer":"Suite")+" ▸</button>";
  $("dC").querySelectorAll("button").forEach(b=>b.onclick=()=>pick(+b.dataset.i))}
function pick(i){if(!D)return;click();if(i<0){if(D.i<D.ls.length-1){D.i++;rDlg();return}const e=D.end;D=null;rDlg();if(e)e();return}const c=D.choices[i];if(!c||c.off)return;D=null;rDlg();if(c.f)c.f()}

/* ===== Interactions ===== */
function talk(n){click();
  const tq=actives().sort((a,b)=>(Q[b].main||0)-(Q[a].main||0)).find(id=>{const s=step(id);return s.k==="talk"&&s.npc===n.id});
  if(tq){const s=step(tq),msgs=[];advance(tq,msgs);pending.push(...msgs);return say(n.n,s.say||["…"],null,()=>flushPending(()=>{if(n.boat)boatMenu(n);if(n.portal)portalMenu(n)}))}
  if(n.id==="organisateur"&&active("s25")&&step("s25").k==="boss")return say(n.n,["Le champion t'attend dans l'arène. Prêt pour la finale ?"],[{t:"Entrer dans l'arène !",f:()=>bossFight("champion")},{t:"Pas encore"}]);
  const av=Object.keys(Q).filter(id=>Q[id].g===n.id&&qAvail(id)).sort((a,b)=>(Q[b].main||0)-(Q[a].main||0));
  if(av.length){const id=av[0],d=Q[id];const lines=d.offer(d.g==="erudit"?P.shards.length:P.name);if(d.rl>P.lvl+2)lines.push("(Niveau conseillé : "+d.rl+". Ton équipe est niveau "+P.lvl+".)");
    return say(n.n,lines,[{t:(d.main?"Accepter la quête principale":"Accepter la mission"),f:()=>accept(id)},{t:"Plus tard"}])}
  const mine=actives().find(id=>Q[id].g===n.id);
  if(mine&&!(n.inn||n.shop||n.gear||n.coach||n.boat))return say(n.n,["Tu t'en sors ? "+stepText(mine)+"."]);
  if(n.inn)return say(n.n,["Bienvenue ! Reposez-vous, c'est gratuit pour les mages de la guilde."],[{t:"Se reposer (soins + sauvegarde)",f:()=>{teamFull();lastInn={x:n.x,z:n.z+2.2};save();hud();sfx.heal();toast("Équipe soignée · partie sauvegardée")}},{t:"Non merci"}]);
  if(n.shop)return shop(n,"Bienvenue ! Que veux-tu acheter ?");
  if(n.gear)return gearShop(n,"Mes meilleures pièces sont pour les mages de Drakaina Tail !");
  if(n.coach)return coach(n);if(n.boat)return boatMenu(n);if(n.portal)return portalMenu(n);
  if(n.say){n.k=((n.k||0)+1)%n.say.length;return say(n.n,[n.say[n.k]])}
  if(Object.keys(Q).some(id=>Q[id].g===n.id&&done(id)))return say(n.n,["Merci encore pour ton aide ! Toute la ville parle de Drakaina Tail."]);
  say(n.n,["Bonjour, mage. Belle journée pour une mission, non ?"])}
function shop(n,msg){const ks=["potion","ether","plume"].concat(P.lvl>=8?["hipot"]:[]).concat(P.lvl>=14?["hiether"]:[]);
  say(n.n,[msg+"  (Tu as "+fmt(P.jw)+" J)"],[...ks.map(k=>({t:ITEMS[k].n+" · "+ITEMS[k].p+" J · "+ITEMS[k].d+" — tu en as "+(P.items[k]||0),f:()=>{if(P.jw<ITEMS[k].p)return shop(n,"Pas assez de Jewels…");P.jw-=ITEMS[k].p;P.items[k]=(P.items[k]||0)+1;beep(880,.08);hud();save();shop(n,"Merci ! Autre chose ?")}})),{t:"Rien, merci"}])}
function gearShop(n,msg){const g=GEAR[n.gear-1];
  say(n.n,[msg+" Ici : niveau "+g.t+" de 5.  (Tu as "+fmt(P.jw)+" J)"],[{t:g.arme+" · "+fmt(g.p)+" J · +"+g.a+" attaque et magie",f:()=>gearWho(n,"a")},{t:g.tenue+" · "+fmt(g.p)+" J · +"+g.d+" défense, +"+g.hp+" PV",f:()=>gearWho(n,"t")},{t:"Rien, merci"}])}
function gearWho(n,slot){const g=GEAR[n.gear-1];say(n.n,["Pour qui ?"],[...P.team.map(t=>{const cur=gearOf(t.id)[slot];return{t:tName(t.id)+(cur?" (a déjà le niveau "+cur+")":" (rien)"),off:cur>=g.t,f:()=>{if(P.jw<g.p)return gearShop(n,"Pas assez de Jewels…");P.jw-=g.p;P.gear[t.id]=P.gear[t.id]||{a:0,t:0};P.gear[t.id][slot]=g.t;beep(990,.1);hud();save();gearShop(n,tName(t.id)+" est mieux équipé !")}}}),{t:"Retour",f:()=>gearShop(n,"Autre chose ?")}])}
function coach(n){const list=TOWNS.filter(t=>t.coach&&P.disc.includes(t.id)&&t.id!==n.town);
  say(n.n,list.length?["En voiture ! 60 J le voyage. Où veux-tu aller ?  (Tu as "+fmt(P.jw)+" J)"]:["Je ne peux t'emmener que dans les villes que tu as déjà visitées."],list.length?[...list.map(t=>({t:t.n,f:()=>{if(P.jw<60)return say(n.n,["Il te faut 60 J."]);P.jw-=60;travel(t.x,t.z+8,t.n)}})),{t:"Non merci"}]:null)}
const DEST={galuna:[-414,304,"l'île Galunéa"],akane:[-336,232,"Akaré Resort"],tenro:[-1418,14,"l'île Tenrya"],hargeon:[-336,38,"le port de Hargane"],edolas:[3186,104,"Edoria"],main:[-80,-62,"Magnélia (colline nord-ouest)"]};
function boatMenu(n){if(n.boat==="tenro"&&!done("m15"))return say(n.n,["L'île Tenrya ? La mer est bien trop agitée tant que l'Ombre de Minuit rôde. Reviens quand Fiora sera en paix."]);
  const d=DEST[n.boat];say(n.n,["On embarque pour "+d[2]+" ?"],[{t:"Embarquer pour "+d[2],f:()=>travel(d[0],d[1],d[2])},{t:"Pas maintenant"}])}
function portalMenu(n){const d=DEST[n.portal];say(n.n,["La faille tourbillonne, chargée de magie. De l'autre côté : "+d[2]+"."],[{t:"Traverser la faille",f:()=>travel(d[0],d[1],d[2])},{t:"Rester ici"}])}
const npcVisible=n=>!(n.id==="sora"&&P.team.some(t=>t.id==="sora"))&&!(n.cond&&!done(n.cond)&&!active("m18"));
function travel(x,z,name){fade(()=>{pl.x=x;pl.z=z;streamTick(x,z,400);placeFollowers();for(const m of mons){m.x=m.hx;m.z=m.hz}grace=3;save();toast("Arrivée : "+name)})}
function fade(mid){const f=$("fade");f.classList.add("on");setTimeout(()=>{mid();setTimeout(()=>f.classList.remove("on"),200)},450)}
const BGRP={pirate:[["bandit",9],["bandit",9]],vesper:[["spectre",17],["spectre",17]],gardien:[["spectreL",25],["spectreL",25]],demon:[["demonL",28],["demonL",28]],colosse:[["golemP",21]]};
function bossFight(k){const list=[{k,l:K[k].l}];(BGRP[k]||[]).forEach(([kk,l])=>list.push({k:kk,l}));startBattle(list,{boss:k})}
function bossTalk(k){click();const q=actives().find(id=>{const s=step(id);return s.k==="boss"&&s.boss===k});
  if(q){const s=K[k],warn=s.l>P.lvl+1?" (Niveau conseillé : "+s.l+". Ton équipe est niveau "+P.lvl+".)":"";return say(s.n,["Une puissance terrifiante se dresse devant vous !"+warn],[{t:"Combattre !",f:()=>bossFight(k)},{t:"Reculer"}])}
  say("???",[{golem:"Un énorme rocher couvert de mousse… Il semble respirer.",pirate:"Un pirate balafré monte la garde. Mieux vaut ne pas l'approcher sans raison.",wyverne:"Une ombre immense tournoie dans la tempête.",vesper:"Une silhouette en noir t'observe depuis le manoir.",colosse:"Un colosse de métal dort sous les ruines.",gardien:"Une statue vivante garde le temple.",demon:"Une aura démoniaque émane des ruines.",nox:"Un homme en manteau noir attend, immobile.",roiVulcain:"Un Vulcain gigantesque grogne au fond de la caverne.",dameBlanche:"Une silhouette blanche flotte entre les arbres. L'air devient glacial."}[k]+" (Aucune mission ne te demande de l'affronter pour l'instant.)"])}

/* ===== Panneaux ===== */
function openPanel(h){panel=true;clearInput();$("pbox").innerHTML=h;$("panel").classList.add("on");$("pbox").querySelectorAll("[data-x]").forEach(x=>x.onclick=closePanel)}
function closePanel(){panel=false;$("panel").classList.remove("on")}
function journal(){const act=actives(),main=act.filter(id=>Q[id].main),side=act.filter(id=>!Q[id].main),nm=nextMain();const dn=Object.keys(Q).filter(done);
  const li=id=>"<li><b>"+(Q[id].main?"Chapitre "+Q[id].ch+" · ":"")+esc(Q[id].t)+"</b>"+esc(stepText(id))+"<br><small>Niveau conseillé : "+Q[id].rl+"</small></li>";
  openPanel('<h3>Journal de quêtes</h3><h4 class="jh">Quête principale</h4><ul class="ql">'+(main.length?main.map(li).join(""):nm?"<li><b>"+esc(Q[nm].t)+"</b>Parle à "+esc(npcBy(Q[nm].g).n)+" (« ! » doré).</li>":"<li>Histoire principale terminée !</li>")+
  '</ul><h4 class="jh">Quêtes secondaires en cours</h4><ul class="ql">'+(side.length?side.map(li).join(""):"<li>Aucune. Les habitants avec un « ! » argenté ont des missions pour toi.</li>")+
  '</ul><p class="muted">Quêtes terminées : '+dn.length+" / "+Object.keys(Q).length+" · Éclats de lacrima : "+P.shards.length+" / "+SHARDS.length+" · Coffres : "+P.chests.length+" / "+CHESTS.length+'</p><div class="prow"><button class="ghost" data-x>Fermer</button></div>')}
function teamPanel(){openPanel('<h3>Équipe · niveau '+P.lvl+'</h3><p class="muted">XP '+fmt(P.xp)+" / "+fmt(needXP())+" · "+fmt(P.jw)+" J</p>"+P.team.map(t=>{const g=gearOf(t.id);return'<div class="mem">'+allySVG(t.id)+"<div><b>"+esc(tName(t.id))+"</b> · "+(t.id==="hero"?"Mage "+E[P.elem].name.toLowerCase():TEAM[t.id].role)+
  "<small>PV "+t.hp+"/"+mhp(t.id)+" · PM "+t.mp+"/"+mmp(t.id)+" · Att. "+stat(t.id,"atk")+" · Mag. "+stat(t.id,"mag")+" · Déf. "+stat(t.id,"def")+"</small><small>Arme : "+(g.a?GEAR[g.a-1].arme:"aucune")+" · Tenue : "+(g.t?GEAR[g.t-1].tenue:"aucune")+"</small><small>Magies : "+esc(spells(t.id).map(s=>s.n).join(", "))+"</small></div></div>"}).join("")+
  '<div class="items">'+Object.keys(ITEMS).map(k=>'<div class="it"><div><b>'+ITEMS[k].n+" ×"+(P.items[k]||0)+"</b><small>"+ITEMS[k].d+"</small></div>"+(k!=="plume"?'<button class="ghost" data-use="'+k+'"'+(!(P.items[k]>0)?" disabled":"")+">Utiliser</button>":"")+"</div>").join("")+'</div><div class="prow"><button class="ghost" data-x>Fermer</button></div>');
  $("pbox").querySelectorAll("[data-use]").forEach(b=>b.onclick=()=>{const k=b.dataset.use;if(!(P.items[k]>0))return;const heal=k==="potion"||k==="hipot",amt={potion:80,hipot:300,ether:30,hiether:100}[k];
    const t=P.team.slice().sort((a,c)=>heal?a.hp/mhp(a.id)-c.hp/mhp(c.id):a.mp/mmp(a.id)-c.mp/mmp(c.id))[0];P.items[k]--;if(heal)t.hp=Math.min(mhp(t.id),t.hp+amt);else t.mp=Math.min(mmp(t.id),t.mp+amt);sfx.heal();toast(ITEMS[k].n+" sur "+tName(t.id));save();hud();teamPanel()})}
function mapPanel(){const A=areaAt(pl.x),MMS=A.mms||4,X0=A.x0,Z0=A.z0,MMW=A.img.width,MAPIMG=A.img,CH=Math.round(720*(A.z1-A.z0)/(A.x1-A.x0));openPanel('<h3>Carte : '+esc(A.n)+'</h3><canvas id="bigmap" width="720" height="'+CH+'" style="max-height:66vh;width:auto;max-width:100%;display:block;margin:0 auto"></canvas><p class="muted">Étoile dorée : quête principale · étoiles argentées : quêtes secondaires · les cochers des villes visitées te déplacent pour 60 J.</p><div class="prow"><button class="ghost" data-x>Fermer</button></div>');
  const c=$("bigmap"),x=c.getContext("2d"),s=720/MMW;x.imageSmoothingEnabled=true;x.drawImage(MAPIMG,0,0,720,CH);const P2=(a,b)=>[(a-X0)/MMS*s,(b-Z0)/MMS*s];
  x.font="bold 12px Nunito,sans-serif";x.textAlign="center";TOWNS.forEach(t=>{if(["oakruines","manoir"].includes(t.id)||areaAt(t.x)!==A)return;const[a,b]=P2(t.x,t.z);x.fillStyle=P.disc.includes(t.id)?"#ffd84a":"#ffffff";x.strokeStyle="#000";x.lineWidth=3;x.beginPath();x.arc(a,b,4,0,7);x.fill();x.strokeText(t.n,a,b-8);x.fillText(t.n,a,b-8)});
  (A.id==="main"?[["Mont Hakoré",-60,-250],["Forêt de l'Est",118,-40],["Forêt de Worthen",-85,105],["Île Galunéa",-430,270],["Lac",90,170],["Faille d'Anima",-80,-78]]:A.id==="tenro"?[["Arbre sacré",-1280,-40]]:[["Faille d'Anima",1182,128]]).forEach(([n,a,b])=>{const[u,v]=P2(a,b);x.fillStyle="#fff8";x.font="italic 12px Nunito,sans-serif";x.fillText(n,u,v)});
  actives().forEach(id=>{const p=stepPos(id);if(p&&areaAt(p[0])===A){const[a,b]=P2(p[0],p[1]);star(x,a,b,Q[id].main?9:6,Q[id].main?"#ffd84a":"#e0e8f0")}});
  const[a,b]=P2(pl.x,pl.z);x.fillStyle="#ff3b5c";x.strokeStyle="#fff";x.lineWidth=2;x.beginPath();x.arc(a,b,6,0,7);x.fill();x.stroke()}
function star(x,a,b,r,c){x.fillStyle=c;x.strokeStyle="#2a0508";x.lineWidth=1.2;x.beginPath();for(let i=0;i<10;i++){const rr=i%2?r*.45:r,an=i/10*6.2832-Math.PI/2;x.lineTo(a+Math.cos(an)*rr,b+Math.sin(an)*rr)}x.closePath();x.fill();x.stroke()}
function optionsPanel(){openPanel('<h3>Menu</h3><div class="opt"><label><input type="checkbox" id="oSh"'+(OPT.shadows?" checked":"")+'> Ombres en temps réel</label><label><input type="checkbox" id="oLow"'+(OPT.low?" checked":"")+'> Graphismes allégés (moins de végétation, au prochain lancement)</label><label><input type="checkbox" id="oInv"'+(OPT.invY?" checked":"")+'> Inverser l\'axe vertical de la souris</label><label>Sensibilité de la souris <input type="range" id="oSens" min=".3" max="2.5" step=".1" value="'+OPT.sens+'"></label><label><input type="checkbox" id="oSnd"'+(OPT.sound?" checked":"")+'> Son</label></div>'+
  '<div class="prow"><button class="ghost" id="oSet">Paramètres</button><button class="ghost" id="oFs">Plein écran</button><button class="ghost" id="oSave">Sauvegarder</button><button class="ghost" id="oQuit">Sauvegarder et quitter</button><button class="cta" data-x>Reprendre</button></div>');
  $("oSh").onchange=e=>{OPT.shadows=e.target.checked;saveOpt()};$("oLow").onchange=e=>{OPT.low=e.target.checked;saveOpt()};$("oInv").onchange=e=>{OPT.invY=e.target.checked;saveOpt()};$("oSens").oninput=e=>{OPT.sens=+e.target.value;saveOpt()};$("oSnd").onchange=e=>{OPT.sound=e.target.checked;saveOpt()};
  $("oFs").onclick=toggleFs;$("oSet").onclick=()=>{closePanel();settings()};$("oSave").onclick=()=>{save();toast("Partie sauvegardée")};$("oQuit").onclick=()=>{save();closePanel();exitFs();show("vTitle")}}
$("bJ").onclick=()=>{if(P&&!BT&&!D)journal()};$("bTm").onclick=()=>{if(P&&!BT&&!D)teamPanel()};$("bMap").onclick=()=>{if(P&&!BT&&!D)mapPanel()};$("bMenu").onclick=()=>{if(P&&!BT)gameMenu()};

/* ===== Plein écran ===== */
function toggleFs(){try{if(document.fullscreenElement)exitFs();else{const r=document.documentElement.requestFullscreen({navigationUI:"hide"});if(r&&r.then)r.then(()=>{try{if(navigator.keyboard&&navigator.keyboard.lock)navigator.keyboard.lock(["Escape"])}catch(e){}}).catch(()=>{})}}catch(e){}}
function exitFs(){try{if(document.fullscreenElement)document.exitFullscreen()}catch(e){}}
document.addEventListener("fullscreenchange",()=>document.body.classList.toggle("app",!!document.fullscreenElement||isApp));
let isApp=false;

/* ===== HUD et suivi des quêtes ===== */
function hud(){if(!P)return;$("hTeam").innerHTML=P.team.map(t=>'<div class="pm"><span>'+esc(tName(t.id))+'</span><div class="g"><i style="width:'+t.hp/mhp(t.id)*100+'%"></i></div><div class="g m"><i style="width:'+t.mp/mmp(t.id)*100+'%"></i></div></div>').join("");
  $("hLv").textContent=P.lvl;$("hXp").style.width=P.xp/needXP()*100+"%";$("hJ").textContent=fmt(P.jw)+" J";
  const act=actives(),main=act.find(id=>Q[id].main),side=act.filter(id=>!Q[id].main),nm=nextMain();let h='<div class="qs main"><h5>Quête principale</h5>';
  if(main)h+="<b>Ch. "+Q[main].ch+" · "+esc(Q[main].t)+"</b><p>"+esc(stepText(main))+"</p>";else if(nm)h+="<b>"+esc(Q[nm].t)+"</b><p>Parle à "+esc(npcBy(Q[nm].g).n)+" (« ! » doré)</p>";else h+="<b>Histoire terminée</b><p>Tu es mage de rang S !</p>";
  h+="</div>";if(side.length)h+='<div class="qs"><h5>Quêtes secondaires</h5>'+side.slice(0,4).map(id=>"<b>"+esc(Q[id].t)+"</b><p>"+esc(stepText(id))+"</p>").join("")+(side.length>4?"<p>+ "+(side.length-4)+" autre(s) (J)</p>":"")+"</div>";
  $("qside").innerHTML=h;$("qside").classList.toggle("hid",!!P.hideQ)}
function hideWorldUI(b){document.querySelectorAll(".hud,.qside,.mm,.labels,.prompt,.clock").forEach(e=>e.style.visibility=b?"hidden":"")}

/* ===== Entités du monde ===== */
const pl={x:0,z:-6,y:0,ry:0,walk:0,mv:false,air:false,vy:0,jy:0},cam={yaw:0,pitch:.32,dist:OPT.camd||9},hist=[];let eye=null;
let mons=[],followers=[],heroParts=null,grace=0,lastReg="",built=false,near=null,MON={},chestM=null,chestO=null,shardM=null,lastT=0;
let portalM=null;function buildEntities(){NPCS.forEach(n=>{if(n.look)lazyNPC(n)});portalM=portalGeo();for(const k in K)MON[k]=monGeo(k);chestM=chestGeo(false);chestO=chestGeo(true);shardM=shardGeo();
  seed=77;mons=[];for(const zid in ZONES){const z=ZONES[zid],cnt=z.cnt?z.cnt:zid==="ruines"||zid==="galuna"?13:z.area?28:["nordlointain","estlointain","sudextreme"].includes(zid)?270:46;const A=AREAS.find(a=>a.id===(z.area||"main"));let tries=0;while(mons.filter(m=>m.zone===zid).length<cnt&&tries<(z.cnt?z.cnt*160:30000)){tries++;const nr=(z.cnt||tries<24000)&&z.cx!=null&&!z.area,sp=z.sp?z.sp*1.7:480,x=nr?z.cx+rf(-sp,sp):rf(A.x0+10,A.x1-10),zz=nr?z.cz+rf(-sp,sp):rf(A.z0+10,A.z1-10);
    if(region(x,zz)!==zid||ground(x,zz)<.5||blocked(x,zz,1.5)||roadD(x,zz)<5)continue;if(mons.some(m=>Math.hypot(m.hx-x,m.hz-zz)<17))continue;
    const k=z.kinds[srand()*z.kinds.length|0];mons.push({zone:zid,k,lv:rnd(z.lv[0],z.lv[1]),hx:x,hz:zz,x,z:zz,ry:0,tx:x,tz:zz,t:0,alive:true,resp:0,ph:srand()*6})}}}
function heroLook(){return{robe:E[P.elem].c1,robe2:E[P.elem].b,hood:1,orb:E[P.elem].o,pants:"#2a2030"}}
function heroOrbs(s,t){const c=E[P.elem].a,col=hex(c),fs=fxSphere(),R=handPos(s,true),Lh=handPos(s,false);drawMesh(fs,mdl(R[0],R[1],R[2],0,.13+Math.sin(t*6)*.025),col,1.8);drawMesh(fs,mdl(Lh[0],Lh[1],Lh[2],0,.07+Math.sin(t*5+1)*.02),col,1.6);
  for(let i=0;i<3;i++){const a=t*3+i*2.09;drawMesh(fs,mdl(R[0]+Math.cos(a)*.26,R[1]+Math.sin(a*1.3)*.15,R[2]+Math.sin(a)*.26,0,.035),col,2)}}
function addFollower(id){if(!built||followers.some(f=>f.id===id))return;followers.push({id,parts:charParts(TEAM[id].look),x:pl.x,z:pl.z+2,ry:0,walk:0,mv:false})}
function placeFollowers(){hist.length=0;followers.forEach((f,i)=>{f.x=pl.x+.5;f.z=pl.z+1.6*(i+1)})}
const bossVisible=k=>!P.boss[k]&&!BOSS[k].hidden&&(k!=="nox"||P.boss.demon);
let labelEls=[];
function buildLabels(){const Lb=$("labels");Lb.innerHTML="";labelEls=[];NPCS.forEach(n=>{const d=document.createElement("div");d.className="lab";Lb.appendChild(d);labelEls.push({el:d,n})});
  SIGNS.forEach(s=>{const d=document.createElement("div");d.className="lab sign"+(s.small?" small":"");d.textContent=s.t;Lb.appendChild(d);labelEls.push({el:d,s})})}
function mark(n){if(actives().some(id=>{const s=step(id);return s.k==="talk"&&s.npc===n.id}))return"?";if(n.id==="organisateur"&&active("s25")&&step("s25").k==="boss")return"?";
  const av=Object.keys(Q).filter(id=>Q[id].g===n.id&&qAvail(id));if(av.length)return av.some(id=>Q[id].main)?"!":"i";return""}

/* ===== Entrées ===== */
const keys={};let drag=null,joy={f:0,s:0,on:false},unlockT=0;
const cvs=$("cv3"),locked=()=>document.pointerLockElement===cvs;
function unlock(){if(locked())try{selfUnlock=performance.now();document.exitPointerLock()}catch(e){}}let selfUnlock=0;
function tryLock(){if(OPT.low||touch||locked()||busy())return;try{const r=cvs.requestPointerLock();if(r&&r.catch)r.catch(()=>{})}catch(e){}}
function clearInput(){unlock();for(const k in keys)keys[k]=false;joy.f=joy.s=0;$("knob").style.transform=""}
const busy=()=>!!(D||BT||panel);
const touch=matchMedia("(pointer:coarse)").matches;
function rot(dx,dy){cam.yaw+=dx*.0028*OPT.sens;cam.pitch=clamp(cam.pitch+(OPT.invY?-dy:dy)*.0022*OPT.sens,-.65,1.35)}
document.addEventListener("keydown",e=>{const k=!e.key?"":e.key.length===1?e.key.toLowerCase():e.key;if(!k)return;if(e.altKey&&k!=="Alt"){if(k==="Tab")e.preventDefault();return}if(e.repeat&&k==="Tab")return;
  if($("vQGame").classList.contains("on"))return qKey(e,k);
  if(!$("vPlay").classList.contains("on")||!P)return;
  if(panel){if(k==="Escape"||["journal","equipe","carte","inventaire"].includes(keyAct(k)))closePanel();return}
  if(D){const last=D.i>=D.ls.length-1&&D.choices;if(/^[1-9]$/.test(k)&&last){pick(+k-1);e.preventDefault()}else if((k==="Enter"||k===" "||k==="e")&&!last){pick(-1);e.preventDefault()}else if(k===" ")e.preventDefault();return}
  if(BT){bKey(e,k);return}
  if(["ArrowUp","ArrowDown","ArrowLeft","ArrowRight"," ","Tab"].includes(k))e.preventDefault();
  keys[k]=true;const A=keyAct(k);if(["avancer","reculer","gauche","droite"].includes(A)||["ArrowUp","ArrowDown"].includes(k))tryLock();
  if(A==="sauter"){if(BOAT.on)return;if(!pl.air){pl.air=true;pl.vy=8.2}}else if(A==="interagir")interact();else if(A==="journal")journal();else if(A==="equipe")teamPanel();else if(A==="carte")mapPanel();else if(A==="inventaire")invPanel();else if(A==="quetes"){P.hideQ=!P.hideQ;hud()}
  else if(A&&A.startsWith("slot"))useSlot(+A.slice(4)-1);else if(k==="Escape")gameMenu()});
document.addEventListener("keyup",e=>{const k=!e.key?"":e.key.length===1?e.key.toLowerCase():e.key;if(!k)return;keys[k]=false;if(k==="Shift")keys.shift=false});
window.addEventListener("blur",()=>{for(const k in keys)keys[k]=false});
document.addEventListener("pointerlockchange",()=>{if(!locked()){unlockT=performance.now();if(performance.now()-selfUnlock>300&&P&&built&&$("vPlay").classList.contains("on")&&!busy()&&!setOpen)gameMenu()}});
document.addEventListener("mousemove",e=>{if(!P||busy()||!$("vPlay").classList.contains("on"))return;if(Math.abs(e.movementX)>250||Math.abs(e.movementY)>250)return;
  if(locked())rot(e.movementX,e.movementY);else if(e.target===cvs&&!drag&&(e.buttons&3))rot(e.movementX*.75,e.movementY*.75)});
cvs.addEventListener("pointerdown",e=>{if(busy())return;if(e.pointerType==="mouse"){tryLock();return}drag={x:e.clientX,y:e.clientY,id:e.pointerId};try{cvs.setPointerCapture(e.pointerId)}catch(x){}});
cvs.addEventListener("pointermove",e=>{if(!drag||drag.id!==e.pointerId)return;rot((e.clientX-drag.x)*1.6,(e.clientY-drag.y)*1.6);drag.x=e.clientX;drag.y=e.clientY});
["pointerup","pointercancel"].forEach(t=>cvs.addEventListener(t,()=>drag=null));
cvs.addEventListener("wheel",e=>{e.preventDefault();cam.dist=clamp(cam.dist+e.deltaY*.01,4,20)},{passive:false});
const jy=$("joy");jy.addEventListener("pointerdown",e=>{e.preventDefault();joy.on=true;jy.setPointerCapture(e.pointerId);jmove(e)});jy.addEventListener("pointermove",e=>{if(joy.on)jmove(e)});
["pointerup","pointercancel","lostpointercapture"].forEach(t=>jy.addEventListener(t,()=>{joy.on=false;joy.f=joy.s=0;$("knob").style.transform=""}));
function jmove(e){const r=jy.getBoundingClientRect();let dx=e.clientX-r.left-60,dy=e.clientY-r.top-60;const l=Math.hypot(dx,dy);if(l>45){dx*=45/l;dy*=45/l}$("knob").style.transform="translate("+dx+"px,"+dy+"px)";joy.f=-dy/45;joy.s=dx/45}
$("aBtn").addEventListener("pointerdown",e=>{e.preventDefault();interact()});if(touch)$("world").classList.add("touch");
function interact(){if(busy()||!near)return;clearInput();if(near.act)near.act();else if(near.boss)bossTalk(near.boss);else if(near.chest!==undefined)openChest(near.chest);else talk(near)}
function openChest(i){const c=CHESTS[i][2];P.chests.push(i);const got=[];for(const k in c){if(k==="jw"){P.jw+=c.jw;got.push(fmt(c.jw)+" J")}else{P.items[k]=(P.items[k]||0)+c[k];got.push(c[k]+" × "+ITEMS[k].n)}}sfx.gem();say("Coffre",["Tu trouves : "+got.join(", ")+" !"]);save();hud()}

/* ===== Mise à jour ===== */
function update(dt){const t=now();P.time=(P.time+dt/((OPT.daylen||18)*60))%1;
  if(!busy()&&!BOAT.on){let f=(kd("avancer")||keys.ArrowUp?1:0)-(kd("reculer")||keys.ArrowDown?1:0)+joy.f,s=(kd("droite")?1:0)-(kd("gauche")?1:0)+joy.s;
    if(keys.ArrowLeft)cam.yaw-=dt*2.2*(OPT.krot||1);if(keys.ArrowRight)cam.yaw+=dt*2.2*(OPT.krot||1);const l=Math.hypot(f,s);pl.mv=l>.15;
    if(pl.mv){const run=(kd("courir")||keys.shift)&&!starving(),sp0=(pl.mounted?8*mountSpeed(run):(run?8:3.2)*(window.SPDM||1))*Math.min(1,l)*(INSIDE?.75:1);pl.cv=(pl.cv||0)+(sp0-(pl.cv||0))*Math.min(1,dt*(sp0>(pl.cv||0)?9:14));const sp=pl.cv,fx=Math.sin(cam.yaw),fz=-Math.cos(cam.yaw),rx=Math.cos(cam.yaw),rz=Math.sin(cam.yaw),mx=fx*f+rx*s,mz=fz*f+rz*s,ml=Math.hypot(mx,mz)||1;
      const p={x:pl.x+mx/ml*sp*dt,z:pl.z+mz/ml*sp*dt};collide(p,.5);for(const n of NPCS){const dx=p.x-n.x,dz=p.z-n.z,d=Math.hypot(dx,dz);if(d<1.1&&d>1e-3){p.x=n.x+dx/d*1.1;p.z=n.z+dz/d*1.1}}
      const AR=areaAt(pl.x);p.x=clamp(p.x,AR.x0+6,AR.x1-6);p.z=clamp(p.z,AR.z0+6,AR.z1-6);const gh=ground(p.x,p.z),slope=gh-ground(pl.x,pl.z);if(gh>-.3&&slope<sp*dt*1.4){pl.x=p.x;pl.z=p.z}
      const want=Math.atan2(-mx,-mz);let d=want-pl.ry;d=Math.atan2(Math.sin(d),Math.cos(d));pl.ry+=d*Math.min(1,dt*(Math.abs(d)>2.4?18:11));pl.walk+=dt*sp*Math.max(1.55,2.6-.11*Math.min(sp,10));
      const lh=hist[hist.length-1];if(!lh||Math.hypot(lh[0]-pl.x,lh[1]-pl.z)>.5){hist.push([pl.x,pl.z]);if(hist.length>60)hist.shift()}}else pl.cv=0}else pl.mv=false;
  platPhys(dt);
  followers.forEach((fw,i)=>{const h=hist[Math.max(0,hist.length-1-(i+1)*4)];fw.mv=false;if(!h)return;const dx=h[0]-fw.x,dz=h[1]-fw.z,d=Math.hypot(dx,dz);if(d>.4){const sp=Math.min(d*4,17)*dt;fw.x+=dx/d*sp;fw.z+=dz/d*sp;fw.ry=Math.atan2(-dx,-dz);fw.walk+=sp*1.9;fw.mv=true}});
  if(grace>0)grace-=dt;
  for(const m of mons){if(!m.alive){if(t>m.resp){m.alive=true;m.x=m.hx;m.z=m.hz}continue}const dx=pl.x-m.x,dz=pl.z-m.z,d=Math.hypot(dx,dz);if(d>160)continue;
    const home=Math.hypot(m.x-m.hx,m.z-m.hz);let tx=m.tx,tz=m.tz,sp=1.8;
    if(d<14&&grace<=0&&!busy()&&home<34&&region(pl.x,pl.z)===m.zone){tx=pl.x;tz=pl.z;sp=6}else{m.t-=dt;if(m.t<=0||Math.hypot(m.tx-m.x,m.tz-m.z)<1){m.tx=m.hx+rf(-10,10);m.tz=m.hz+rf(-10,10);m.t=rf(2,5)}if(home>30){m.tx=m.hx;m.tz=m.hz}}
    const ex=tx-m.x,ez=tz-m.z,el=Math.hypot(ex,ez);if(el>.3&&!busy()){const nx=m.x+ex/el*sp*dt,nz=m.z+ez/el*sp*dt;if(ground(nx,nz)>0&&!blocked(nx,nz,.6)){m.x=nx;m.z=nz}m.ry=Math.atan2(-ex,-ez)}
    if(d<2&&grace<=0&&!busy()){const z=ZONES[m.zone],n=1+(Math.random()<.6?1:0)+(P.lvl>=6&&Math.random()<.4?1:0)+(P.lvl>=18&&Math.random()<.3?1:0),list=[{k:m.k,l:m.lv}];for(let i=1;i<n;i++)list.push({k:z.kinds[Math.random()*z.kinds.length|0],l:rnd(z.lv[0],z.lv[1])});startBattle(list,{mon:m});break}}
  SHARDS.forEach((s,i)=>{if(!P.shards.includes(i)&&Math.hypot(s[0]-pl.x,s[1]-pl.z)<1.8){P.shards.push(i);sfx.gem();toast("Éclat de lacrima ("+P.shards.length+"/"+SHARDS.length+")","gold");actives().forEach(id=>autoCheck(id));save();hud()}});
  for(const id of actives()){const s=step(id);if(s.k==="goto"&&Math.hypot(s.x-pl.x,s.z-pl.z)<s.r){toast(s.label+" trouvé !","gold");sfx.gem();advance(id);hud();save()}}
  if(!busy()&&(pending.length||joinLater||endingLater))flushPending();
  near=null;let nd=3.4;NPCS.forEach(n=>{if(!npcVisible(n))return;const d=Math.hypot(n.x-pl.x,n.z-pl.z);if(d<(n.portal?6:nd)){nd=d;near=n}});
  CHESTS.forEach((c,i)=>{if(!P.chests.includes(i)&&Math.hypot(c[0]-pl.x,c[1]-pl.z)<2.4)near={chest:i,n:"Coffre"}});
  for(const k in BOSS)if(bossVisible(k)&&Math.hypot(BOSS[k].x-pl.x,BOSS[k].z-pl.z)<5.5)near={boss:k,n:K[k].n};
  nearHook();if(near&&near.look&&!near.act){const n=near;n.ry=Math.atan2(-(pl.x-n.x),-(pl.z-n.z))}
  const pr=$("prompt");pr.classList.toggle("on",!!near&&!busy());if(near)pr.textContent=(touch?"A":keyName(BIND.interagir))+" · "+(near.lbl?near.lbl:near.boss?"Approcher : "+near.n:near.chest!==undefined?"Ouvrir le coffre":near.portal?"Examiner la faille":"Parler à "+near.n);
  const r=region(pl.x,pl.z);if(r!==lastReg){lastReg=r;const b=$("banner");b.textContent=RN(r);b.classList.add("on");clearTimeout(b._t);b._t=setTimeout(()=>b.classList.remove("on"),2200);
    if(TOWN[r]&&TOWN[r].coach&&!P.disc.includes(r)){P.disc.push(r);toast("Nouveau lieu découvert : "+TOWN[r].n);save()}}}

/* ===== Rendu ===== */
const mixv=(a,b,t)=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t];
function lighting(){const tm=OPT.tod==="cycle"||OPT.tod==null?P.time:(+OPT.tod)/24,a=(tm-.25)*Math.PI*2,sd=[Math.cos(a),Math.sin(a),.35],l=Math.hypot(...sd),sun=sd.map(v=>v/l),e=sun[1];
  const day=clamp(e*3+.25,0,1),dusk=clamp(1-Math.abs(e)*4,0,1)*(e>-.25?1:0);const useMoon=e<-.06,L2=useMoon?sun.map(v=>-v):sun;
  const sunC=useMoon?[.3,.36,.55]:mixv([1,.62,.38],[1.08,1.02,.92],clamp(e*3,0,1)).map(v=>v*clamp(e*6+.3,0,1));
  const SY=OPT.style!==false;let top=mixv([.02,.03,.08],SY?[.1,.34,.9]:[.28,.52,.86],day),hor=mixv([.05,.07,.14],SY?[.62,.8,.98]:[.72,.85,.95],day);hor=mixv(hor,[.98,.6,.4],dusk*.65);top=mixv(top,[.35,.35,.6],dusk*.3);
  let amb=mixv([.12,.14,.24],[.44,.5,.6],day);if(areaAt(pl.x).id==="edolas"){top=mixv(top,[.5,.3,.72],.55);hor=mixv(hor,[.96,.72,.9],.45);amb=mixv(amb,[.55,.45,.65],.4)}
  return{L:L2,sunD:sun,sunC,top,hor,amb,gnd:mixv([.05,.05,.07],[.3,.27,.22],day),night:1-day,moon:useMoon}}
let fr=0;
function render(){HOLE=BT?[BT.C[0],BT.C[1],BT.big?26:20]:[0,0,0];const cv=cvs,w=cv.clientWidth,h=cv.clientHeight,dpr=Math.min(OPT.low?1:1.6,window.devicePixelRatio||1)*(OPT.rs||1);if(!w)return;
  if(cv.width!==Math.round(w*dpr)||cv.height!==Math.round(h*dpr)){cv.width=Math.round(w*dpr);cv.height=Math.round(h*dpr)}
  const t=now(),LT=lighting(),cp=Math.cos(cam.pitch),fx=Math.sin(cam.yaw),fz=-Math.cos(cam.yaw);let tg=[pl.x,pl.y+pl.jy*.6+1.9,pl.z];
  let e=[tg[0]-fx*cp*cam.dist,tg[1]+Math.sin(cam.pitch)*cam.dist,tg[2]-fz*cp*cam.dist];if(BT){const bc=bCamera(t);tg=bc.tg;e=bc.e}for(let k=.3;k<=1;k+=.1){const x=tg[0]+(e[0]-tg[0])*k,z=tg[2]+(e[2]-tg[2])*k,gh=ground(x,z)+.6;const y=tg[1]+(e[1]-tg[1])*k;if(y<gh){e[1]+=gh-y}}
  if(!BT)for(let k=.12;k<=1.001;k+=.04){const x=tg[0]+(e[0]-tg[0])*k,z=tg[2]+(e[2]-tg[2])*k;let hit=false;for(const b of bxAt(x,z))if(x>b[0]-.35&&x<b[2]+.35&&z>b[1]-.35&&z<b[3]+.35){hit=true;break}if(hit){const kk=Math.max(.08,k-.06);e=[tg[0]+(e[0]-tg[0])*kk,tg[1]+(e[1]-tg[1])*kk+.4,tg[2]+(e[2]-tg[2])*kk];break}}
  e=camHook(e,tg);if(!eye)eye=e;eye=mixv(eye,e,1-Math.exp(-FDT*(BT?3.5:(OPT.smooth||14))));const V=look(eye,tg),PR=persp((OPT.fov||57)*Math.PI/180,w/h,.3,(OPT.dist||340)+220),VP=mul(PR,V);
  // ombres
  const shOn=OPT.shadows&&SH.ok&&!OPT.low&&LT.L[1]>.08&&!INSIDE;let LVP=ID;render.sf=(render.sf||0)+1;const shSkip=shOn&&RU.LVPs&&!BT&&FDT<1/90&&render.sf%2===1&&render.sx!=null&&Math.hypot(pl.x-render.sx,pl.z-render.sz)<.6;if(shSkip)LVP=RU.LVPs;
  if(shOn&&!shSkip){render.sx=pl.x;render.sz=pl.z;const R=70,cc=BT?[BT.C[0],ground(BT.C[0],BT.C[1]),BT.C[1]]:[pl.x,pl.y,pl.z],c=[Math.round(cc[0]/2)*2,cc[1],Math.round(cc[2]/2)*2],le=[c[0]+LT.L[0]*200,c[1]+LT.L[1]*200,c[2]+LT.L[2]*200];LVP=mul(ortho(-R,R,-R,R,20,400),look(le,c));
    gl.bindFramebuffer(gl.FRAMEBUFFER,SH.fb);gl.viewport(0,0,SH.size,SH.size);gl.clearColor(1,1,1,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.useProgram(PD.p);attribs(false);gl.uniformMatrix4fv(PD.u.LVP,false,LVP);RU.LVPs=LVP;
    for(const c2 of STATIC)if(Math.hypot(c2.x-c[0],c2.z-c[2])<R+60)drawDepth(c2.m,ID);drawTerrain(eye,null,1,0,true,[c[0],c[1],c[2],R]);if(INST)for(const v of VEG){if(!v.tree)continue;for(const ch of v.chunks)if(Math.hypot(ch.x-c[0],ch.z-c[2])<R+60)drawInst(v.m,ch.buf,ch.n,true)}drawActors(true,t);gl.bindFramebuffer(gl.FRAMEBUFFER,null)}
  gl.viewport(0,0,cv.width,cv.height);gl.clearColor(LT.hor[0],LT.hor[1],LT.hor[2],1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);
  // ciel
  gl.useProgram(PS.p);attribs(false);gl.bindBuffer(gl.ARRAY_BUFFER,skyBuf);gl.vertexAttribPointer(0,2,gl.FLOAT,false,8,0);const su=PS.u;
  gl.uniformMatrix4fv(su.IVP,false,inv(VP));gl.uniform3fv(su.Cam,eye);gl.uniform3fv(su.Top,LT.top);gl.uniform3fv(su.Hor,LT.hor);gl.uniform3fv(su.SunD,LT.moon?LT.L:LT.sunD);gl.uniform3fv(su.SunC,LT.moon?[.5,.55,.7]:LT.sunC);gl.uniform1f(su.Night,LT.night);gl.uniform1f(su.Tm,t);gl.uniform1f(su.Sty,OPT.style!==false?1:0);
  gl.depthMask(false);gl.drawArrays(gl.TRIANGLES,0,3);gl.depthMask(true);
  // scène
  gl.useProgram(PM.p);attribs(true);const u=PM.u;gl.uniformMatrix4fv(u.VP,false,VP);gl.uniformMatrix4fv(u.LVP,false,LVP);gl.uniform3fv(u.Sun,LT.L);gl.uniform3fv(u.SunC,LT.sunC);gl.uniform3fv(u.Amb,LT.amb);gl.uniform3fv(u.Gnd,LT.gnd);
  gl.uniform3fv(u.Fog,LT.hor);gl.uniform3fv(u.Cam,eye);const far=OPT.dist||(OPT.low?230:340);gl.uniform2f(u.FR,far*.3*wxFog(),far*wxFog());gl.uniform1f(u.Tm,t);gl.uniform1f(u.Night,LT.night);gl.uniform1f(u.ShOn,shOn?1:0);RU={VP,LVP,Sun:LT.L,SunC:LT.sunC,Amb:LT.amb,Gnd:LT.gnd,Fog:LT.hor,Cam:eye,FR:[far*.3*wxFog(),far*wxFog()],ShOn:shOn?1:0};if(u.Sty)gl.uniform1f(u.Sty,OPT.style!==false&&!INSIDE&&!(typeof STUDIO!=='undefined'&&STUDIO)?1:0);
  gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,SH.tex||null);gl.uniform1i(u.Sh,0);
  const vd=[tg[0]-eye[0],tg[2]-eye[2]],vl=Math.hypot(...vd)||1;
  for(const c2 of STATIC){const dx=c2.x-eye[0],dz=c2.z-eye[2],d=Math.hypot(dx,dz);if(d>far+60)continue;if(d>80&&(dx*vd[0]+dz*vd[1])/(d*vl)<.35)continue;drawMesh(c2.m,ID)}
  drawTerrain(eye,vd,vl,far,false);
  if(INST)for(const v of VEG){const lim=v.small?(OPT.low?70:120):v.prop?Math.min(far,220):far+80;for(const ch of v.chunks){const dx=ch.x-eye[0],dz=ch.z-eye[2],d=Math.hypot(dx,dz);if(d>lim)continue;if(d>170&&(dx*vd[0]+dz*vd[1])/(d*vl)<.3)continue;drawInst(v.lod&&d>190?v.lod:v.m,ch.buf,ch.n,false)}}
  drawMesh(WATER,ID,ONE,0,true);drawTerrainWater(eye,far);drawActors(false,t);if(BT)bLabels(VP,w,h);
  // étiquettes
  labelEls.forEach(Lb=>{const o=Lb.n||Lb.s;if(Lb.n&&!npcVisible(Lb.n)){Lb.el.style.display="none";return}const x=o.x,z=o.z,y=Lb.n?ground(x,z)+(Lb.n.portal?6.4:2.5):o.y,d=Math.hypot(x-pl.x,z-pl.z),mk=Lb.n?mark(Lb.n):"",max=Lb.n?(mk?60:16):Lb.s.small?22:130;
    if(d>max||busy()){Lb.el.style.display="none";return}const c=[VP[0]*x+VP[4]*y+VP[8]*z+VP[12],VP[1]*x+VP[5]*y+VP[9]*z+VP[13],VP[3]*x+VP[7]*y+VP[11]*z+VP[15]];
    if(c[2]<=.1){Lb.el.style.display="none";return}Lb.el.style.display="block";Lb.el.style.left=((c[0]/c[2])*.5+.5)*w+"px";Lb.el.style.top=(1-((c[1]/c[2])*.5+.5))*h+"px";
    if(Lb.n){const nm=d<16&&OPT.names!==false,key=mk+nm;if(Lb.k!==key){Lb.k=key;Lb.el.innerHTML=(mk?'<i class="'+(mk==="?"?"q":mk==="i"?"s":"")+'">'+(mk==="i"?"!":mk)+"</i>":"")+(nm?esc(Lb.n.n):"")}}});
  titleLabel(VP,w,h);wxDraw();{const nm=performance.now();if(nm-(drawMinimap.t||0)>110){drawMinimap.t=nm;drawMinimap()}}const TT=OPT.tod==="cycle"?P.time:(+OPT.tod)/24,hh=Math.floor(TT*24),mm=Math.floor((TT*24-hh)*60);$("clock").textContent=(hh<10?"0":"")+hh+":"+(mm<10?"0":"")+mm}
function drawActors(sp,t){const tint=null,R=sp?70:(OPT.low?90:130),fwx=Math.sin(cam.yaw),fwz=-Math.cos(cam.yaw),ex=eye?eye[0]:pl.x,ez=eye?eye[2]:pl.z,vis=(x,z)=>{if(sp||BT)return true;const dx=x-ex,dz=z-ez,d=Math.hypot(dx,dz);return d<16||(dx*fwx+dz*fwz)/d>.3};if(BT){bDraw(sp,t)}
  NPCS.forEach(n=>{if(STY&&Math.hypot(n.x-pl.x,n.z-pl.z)<9)return;if(Math.abs(n.x-pl.x)>=R||Math.abs(n.z-pl.z)>=R||!vis(n.x,n.z)||!npcVisible(n)||Math.hypot(n.x-pl.x,n.z-pl.z)>=R)return;if(n.portal){if(!sp)drawMesh(portalM,mdl(n.x,ground(n.x,n.z),n.z,t*.6,1+Math.sin(t*2)*.05),ONE,.6);return}n.parts&&drawChar((typeof v13npc==="function"&&v13npc(n))||n.parts,n.x,ground(n.x,n.z),n.z,n.ry,n.small?.72:1,n.wk||0,tint,0,sp)});
  drawExtra(sp,t);if(!BT){if(!BOAT.on)followers.forEach(f=>drawChar(f.parts,f.x,ground(f.x,f.z),f.z,f.ry,1,f.mv?f.walk:0,tint,0,sp));
    if(pl.mounted&&typeof drawMounted==="function")drawMounted(sp,t);else{drawChar(heroParts,pl.x,pl.y+pl.jy,pl.z,pl.ry,1,pl.mv&&!pl.air?pl.walk:0,tint,.03,sp);if(!sp)heroOrbs(heroParts,t)}}
  for(const m of mons)if(m.alive&&Math.abs(m.x-pl.x)<R&&Math.abs(m.z-pl.z)<R&&Math.hypot(m.x-pl.x,m.z-pl.z)<R&&vis(m.x,m.z)&&!(BT&&(m===BT.src.mon||Math.hypot(m.x-BT.C[0],m.z-BT.C[1])<30))){const s=K[m.k],hov=s.s==="ghost"||s.s==="wyvern"?.5+Math.sin(t*3+m.ph)*.3:Math.abs(Math.sin(t*6+m.ph))*.12,mg=MON[m.k],sc=(s.sz||1)*1.1;
    if(mg.parts)drawChar(mg.parts,m.x,ground(m.x,m.z)+hov,m.z,m.ry,sc,t*8+m.ph,null,0,sp);else if(sp)drawDepth(mg.m,mdl(m.x,ground(m.x,m.z)+hov,m.z,m.ry,sc));else drawMesh(mg.m,mdl(m.x,ground(m.x,m.z)+hov,m.z,m.ry,sc))}
  for(const k in BOSS)if(bossVisible(k)&&Math.hypot(BOSS[k].x-pl.x,BOSS[k].z-pl.z)<R){const b=BOSS[k],s=K[k],ry=Math.atan2(-(pl.x-b.x),-(pl.z-b.z)),hov=s.s==="wyvern"||s.s==="ghost"?1+Math.sin(t*2)*.5:0,mg=MON[k],y=ground(b.x,b.z)+hov;
    if(mg.parts)drawChar(mg.parts,b.x,y,b.z,ry,s.sz,0,null,.05,sp);else if(sp)drawDepth(mg.m,mdl(b.x,y,b.z,ry,s.sz));else drawMesh(mg.m,mdl(b.x,y,b.z,ry,s.sz),ONE,.05+Math.sin(t*3)*.05)}
  if(sp)return;CHESTS.forEach((c,i)=>{if(Math.hypot(c[0]-pl.x,c[1]-pl.z)<110)drawMesh(P.chests.includes(i)?chestO:chestM,mdl(c[0],ground(c[0],c[1]),c[1],c[0]*.1,1.1))});
  SHARDS.forEach((s,i)=>{if(!P.shards.includes(i)&&Math.hypot(s[0]-pl.x,s[1]-pl.z)<110)drawMesh(shardM,mdl(s[0],ground(s[0],s[1])+1+Math.sin(t*2+i)*.2,s[1],t*1.5+i,1),ONE,.55)})}
function drawMinimap(){if(!OPT.minimap||INSIDE||!areaAt(pl.x).img)return;const A=areaAt(pl.x),MMS=A.mms||4,X0=A.x0,Z0=A.z0,c=$("mm"),x=c.getContext("2d"),W2=c.width,H2=c.height,S=1.4*MMS/4*.8,cx=(pl.x-X0)/MMS,cz=(pl.z-Z0)/MMS;x.fillStyle=A.id==="edolas"?"#2a1440":"#1a3a5a";x.fillRect(0,0,W2,H2);
  x.save();x.translate(W2/2,H2/2);x.scale(S,S);x.translate(-cx,-cz);x.imageSmoothingEnabled=true;x.drawImage(A.img,0,0);
  NPCS.forEach(n=>{const m=mark(n);if(!m||areaAt(n.x)!==A)return;x.fillStyle=m==="?"?"#4ee0a8":m==="!"?"#ffc94a":"#d8e0e8";x.fillRect((n.x-X0)/MMS-1.2,(n.z-Z0)/MMS-1.2,2.4,2.4)});
  actives().forEach(id=>{const p=stepPos(id);if(p&&areaAt(p[0])===A)star(x,(p[0]-X0)/MMS,(p[1]-Z0)/MMS,Q[id].main?4.2:3,Q[id].main?"#ffd84a":"#e0e8f0")});
  const nm=nextMain();if(nm&&!actives().some(id=>Q[id].main)){const n=npcBy(Q[nm].g);if(areaAt(n.x)===A)star(x,(n.x-X0)/MMS,(n.z-Z0)/MMS,4.2,"#ffd84a")}x.restore();
  const a=W2/2,b=H2/2;x.save();x.translate(a,b);x.fillStyle="#ffffff22";x.beginPath();x.moveTo(0,0);x.arc(0,0,34,-cam.yaw-Math.PI/2-.5,-cam.yaw-Math.PI/2+.5);x.closePath();void 0;x.restore();
  x.save();x.translate(a,b);{const cy=cam.yaw;x.rotate(cy);x.fillStyle="#ffffff26";x.beginPath();x.moveTo(0,0);x.lineTo(-20,-34);x.lineTo(20,-34);x.closePath();x.fill()}x.restore();
  x.save();x.translate(a,b);x.rotate(-pl.ry);x.fillStyle="#ff3b5c";x.strokeStyle="#fff";x.lineWidth=1.8;x.beginPath();x.moveTo(0,-10);x.lineTo(7,8);x.lineTo(0,3);x.lineTo(-7,8);x.closePath();x.fill();x.stroke();x.restore();
  const dy=Math.sin(cam.yaw),dx=Math.cos(cam.yaw);x.fillStyle="#fff";x.font="bold 11px Nunito,sans-serif";x.textAlign="center";x.fillText("N",W2/2,11)}
let last=performance.now(),acc=0,FDT=.016;
function loop(ts){if(OPT.fpscap&&ts-(loop.r||0)<1000/OPT.fpscap-2){requestAnimationFrame(loop);return}loop.r=ts;const dt=Math.min(.05,(ts-last)/1000);last=ts;FDT=Math.min(.25,(ts-(loop.l||ts))/1000)||.016;loop.l=ts;if(P&&built&&$("vPlay").classList.contains("on")){update(dt);if(BT)bUpdate(dt);streamTick(BT?BT.C[0]:pl.x,BT?BT.C[1]:pl.z,BT?2:5);render();fpsTick();acc+=dt;if(acc>.5){acc=0;hud()}}requestAnimationFrame(loop)}

/* ===== Écrans ===== */
function show(v){document.querySelectorAll(".view").forEach(x=>x.classList.toggle("on",x.id===v));if(v==="vTitle")$("bCont").disabled=!store.get("ft4-save");if(v==="vQuiz")qBoard();window.scrollTo({top:0})}
document.querySelectorAll("[data-go]").forEach(b=>b.onclick=()=>{click();show(b.dataset.go)});
let pickE="tenebres";
function rElems(){$("elems").innerHTML=Object.entries(E).map(([k,e])=>'<button class="el" style="--a:'+e.a+";--b:"+e.b+'" data-e="'+k+'" aria-pressed="'+(k===pickE)+'"><i></i>'+e.name+"</button>").join("");$("elinfo").textContent=E[pickE].info;$("elems").querySelectorAll(".el").forEach(b=>b.onclick=()=>{pickE=b.dataset.e;click();rElems()})}
$("bNew").onclick=()=>{click();$("bStart").textContent=store.get("ft4-save")?"Partir (remplace l'ancienne partie)":"Partir à l'aventure";rElems();show("vNew");$("nm").focus()};
$("bHow").onclick=()=>{click();show("vHow")};$("bQuiz").onclick=()=>{click();show("vQuiz")};
function setSnd(){if($("bSnd"))$("bSnd").textContent="Son : "+(OPT.sound?"activé":"coupé")}$("bSnd").onclick=()=>{OPT.sound=!OPT.sound;saveOpt();setSnd();click()};setSnd();
$("bStart").onclick=()=>{const nm=$("nm").value.trim()||"Mage";P={v:4,name:nm.slice(0,12),elem:pickE,lvl:1,xp:0,jw:200,items:{potion:5,ether:2,plume:1},q:{},boss:{},team:[{id:"hero",hp:0,mp:0}],gear:{hero:{a:0,t:0}},shards:[],chests:[],disc:["magnolia"],time:.32,pos:{x:-3,z:-11.2}};
  teamFull();begin(true)};
$("bCont").onclick=()=>{const s=store.get("ft4-save");if(!s)return;P=s;["items","q","boss","gear"].forEach(k=>P[k]=P[k]||{});["shards","chests","disc"].forEach(k=>P[k]=P[k]||[]);if(P.time==null)P.time=.32;if(!E[P.elem])P.elem="feu";lastInn=P.lastInn||null;begin(false)};
function begin(fresh){click();toggleFsOnStart();show("vPlay");const ld=$("loading");
  const go=()=>{if(!built){SH.size=OPT.shq===2?4096:2048;if(!initGL(cvs)){$("nogl").classList.add("on");ld.classList.remove("on");return}buildWorld3D(OPT.low);buildEntities();buildLabels();buildMapImage();built=true}
    D=null;BT=null;panel=false;rDlg();$("bt").classList.remove("on");$("panel").classList.remove("on");hideWorldUI(false);
    heroParts=heroModel();followers=[];pl.x=P.pos?P.pos.x:TOWN.magnolia.x;pl.z=P.pos?P.pos.z:TOWN.magnolia.z-6;pl.ry=0;cam.yaw=0;eye=null;P.team.forEach(t=>{if(t.id!=="hero")addFollower(t.id)});placeFollowers();streamTick(pl.x,pl.z,1e9);lastReg="";grace=3;hud();applyOpt();ld.classList.remove("on");
    $("hint").textContent=touch?"Joystick : bouger · glisser : caméra · A : parler":"ZQSD : bouger · souris : caméra · Espace : sauter · Maj : courir · E : parler · J : journal · I : équipe · M : carte · Tab : quêtes · Échap : menu";
    if(fresh){save();say("Magnélia",["Bienvenue à Magnélia, "+P.name+" ! Tu arrives devant la guilde la plus bruyante de Fiora.","Bouge la souris pour tourner la caméra, ZQSD pour marcher, Espace pour sauter, E pour parler. Va parler à la réceptionniste devant la guilde : le « ! » doré au-dessus de sa tête.","Les « ! » argentés signalent des quêtes secondaires. Ton suivi de quêtes est à droite de l'écran."])}};
  if(!built){ld.classList.add("on");setTimeout(go,60)}else go()}
function toggleFsOnStart(){if(!document.fullscreenElement&&!isApp)toggleFs()}
