/* ===== Améliorations : combats, missions, talents, forge, équipe, cristaux, monde vivant, activités, confort, musique ===== */
{const st=document.createElement("style");st.textContent=`
.ugbar{position:fixed;left:50%;bottom:128px;transform:translateX(-50%);z-index:40;display:flex;align-items:center;gap:8px;padding:5px 12px;border-radius:14px;background:rgba(14,12,28,.72);color:#ffe9a8;font:700 12px system-ui;pointer-events:none}
.ugbar span{display:block;width:200px;height:9px;border-radius:6px;background:rgba(255,255,255,.14);overflow:hidden}.ugbar i{display:block;height:100%;width:0;background:linear-gradient(90deg,#ff9a3a,#ffd84a,#fff6c8);transition:width .3s}
.ugbar.full{box-shadow:0 0 18px #ffd84a;animation:ugp 1s infinite}@keyframes ugp{50%{box-shadow:0 0 4px #ffd84a}}
body.cine .lbx,body.talkcam .lbx{position:fixed;left:0;right:0;height:9vh;background:#000;z-index:60;pointer-events:none}.lbx.t{top:0}.lbx.b{bottom:0}.lbx{display:none}body.cine .lbx,body.talkcam .lbx{display:block}body.talkcam .lbx{height:6vh}
body.cine #dlg,body.cine .hud,body.cine #mm,body.cine .hotbar,body.cine .zonebar,body.cine .tuto,body.cine #qside{visibility:hidden}
.cinetxt{position:fixed;left:0;right:0;bottom:14vh;text-align:center;z-index:61;color:#fff;font:600 24px Georgia,serif;text-shadow:0 2px 8px #000;opacity:0;transition:opacity .8s;pointer-events:none}.cinetxt.on{opacity:1}
.cineskip{position:fixed;right:18px;top:11vh;z-index:61;color:#ddd;font:12px system-ui;opacity:.8;pointer-events:none}
.mlist{display:flex;flex-direction:column;gap:8px}.mcard{display:flex;gap:10px;align-items:center;padding:9px 11px;border-radius:12px;background:rgba(255,255,255,.06);border:1px solid rgba(255,255,255,.1)}
.mcard b.rk{display:inline-grid;place-items:center;width:30px;height:30px;border-radius:8px;font:800 15px system-ui;background:#3a3a5a;color:#fff;flex:none}.mcard .tx{flex:1;font-size:13px}.mcard .tx small{display:block;opacity:.7}
.mcard button,.pbtn{padding:6px 11px;border-radius:9px;border:0;background:#c9a24a;color:#1a1208;font-weight:700;cursor:pointer}.mcard button:disabled,.pbtn:disabled{opacity:.4;cursor:default}
.rkD{background:#5a8a5a!important}.rkC{background:#3a7ad8!important}.rkB{background:#8a4ad8!important}.rkA{background:#d8702a!important}.rkS{background:#c02a3a!important}
.tal{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:10px}.tal div{padding:10px;border-radius:12px;background:rgba(255,255,255,.06)}.tal h4{margin:0 0 4px}.tal .pips{letter-spacing:2px;color:#ffd84a}
.misbox{position:fixed;right:12px;z-index:30;max-width:260px;padding:7px 10px;border-radius:10px;background:rgba(14,12,28,.62);color:#eee;font:12px system-ui;pointer-events:none}.misbox b{color:#ffd84a}
.evchip{position:fixed;left:50%;top:44px;transform:translateX(-50%);z-index:30;padding:4px 12px;border-radius:12px;background:rgba(201,162,74,.9);color:#1a1208;font:700 12px system-ui;pointer-events:none}
.fishg{position:fixed;left:50%;bottom:22vh;transform:translateX(-50%);z-index:70;width:320px;padding:12px;border-radius:14px;background:rgba(14,12,28,.85);color:#fff;font:13px system-ui;text-align:center}
.fishg .tr{position:relative;height:18px;margin:10px 0;border-radius:9px;background:#24304a;overflow:hidden}.fishg .ok{position:absolute;top:0;bottom:0;background:#3ab06a}.fishg .cur{position:absolute;top:-2px;bottom:-2px;width:5px;background:#fff;border-radius:3px}
.racehud{position:fixed;left:50%;top:92px;transform:translateX(-50%);z-index:30;padding:5px 14px;border-radius:12px;background:rgba(14,40,80,.8);color:#fff;font:700 14px system-ui;pointer-events:none}`;document.head.appendChild(st);
  for(const c of["t","b"]){const d=document.createElement("div");d.className="lbx "+c;document.body.appendChild(d)}}
const hourNow=()=>Math.floor((OPT.tod==="cycle"?P.time:+OPT.tod/24)*24)%24;

/* ================= 1. COMBATS ================= */
const ULT={hero:"Rugissement du dragon",mina:"Lumière des fées",kaito:"Cataclysme de roc",sora:"Ouragan céleste",lioren:"Ère glaciaire",mistigri:"Max Speed"};
function ugDraw(){let e=$("ugBar");if(!e){e=document.createElement("div");e.id="ugBar";e.className="ugbar";e.innerHTML="<small>Jauge ultime</small><span><i></i></span><small id='ugV'>0 %</small>";document.body.appendChild(e)}
  e.style.display=BT&&!BT.over?"":"none";if(BT){const v=Math.floor(BT.ug||0);e.querySelector("i").style.width=v+"%";$("ugV").textContent=v>=100?"PRÊTE !":v+" %";e.classList.toggle("full",v>=100)}}
function ugAdd(v){if(!BT)return;BT.ug=clamp((BT.ug||0)+v,0,100);ugDraw()}
function knock(t){if(t.kb||t.hp<=0||!BT)return;t.kb=1;const op=t.side==="foe"?BT.team:BT.foes;let cx=0,cz=0,n=0;op.forEach(u=>{cx+=u.hx;cz+=u.hz;n++});if(!n){t.kb=0;return}cx/=n;cz/=n;
  let dx=t.hx-cx,dz=t.hz-cz;const l=Math.hypot(dx,dz)||1;dx/=l;dz/=l;const ox=t.ox||0,oz=t.oz||0;tween(.26,k=>{const s=Math.sin(k*Math.PI)*.45;t.ox=ox+dx*s;t.oz=oz+dz*s}).then(()=>{t.ox=ox;t.oz=oz;t.kb=0})}
{const _d=damage;damage=function(t,d,cls){const b=t.hp;_d(t,d,cls);if(!BT)return;const r=b-t.hp;if(r>0){ugAdd(t.side==="foe"?r/t.max*(t.boss?110:55)*(EVT.on==="lune"?1.5:1):r/t.max*40);if(t.hp>0)knock(t)}
  if(t.side==="foe"&&t.boss&&t.k!=="nox"&&!t.p2&&t.hp>0&&t.hp<=t.max*.5){t.p2=1;t.atk*=1.2;t.spd*=1.15;setTimeout(()=>{if(!BT)return;banner(t.n+" entre en rage !","red");BT.camShake=.9;sfx.hurt();const p=upos(t);p[1]+=t.h*t.sc*.5;flashSphere(p,ELC.foe,3.6,.7);burst(p,ELC.foe,40,9,.18)},420)}}}
{const _f=foeAct;foeAct=function(f){if(f.p2&&f.boss){f.pc=(f.pc||0)+1;f.acts=f.pc%2===0?2:0}return _f(f)}}
{const _s=startBattle;startBattle=function(){const r=_s.apply(this,arguments);if(BT){BT.ug=EVT.on==="lune"?50:0;ugDraw()}return r}}
const bestPartner=a=>BT.team.filter(u=>u.hp>0&&u!==a).sort((x,y)=>y.mag-x.mag)[0];
openCmd=function(a){const sp=spells(a.id);BT.focus=a;const ug=BT.ug||0,pt=bestPartner(a);
  menu("À toi de jouer",[{ic:"atk",t:"Attaque",s:"physique",f:()=>pickTarget(a,BT.foes,false,t=>actAttack(a,t),()=>openCmd(a))},{ic:"mag",t:"Magie",s:a.mp+" PM",off:!sp.length,f:()=>magicMenu(a)},
    {ic:"mag",t:"Magie ultime",s:ug>=100?(ULT[a.id]||"Prête"):Math.floor(ug)+" %",off:ug<100,f:()=>actUltimate(a)},{ic:"atk",t:"Union magique",s:pt?"avec "+pt.n:"seul(e)",off:ug<100||!pt,f:()=>actUnion(a,pt)},
    {ic:"obj",t:"Objets",f:()=>itemMenu(a)},{ic:"def",t:"Défense",s:"dégâts ÷ 2",f:()=>actGuard(a)},{ic:"run",t:"Fuite",off:BT.foes.some(u=>u.boss),f:()=>actFlee(a)}])};
const elOf=id=>{const s=(TEAM[id].sp||spells(id)).find(x=>x.el&&x.pw);return s?s.el:"celeste"};
async function chargeFX(a,col,n){const ap=upos(a);for(let i=0;i<(n||30);i++){const an=i/(n||30)*6.283;BT.fx.push({x:ap[0]+Math.cos(an)*1.6,y:ap[1]+.2,z:ap[2]+Math.sin(an)*1.6,vx:-Math.cos(an)*1.4,vy:2.4,vz:-Math.sin(an)*1.4,life:.9,max:.9,col,s:.14,g:0})}
  ap[1]+=1.2;flashSphere(ap,col,2.2,.6);await wait(.8)}
async function actUltimate(a){BT.ug=0;ugDraw();BT.focus=a;const nm=ULT[a.id]||"Magie ultime",el=a.id==="mina"?"celeste":elOf(a.id),col=ELC[el]||ELC.phys;banner("Magie ultime : "+nm+" !","gold");sfx.spell();BT.camShake=.4;await chargeFX(a,col,36);
  if(a.id==="mina"){BT.team.forEach(u=>{const p=upos(u);sparkle(p,ELC.heal);if(u.hp<=0){u.hp=Math.round(u.max*.6);u.ct=100/u.spd;popNum(u,"Debout !","heal")}else{const v=u.max-u.hp;u.hp=u.max;popNum(u,"+"+v,"heal")}});sfx.heal();rParty();await wait(.4)}
  const ap=upos(a);ap[1]+=1.4;const pw=a.id==="mina"?1.8:a.id==="mistigri"?2.6:3.4;
  await Promise.all(BT.foes.filter(t=>t.hp>0).map((t,i)=>{const tp=upos(t);tp[1]+=t.h*t.sc*.5;return wait(i*.12).then(()=>projectile(ap,tp,col,.5)).then(()=>{const wk=isWeak(t,el),d=Math.max(1,Math.round((Math.max(a.mag,a.atk)*pw*rf(.95,1.05)-t.def*.3)*(wk?1.5:1)));flashSphere(tp,col,3.2+t.sc,.5);burst(tp,col,34,9,.2);damage(t,d,wk?"weak":"crit")})}));
  if(a.id==="mistigri"){BT.haste=4;banner("L'équipe file à toute vitesse !","spell")}BT.camShake=1.1;sfx.hit();await wait(.7);afterAct(a,1.1)}
async function actUnion(a,b){if(!b)return openCmd(a);BT.ug=0;ugDraw();BT.focus=a;const c1=ELC[elOf(a.id)]||ELC.phys,c2=ELC[elOf(b.id)]||ELC.spell||c1;banner("Union magique : "+a.n+" & "+b.n+" !","gold");sfx.spell();
  await Promise.all([chargeFX(a,c1,24),chargeFX(b,c2,24)]);const al=BT.foes.filter(t=>t.hp>0);if(!al.length)return afterAct(a,1);let cx=0,cz=0;al.forEach(t=>{const p=upos(t);cx+=p[0];cz+=p[2]});cx/=al.length;cz/=al.length;const C=[cx,ground(cx,cz)+5,cz];
  const pa=upos(a),pb=upos(b);pa[1]+=1.4;pb[1]+=1.4;await Promise.all([projectile(pa,C,c1,.55),projectile(pb,C,c2,.55)]);flashSphere(C,c1,5,.7);flashSphere(C,c2,3.5,.9);burst(C,c1,60,12,.2);BT.camShake=1.3;sfx.hit();await wait(.25);
  for(const t of al){const tp=upos(t);tp[1]+=t.h*t.sc*.5;const d=Math.max(1,Math.round(((a.mag+b.mag)*1.75+(a.atk+b.atk)*.5)*rf(.95,1.05)-t.def*.3));burst(tp,c2,22,7,.16);damage(t,d,"crit")}
  b.ct+=100/b.spd*.5;await wait(.8);afterAct(a,1.2)}
{const _eb=endBattle;endBattle=function(res){_eb(res);ugDraw()}}

/* matériaux de forge */
const MATN={beast:"Croc",golem:"Minerai",ghost:"Ectoplasme",demon:"Corne démoniaque",knight:"Acier runique",wyvern:"Écaille",bandit:"Tissu enchanté"};
const matOf=k=>MATN[K[k].s]||"Éclat magique";
{const _v=victory;victory=function(){const fo=BT.foes.slice();_v();P.mat=P.mat||{};const got={};for(const f of fo){const m=matOf(f.k),n=f.boss?3:Math.random()<.55?1:0;if(n){P.mat[m]=(P.mat[m]||0)+n;got[m]=(got[m]||0)+n}if(f.boss){P.mat["Éclat magique"]=(P.mat["Éclat magique"]||0)+2;got["Éclat magique"]=(got["Éclat magique"]||0)+2}}
  const s=Object.entries(got).map(([k,v])=>v+" × "+k).join(", ");if(s){const r=$("bRes");if(r){const c=r.querySelector(".card");if(c){const p=document.createElement("p");p.innerHTML="⚒️ Matériaux : <b>"+esc(s)+"</b>";c.insertBefore(p,c.querySelector("button"))}}}}}
{const _g=gainXP;gainXP=function(x){return _g(EVT.on==="etoiles"?Math.round(x*1.5):x)}}

/* ================= 2. ÉVÉNEMENTS DU MONDE ================= */
const EVT={on:null,until:0,next:performance.now()+6*60000};
const EVD={etoiles:["Pluie d'étoiles filantes !","XP des combats × 1,5 pendant 4 minutes"],lune:["La lune bleue se lève…","La jauge ultime se remplit plus vite et commence à 50 %"],fete:["Fête à la guilde !","Toute l'équipe récupère ses forces"],marche:["Jour de marché","Les marchands ambulants offrent des matériaux"]};
function evtTick(){const t=performance.now();if(!P||!built||!$("vPlay").classList.contains("on"))return;let c=$("evC");if(!c){c=document.createElement("div");c.id="evC";c.className="evchip";document.body.appendChild(c)}
  if(EVT.on&&t>EVT.until)EVT.on=null;c.style.display=EVT.on&&!BT?"":"none";if(EVT.on)c.textContent="✨ "+EVD[EVT.on][0]+" · "+Math.ceil((EVT.until-t)/60000)+" min";
  if(!EVT.on&&t>EVT.next&&!BT&&!D&&!INSIDE){const k=["etoiles","lune","fete","marche"][Math.random()*4|0];EVT.on=k;EVT.until=t+4*60000;EVT.next=t+(9+Math.random()*7)*60000;banner(EVD[k][0],"gold");toast(EVD[k][1],"gold");
    if(k==="fete"){P.team.forEach(m=>{m.hp=mhp(m.id);m.mp=mmp(m.id)});hud();EVT.until=t+20000}if(k==="marche"){P.mat=P.mat||{};const m=Object.values(MATN)[Math.random()*7|0];P.mat[m]=(P.mat[m]||0)+3;toast("Un marchand t'offre 3 × "+m);EVT.until=t+20000}}}
setInterval(evtTick,1000);

/* ================= 3. TALENTS ================= */
const TAL=[["f","Force","+4 % d'attaque par rang (héros)"],["a","Arcane","+4 % de magie et de PM par rang (héros)"],["g","Garde","+3 % de défense et de PV par rang (héros)"],["v","Vitesse","+3 % de vitesse par rang (héros)"],["l","Lien de guilde","+2 % à toutes les stats de toute l'équipe par rang"]];
var talP=()=>{const t=P.tal||{};return Math.max(0,P.lvl-1-Object.values(t).reduce((a,b)=>a+b,0))};
function talM(id,k){if(!P||!P.tal)return 1;const t=P.tal;let m=1+(t.l||0)*.02;if(id==="hero"){if(k==="atk")m+=(t.f||0)*.04;if(k==="mag"||k==="mp")m+=(t.a||0)*.04;if(k==="def"||k==="hp")m+=(t.g||0)*.03;if(k==="spd")m+=(t.v||0)*.03}return m}
{const _st=stat;stat=function(id,k){return Math.round(_st(id,k)*talM(id,k))}}
{const _ma=mkAlly;mkAlly=function(t,i){const u=_ma(t,i);u.spd*=talM(t.id,"spd");return u}}
function talHTML(){const t=P.tal||(P.tal={}),cl=(CLS[P.cls]||{}).n||"Mage",pts=talP();
  return '<p>Points de talent disponibles : <b>'+pts+'</b> <span class="muted">(1 point par niveau gagné)</span></p><div class="tal">'+TAL.map(([k,n,d])=>{const r=t[k]||0;return"<div><h4>"+n+"</h4><small>"+d+'</small><p class="pips">'+"★".repeat(r)+"☆".repeat(10-r)+"</p>"+(r>=10?"<small>Maîtrise : "+n+" de "+esc(cl)+"</small>":'<button class="pbtn" data-tal="'+k+'"'+(pts<1?" disabled":"")+">+1 rang</button>")+"</div>"}).join("")+
  '</div><p><button class="pbtn" data-tal="reset">Réinitialiser (gratuit)</button></p>'}

/* ================= 4. FORGE ================= */
const FMAT=t=>t<=2?["Croc","Tissu enchanté"]:t<=4?["Écaille","Minerai"]:t<=6?["Acier runique","Ectoplasme"]:["Corne démoniaque","Éclat magique"];
const fCost=n=>({jw:Math.round(((GEAR[n-1]&&GEAR[n-1].p)||60000*(n-6))*.45),m:FMAT(n),q:n*2});
function forgeHTML(){const town=INSIDE||TOWN[region(pl.x,pl.z)];P.mat=P.mat||{};let h='<p>Matériaux : '+(Object.keys(P.mat).length?Object.entries(P.mat).map(([k,v])=>"<b>"+v+"</b> "+esc(k)).join(" · "):"aucun (les monstres en laissent après les combats)")+"</p>";
  if(!town)return h+'<p class="muted">Rends-toi dans une ville ou une guilde pour utiliser une forge.</p>';
  h+='<div class="mlist">';for(const m of P.team){const g=gearOf(m.id);for(const sl of["a","t"]){const cur=g[sl]||0,n=cur+1;if(n>8){h+='<div class="mcard"><div class="tx">'+esc(tName(m.id))+" · "+(sl==="a"?"arme":"tenue")+" au maximum de la forge</div></div>";continue}
    const c=fCost(n),ok=P.jw>=c.jw&&c.m.every(x=>(P.mat[x]||0)>=c.q),nm=sl==="a"?GEAR[n-1].arme:GEAR[n-1].tenue;
    h+='<div class="mcard"><div class="tx"><b>'+esc(tName(m.id))+"</b> · "+esc(nm)+" (rang "+n+")<small>"+fmt(c.jw)+" J · "+c.q+" × "+c.m.join(" + "+c.q+" × ")+'</small></div><button data-forge="'+m.id+":"+sl+'"'+(ok?"":" disabled")+">Forger</button></div>"}}return h+"</div>"}
function doForge(id,sl){const g=P.gear[id]||(P.gear[id]={a:0,t:0}),n=(g[sl]||0)+1,c=fCost(n);if(P.jw<c.jw||!c.m.every(x=>(P.mat[x]||0)>=c.q))return;P.jw-=c.jw;c.m.forEach(x=>P.mat[x]-=c.q);g[sl]=n;sfx.gem&&sfx.gem();toast("Forgé : "+(sl==="a"?GEAR[n-1].arme:GEAR[n-1].tenue),"gold");save();hud()}

/* ================= 5. NOUVEAUX COÉQUIPIERS ================= */
Object.assign(TEAM,{lioren:{name:"Lioren",role:"Mage de glace",hp:L=>48+14*L,mp:L=>16+5.8*L,atk:L=>8+2.9*L,mag:L=>11+3.7*L,def:L=>4+2.3*L,spd:10,col:{c1:"#e8f4ff",b:"#3a7ad8",a:"#c8e8ff",o:"#ffffff"},look:{robe:"#e8f4ff",robe2:"#3a7ad8",hair:"#c8d8e8"},
    sp:[{n:"Aigle de glace",mp:5,lv:1,tg:"one",pw:2,el:"glace"},{n:"Lances de givre",mp:12,lv:1,tg:"all",pw:1.3,el:"glace"},{n:"Bouclier de glace",mp:10,lv:1,tg:"buff"},{n:"Dragon de glace",mp:30,lv:20,tg:"all",pw:2.3,el:"glace"}]},
  mistigri:{name:"Mistigri",role:"Exceed",hp:L=>40+12*L,mp:L=>16+5*L,atk:L=>9+3*L,mag:L=>8+2.8*L,def:L=>3+2*L,spd:14,col:{c1:"#f4f4ff",b:"#3a8ad8",a:"#c8e8ff",o:"#ffffff"},look:{robe:"#3a8ad8",robe2:"#f4f4ff",hair:"#f4f4ff"},
    sp:[{n:"Griffes",mp:3,lv:1,tg:"one",pw:1.8,el:"vent"},{n:"Poisson revigorant",mp:6,lv:1,tg:"ally",heal:.4},{n:"Vol rapide",mp:9,lv:1,tg:"haste"},{n:"Piqué céleste",mp:20,lv:18,tg:"one",pw:3,el:"celeste"}]}});
if(Q.f4)Q.f4.join="lioren";if(Q.x2)Q.x2.join="mistigri";
{const _r=recruit;recruit=function(id){if(P.team.some(t=>t.id===id)||(P.bench||[]).some(t=>t.id===id))return;if(P.team.length>=4){P.bench=P.bench||[];P.bench.push({id,hp:mhp(id),mp:mmp(id)});P.gear[id]=P.gear[id]||{a:0,t:0};toast(tName(id)+" rejoint la réserve (Menu → Formation)","gold");return}return _r(id)}}
function formHTML(){P.bench=P.bench||[];const card=(t,b)=>'<div class="mcard"><div class="tx"><b>'+esc(tName(t.id))+"</b><small>"+esc(TEAM[t.id].role||"")+" · PV "+mhp(t.id)+"</small></div>"+(t.id==="hero"?"<small>chef d'équipe</small>":'<button data-form="'+(b?"in:":"out:")+t.id+'">'+(b?"Faire entrer":"Mettre en réserve")+"</button>")+"</div>";
  return "<h4>Équipe active ("+P.team.length+" / 4)</h4><div class='mlist'>"+P.team.map(t=>card(t,false)).join("")+"</div><h4>Réserve</h4><div class='mlist'>"+(P.bench.length?P.bench.map(t=>card(t,true)).join(""):"<p class='muted'>Personne en réserve. De nouveaux mages peuvent rejoindre ta route au fil des quêtes.</p>")+"</div>"}
function doForm(op,id){P.bench=P.bench||[];if(op==="out"){if(P.team.length<=1)return;const i=P.team.findIndex(t=>t.id===id);if(i<0)return;P.bench.push(P.team.splice(i,1)[0])}else{if(P.team.length>=4)return toast("L'équipe est complète : mets d'abord quelqu'un en réserve");const i=P.bench.findIndex(t=>t.id===id);if(i<0)return;P.team.push(P.bench.splice(i,1)[0])}
  followers=followers.filter(f=>P.team.some(t=>t.id===f.id));P.team.forEach(t=>{if(t.id!=="hero")addFollower(t.id)});placeFollowers();save();hud()}

/* ================= 6. MISSIONS DE GUILDE ================= */
const RKS=[[10,"D"],[20,"C"],[30,"B"],[40,"A"],[999,"S"]],rkOf=l=>RKS.find(r=>l<r[0])[1];
function misGen(){const M=P.mis||(P.mis={act:[],board:[],day:-1,done:0});M.day=P.days||0;M.board=[];const R=rngS((P.days||0)*131+P.lvl*7+((P.name||"").length));
  const zs=Object.keys(ZONES).filter(z=>{const Z=ZONES[z];return Z.kinds&&Z.lv&&!Z.area&&!zoneLocked(z)&&Z.lv[0]<=P.lvl+4&&Z.lv[1]>=P.lvl-12}).sort((a,b)=>Math.abs(ZONES[a].lv[0]-P.lvl)-Math.abs(ZONES[b].lv[0]-P.lvl));
  const npcs=NPCS.filter(n=>n.town&&n.say&&!n.shop&&!n.coach&&!n.boat&&!n.secret&&!n.hidden&&!n.duel&&n.x<IX&&TOWN[n.town]&&!TOWN[n.town].site&&!TOWN[n.town].vil);
  for(let i=0;i<6;i++){const ty=i<3?"hunt":i<5?"deliver":"explore";let m=null;
    if(ty==="hunt"&&zs.length){const z=zs[Math.floor(R()*Math.min(4,zs.length))],Z=ZONES[z],k=Z.kinds[Math.floor(R()*Z.kinds.length)],n=5+Math.floor(R()*6),lv=Z.lv[1];m={ty,z,k,n,c:0,lv,t:"Chasse : "+n+" × "+K[k].n,d:"Dans : "+Z.n}}
    else if(ty==="deliver"&&npcs.length){const n=npcs[Math.floor(R()*npcs.length)],lv=Math.max(3,P.lvl);m={ty,npc:n.id,lv,t:"Livraison pour "+n.n,d:"À "+RN(n.town)+" · un colis scellé de la guilde"}}
    else{const ts=TOWNS.filter(t=>!t.vil&&t.x<IX&&!(P.vis||{})[t.id]&&!zoneLocked(region(t.x+t.r+8,t.z)));const t=ts.length?ts[Math.floor(R()*ts.length)]:TOWNS[Math.floor(R()*TOWNS.length)];m={ty:"explore",town:t.id,lv:Math.max(3,P.lvl),t:"Exploration : "+t.n.split(",")[0],d:"Rends-toi sur place et fais un rapport"}}
    if(!m)continue;m.id="m"+(P.days||0)+"_"+i;m.rk=rkOf(m.lv);const mul=m.ty==="hunt"?1+m.n/8:m.ty==="explore"?1.3:.9;m.jw=Math.round((60+m.lv*m.lv*3)*mul);m.xp=Math.round((20+m.lv*m.lv*2.2)*mul);M.board.push(m)}save()}
function misHTML(){const M=P.mis||(P.mis={act:[],board:[],day:-1,done:0});if(M.day!==(P.days||0)||!M.board.length)misGen();
  const card=(m,a)=>'<div class="mcard"><b class="rk rk'+m.rk+'">'+m.rk+'</b><div class="tx">'+esc(m.t)+(m.ty==="hunt"&&a?" ("+m.c+"/"+m.n+")":"")+"<small>"+esc(m.d)+" · "+fmt(m.jw)+" J · "+fmt(m.xp)+" XP</small></div>"+(a?'<button data-mis="drop:'+m.id+'">Abandonner</button>':'<button data-mis="take:'+m.id+'"'+(M.act.length>=3||M.act.some(x=>x.id===m.id)?" disabled":"")+">Accepter</button>")+"</div>";
  return "<p class='muted'>Le tableau se renouvelle chaque jour du jeu. 3 missions actives au maximum. Missions réussies : <b>"+(M.done||0)+"</b></p><h4>En cours</h4><div class='mlist'>"+(M.act.length?M.act.map(m=>card(m,true)).join(""):"<p class='muted'>Aucune mission en cours.</p>")+"</div><h4>Tableau</h4><div class='mlist'>"+M.board.filter(m=>!M.act.some(x=>x.id===m.id)).map(m=>card(m,false)).join("")+"</div>"}
function misDone(m){const M=P.mis;M.act=M.act.filter(x=>x!==m);M.board=M.board.filter(x=>x.id!==m.id);M.done=(M.done||0)+1;P.jw+=m.jw;const ms=gainXP(m.xp);banner("Mission "+m.rk+" réussie !","gold");toast(m.t+" · +"+fmt(m.jw)+" J, +"+fmt(m.xp)+" XP","gold");ms.forEach(x=>toast(x));if(M.done%5===0){P.items.plume=(P.items.plume||0)+1;toast("Prime de la guilde : 1 Plume du phénix","gold")}checkAch();save();hud();misBox()}
function openBoard(){openPanel('<h3>📋 Tableau des missions</h3><div id="misP">'+misHTML()+'</div><button class="cta" data-x>Fermer</button>');bindMis()}
function bindMis(){const box=$("misP");if(!box)return;box.querySelectorAll("[data-mis]").forEach(b=>b.onclick=()=>{click();const[op,id]=b.dataset.mis.split(":"),M=P.mis;if(op==="take"){const m=M.board.find(x=>x.id===id);if(m&&M.act.length<3){M.act.push(m);toast("Mission acceptée : "+m.t)}}else M.act=M.act.filter(x=>x.id!==id);save();box.innerHTML=misHTML();bindMis();misBox()})}
function misBox(){let b=$("misB");if(!b){b=document.createElement("div");b.id="misB";b.className="misbox";document.body.appendChild(b)}const M=P&&P.mis;const show=M&&M.act.length&&!BT&&!STY&&$("vPlay").classList.contains("on");b.style.display=show?"":"none";if(!show)return;
  const q=$("qside");b.style.top=((q&&q.getBoundingClientRect().bottom)||260)+8+"px";b.innerHTML="<b>Missions</b><br>"+M.act.map(m=>"· "+esc(m.t)+(m.ty==="hunt"?" ("+m.c+"/"+m.n+")":"")).join("<br>")}
setInterval(()=>{if(P&&built)misBox()},1000);
{const _qk=questKill;questKill=function(k,msgs){_qk(k,msgs);const M=P.mis;if(!M)return;for(const m of M.act.slice())if(m.ty==="hunt"&&m.k===k){m.c++;if(m.c>=m.n)misDone(m)}}}

/* ================= 7. CRISTAUX DE TÉLÉPORTATION ET TABLEAUX ================= */
let CRY=[],CRYM=null,BRDM=null;
function cryGeo(){if(CRYM)return CRYM;const g=new Geo();sph(g,T({y:1.9,sy:2.1,w:-1.1}),.75,"#7ae0ff",6,3);sph(g,T({y:1.9,sy:1.4,w:-1.6}),.45,"#e8ffff",6,3);return CRYM=upload(g)}
function brdGeo(){if(BRDM)return BRDM;const g=new Geo();for(const s of[-1,1])box(g,T({x:s*1.1}),.18,2.4,.18,"#6b4a2a");box(g,T({y:1.1}),2.6,1.4,.14,"#8a5a32");for(let i=0;i<6;i++)box(g,T({x:-.8+(i%3)*.8,y:1.25+(i/3|0)*.6,z:.09}),.5,.42,.03,["#f4ecd8","#ffe9a8","#e8f0ff"][i%3]);roof(g,T({y:2.2}),2.9,.7,.4,"#5a3418");return BRDM=upload(g)}
const SKIPT=["edovillage","edocite","camptenro","tombe","ruines","manoir","oakruines","refuge","dragons","tartare","tour"];
function placeCry(){CRY=[];for(const t of TOWNS){if(t.vil||SKIPT.includes(t.id)||t.x>IX)continue;let best=null;
    for(let k=0;k<240&&!best;k++){const a=k*2.39996,r=Math.min(t.r*.9,8+Math.sqrt(k)*2.4),x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;if(ground(x,z)>.4&&!blocked(x,z,2.2)&&!blocked(x+3.2,z,1.6)&&!NPCS.some(n=>Math.hypot(n.x-x,n.z-z)<4))best=[x,z]}
    if(!best)continue;const[x,z]=best;addC(x,z,.9);addC(x+3.2,z,.9);CRY.push({id:t.id,n:t.n.split(",")[0],x,z});
    OUTS.push({x,z,r:2.6,lbl:"Cristal de téléportation",f:()=>tpMenu(t.id)},{x:x+3.2,z,r:2.4,lbl:"Tableau des missions",f:openBoard})}}
function tpMenu(here){P.tp=P.tp||{};P.tp[here]=1;const L=CRY.filter(c=>P.tp[c.id]&&c.id!==here);
  openPanel('<h3>💠 Cristal de téléportation</h3><p class="muted">Touche un cristal dans chaque ville pour l\'ajouter au réseau. Le voyage coûte 30 J.</p><div class="mlist">'+(L.length?L.map(c=>'<div class="mcard"><div class="tx"><b>'+esc(c.n)+'</b></div><button data-tp="'+c.id+'"'+(P.jw<30?" disabled":"")+">Voyager</button></div>").join(""):"<p class='muted'>Aucun autre cristal découvert pour l'instant.</p>")+'</div><button class="cta" data-x>Fermer</button>');
  $("pbox").querySelectorAll("[data-tp]").forEach(b=>b.onclick=()=>{const c=CRY.find(x=>x.id===b.dataset.tp);if(!c||P.jw<30)return;P.jw-=30;closePanel();travel(c.x,c.z+2.6,c.n)})}
setInterval(()=>{if(!P||!built||INSIDE||!CRY.length)return;P.tp=P.tp||{};P.vis=P.vis||{};for(const c of CRY)if(!P.tp[c.id]&&Math.hypot(c.x-pl.x,c.z-pl.z)<16){P.tp[c.id]=1;toast("Cristal de téléportation découvert : "+c.n,"gold");sfx.gem&&sfx.gem()}
  const r=region(pl.x,pl.z);if(TOWN[r]&&!P.vis[r])P.vis[r]=1;const M=P.mis;if(M)for(const m of M.act.slice())if(m.ty==="explore"&&r===m.town)misDone(m);
  /* compteur de jours */
  if(P.lastT!=null&&P.time<P.lastT-.5)P.days=(P.days||0)+1;P.lastT=P.time},500);

/* ================= 8. MONDE VIVANT : PNJ qui marchent, horaires, voix ================= */
let WAND=[];
function initWander(){const giv=new Set(Object.values(Q).map(q=>q.g));WAND=NPCS.filter(n=>n.parts!==undefined||true).filter(n=>n.town&&n.x<IX&&!n.shop&&!n.coach&&!n.inn&&!n.boat&&!n.portal&&!n.secret&&!n.hidden&&!n.duel&&!n.gear&&!n.tailor&&!giv.has(n.id)&&!n.regate);
  for(const n of WAND){n.hx0=n.x;n.hz0=n.z;n.wt=Math.random()*6;const k0=ckk(Math.floor(n.x/8),Math.floor(n.z/8));for(let i=-1;i<=1;i++)for(let j=-1;j<=1;j++){const L=CGR.get(ckk(Math.floor(n.x/8)+i,Math.floor(n.z/8)+j));if(!L)continue;for(let q=L.length-1;q>=0;q--){const o=L[q];if(Math.abs(o.x-n.x)<1e-3&&Math.abs(o.z-n.z)<1e-3&&o.r<1.2)L.splice(q,1)}}}}
function wanderTick(dt){if(!WAND.length||BT)return;for(const n of WAND){if(Math.abs(n.x-pl.x)>110||Math.abs(n.z-pl.z)>110)continue;if((D&&near===n)||Math.hypot(n.x-pl.x,n.z-pl.z)<2.2){n.wk=0;continue}
    if(n.tx==null){n.wt-=dt;n.wk=0;if(n.wt<=0){const a=Math.random()*6.283,r=1+Math.random()*4,x=n.hx0+Math.cos(a)*r,z=n.hz0+Math.sin(a)*r;if(ground(x,z)>.2&&!blocked(x,z,.5)){n.tx=x;n.tz=z}else n.wt=1}continue}
    const dx=n.tx-n.x,dz=n.tz-n.z,d=Math.hypot(dx,dz);if(d<.15){n.tx=null;n.wt=3+Math.random()*7;continue}const s=Math.min(d,1.1*dt),nx=n.x+dx/d*s,nz=n.z+dz/d*s;if(blocked(nx,nz,.4)){n.tx=null;n.wt=2;continue}
    n.x=nx;n.z=nz;n.ry=Math.atan2(-dx,-dz);n.wk=(n.wk||0)+dt*7}}
{const _u=update;update=function(dt){_u(dt);try{wanderTick(dt);raceTick(dt)}catch(e){}}}
{const _t=talk;talk=function(n){if(n&&n.shop&&!n.inn){const h=hourNow();if(h>=22||h<6)return say(n.n,["Désolé, c'est fermé pour la nuit. Reviens à partir de 6 h !"])}
  const M=P.mis;if(n&&M){const m=M.act.find(x=>x.ty==="deliver"&&x.npc===n.id);if(m){say(n.n,["Un colis de la guilde ? Pour moi ? Merci beaucoup, voyageur !"]);return misDone(m)}}
  if(n&&n.regate)return raceTalk(n);
  if(n&&n.x!=null&&!STY){CDLG={n};document.body.classList.add("talkcam")}return _t.apply(this,arguments)}}
/* voix « babillage » des personnages */
const VOX=s=>{let h=0;for(const c of s||"")h=(h*31+c.charCodeAt(0))|0;return 180+Math.abs(h)%260};
{const _r=rDlg;let lastL="";rDlg=function(){_r();if(!D){lastL="";return}const L=D.name+"|"+D.i+"|"+D.ls[D.i];if(L===lastL||OPT.voices===false)return;lastL=L;const f=VOX(D.name),n=Math.min(10,4+(D.ls[D.i]||"").length/14|0);
  for(let i=0;i<n;i++)setTimeout(()=>beep(f*(.85+Math.random()*.35),.05,"triangle",.025),i*55)}}

/* ================= 9. CAMÉRA DE DIALOGUE ET PROLOGUE ================= */
let CDLG=null,CINE=null;
{const _ch=camHook;camHook=function(e,tg){e=_ch(e,tg);
  if(CINE){const t=(performance.now()-CINE.t0)/1000,S=CINE.shots;let i=0,acc=0;while(i<S.length-1&&t>acc+S[i].d){acc+=S[i].d;i++}const s=S[i],k=clamp((t-acc)/s.d,0,1),u=k*k*(3-2*k),mx=(a,b)=>a.map((v,j)=>v+(b[j]-v)*u);
    const T2=mx(s.tg0,s.tg1),E2=mx(s.e0,s.e1);tg[0]=T2[0];tg[1]=T2[1];tg[2]=T2[2];if(CINE.cur!==i){CINE.cur=i;const c=$("cineT");c.classList.remove("on");setTimeout(()=>{c.textContent=s.txt;c.classList.add("on")},250);eye=E2}
    if(t>acc+s.d&&i===S.length-1)cineEnd();return E2}
  if(CDLG){if(!D){CDLG=null;document.body.classList.remove("talkcam");return e}const n=CDLG.n;if(Math.abs(n.x-pl.x)>12||Math.abs(n.z-pl.z)>12)return e;let dx=n.x-pl.x,dz=n.z-pl.z;const l=Math.hypot(dx,dz)||1;dx/=l;dz/=l;
    const m=[(pl.x+n.x)/2,(INSIDE?0:ground((pl.x+n.x)/2,(pl.z+n.z)/2))+1.55,(pl.z+n.z)/2];tg[0]=m[0];tg[1]=m[1];tg[2]=m[2];return[m[0]-dz*3.4-dx*1.2,m[1]+.55,m[2]+dx*3.4-dz*1.2]}
  return e}}
setInterval(()=>{if(!D){CDLG=null;document.body.classList.remove("talkcam")}},150);
function cineStart(){if(CINE||!built)return;const M=TOWN.magnolia,g=(x,z)=>ground(x,z),c=[M.x,M.z],gd=npcBy("doyen")||{x:M.x,z:M.z-20};
  const S=[{d:5.5,txt:"Royaume de Fiora. Ici, la magie fait partie de la vie de tous les jours.",tg0:[c[0],g(c[0],c[1])+6,c[1]],tg1:[c[0],g(c[0],c[1])+4,c[1]],e0:[c[0]-90,70,c[1]+90],e1:[c[0]+40,60,c[1]+110]},
    {d:5,txt:"À Magnélia vit une guilde bruyante, joyeuse… et terriblement puissante.",tg0:[gd.x,g(gd.x,gd.z)+5,gd.z-6],tg1:[gd.x,g(gd.x,gd.z)+7,gd.z-6],e0:[gd.x+18,g(gd.x,gd.z)+7,gd.z+26],e1:[gd.x-14,g(gd.x,gd.z)+9,gd.z+24]},
    {d:5,txt:"Drakaina Tail. Ses mages ne reculent devant rien pour leurs amis.",tg0:[c[0],g(c[0],c[1])+3,c[1]],tg1:[c[0]+20,g(c[0],c[1])+3,c[1]-20],e0:[c[0]-40,30,c[1]-60],e1:[c[0]+60,26,c[1]-70]},
    {d:5,txt:"Guildes rivales, guildes noires, démons et dragons… Fiora t'attend.",tg0:[pl.x,g(pl.x,pl.z)+1.8,pl.z],tg1:[pl.x,g(pl.x,pl.z)+1.8,pl.z],e0:[pl.x+30,g(pl.x,pl.z)+40,pl.z+30],e1:[pl.x+3,g(pl.x,pl.z)+2.6,pl.z+6]}];
  for(const s of S){s.e0[1]=Math.max(s.e0[1],g(s.e0[0],s.e0[2])+8);s.e1[1]=Math.max(s.e1[1],g(s.e1[0],s.e1[2])+2)}
  CINE={t0:performance.now(),shots:S,cur:-1};document.body.classList.add("cine");let tx=$("cineT");if(!tx){tx=document.createElement("div");tx.id="cineT";tx.className="cinetxt";document.body.appendChild(tx);const k=document.createElement("div");k.id="cineK";k.className="cineskip";k.textContent="Appuie sur une touche pour passer";document.body.appendChild(k)}$("cineK").style.display="";
  const skip=e=>{if(CINE&&performance.now()-CINE.t0>600){e.stopImmediatePropagation();e.preventDefault();cineEnd()}};CINE.skip=skip;setTimeout(()=>{document.addEventListener("keydown",skip,true);document.addEventListener("pointerdown",skip,true)},300)}
function cineEnd(){if(!CINE)return;document.removeEventListener("keydown",CINE.skip,true);document.removeEventListener("pointerdown",CINE.skip,true);CINE=null;eye=null;document.body.classList.remove("cine");const t=$("cineT");if(t)t.classList.remove("on");const k=$("cineK");if(k)k.style.display="none";if(P){P.intro=1;save()}}
{const _b=begin;begin=function(fresh){if(fresh)setTimeout(()=>{if(P)P.introWant=1},0);return _b.apply(this,arguments)}}
setInterval(()=>{if(P&&P.introWant&&!P.intro&&built&&!STUDIO&&!BT&&$("vPlay").classList.contains("on")&&!$("loading").classList.contains("on")){P.introWant=0;cineStart()}},400);
{const m=document.querySelector("#vTitle .menu");if(m&&!$("bProl")){const b=document.createElement("button");b.className="ghost";b.id="bProl";b.textContent="Prologue";m.appendChild(b);b.onclick=()=>{click();if(!P||!built)return toast("Lance d'abord une partie, puis rejoue le prologue d'ici.");show("vPlay");setTimeout(cineStart,300)}}}

/* ================= 10. ACTIVITÉS : pêche, énigme runique, régates ================= */
Object.assign(ITEMS,{poissonG:{n:"Poisson grillé",d:"+30 faim",p:25,cat:"food",f:30},poissonR:{n:"Poisson-lune doré",d:"+60 faim, rare",p:400,cat:"food",f:60}});
const FISH=[["Sardine des quais",.38,8],["Truite arc-en-ciel",.26,25],["Bar argenté",.18,40],["Calmar à encre bleue",.1,80],["Poisson-lune doré",.06,300],["Lacrima engloutie",.02,900]];
let FG=null;
function fishStart(){if(FG||BT||D)return;panel=true;clearInput();const w=.13+Math.random()*.1,o=Math.random()*(1-w);FG={o,w,p:0,v:.9+Math.random()*.7,dir:1,t0:performance.now(),wait:1+Math.random()*2.5};
  const e=document.createElement("div");e.className="fishg";e.id="fishG";e.innerHTML='<b>🎣 Pêche</b><div id="fgT">Le bouchon flotte… attends que ça morde !</div><div class="tr"><div class="ok" style="left:'+o*100+"%;width:"+w*100+'%"></div><div class="cur" id="fgC"></div></div><small>E / Espace / clic quand le curseur est dans la zone verte · Échap pour arrêter</small>';document.body.appendChild(e);
  const key=ev=>{if(!FG)return;if(ev.type==="keydown"&&ev.key==="Escape"){fishEnd(null);return stop(ev)}if(ev.type==="pointerdown"||ev.key==="e"||ev.key==="E"||ev.key===" "||ev.key==="Enter"){stop(ev);fishHit()}};const stop=ev=>{ev.stopImmediatePropagation();ev.preventDefault()};FG.key=key;
  document.addEventListener("keydown",key,true);document.addEventListener("pointerdown",key,true);const loop=()=>{if(!FG)return;const t=(performance.now()-FG.t0)/1000;if(t>FG.wait){if(!FG.bite){FG.bite=1;$("fgT").textContent="Ça mord ! Vite !";beep(880,.08,"triangle",.05)}FG.p+=FG.dir*FG.v*.016;if(FG.p>1||FG.p<0){FG.dir*=-1;FG.p=clamp(FG.p,0,1)}$("fgC").style.left=FG.p*100+"%"}requestAnimationFrame(loop)};loop()}
function fishHit(){if(!FG.bite)return fishEnd("Trop tôt… le poisson s'est enfui.");const ok=FG.p>=FG.o&&FG.p<=FG.o+FG.w;if(!ok)return fishEnd("Raté ! Il s'est décroché.");let r=Math.random(),f=FISH[0];for(const x of FISH){if(r<x[1]){f=x;break}r-=x[1]}
  P.fish=P.fish||{};P.fish[f[0]]=(P.fish[f[0]]||0)+1;P.jw+=f[2];if(f[0]==="Poisson-lune doré")P.items.poissonR=(P.items.poissonR||0)+1;else P.items.poissonG=(P.items.poissonG||0)+1;if(f[0]==="Lacrima engloutie")P.items.hiether=(P.items.hiether||0)+1;
  fishEnd("Pris : "+f[0]+" ! (+"+f[2]+" J)",1)}
function fishEnd(msg,ok){if(!FG)return;document.removeEventListener("keydown",FG.key,true);document.removeEventListener("pointerdown",FG.key,true);FG=null;const e=$("fishG");if(e)e.remove();panel=false;if(msg)toast(msg,ok?"gold":"");if(ok){sfx.gem&&sfx.gem();checkAch();save();hud()}}
ACH.push(["pl_fish","Pêcheur de Fiora","Pêcher 20 poissons",()=>Object.values(P.fish||{}).reduce((a,b)=>a+b,0)>=20,"Pêcheur de Fiora",1500],["pl_mis","Mage de rang S","Réussir 25 missions de guilde",()=>(P.mis&&P.mis.done||0)>=25,"Mage de rang S",4000],
  ["pl_rune","Lecteur de runes","Résoudre l'énigme des ruines",()=>P.rune,"Runologue",2000],["pl_race","Roi des régates","Gagner une régate à Hargane",()=>P.race,"Roi des régates",2000],["pl_tp","Réseau de cristaux","Découvrir 12 cristaux de téléportation",()=>Object.keys(P.tp||{}).length>=12,"Grand voyageur",2000]);
/* énigme des ruines */
const RUNES=["Soleil","Lune","Étoile","Tempête"],RORD=[0,1,2,3];let RST=[];
function placeRunes(){const t=TOWN.ruines;if(!t)return;const pos=[];for(let i=0;i<4;i++){for(let k=0;k<80;k++){const a=i*1.57+.5+k*.13,r=t.r*(.55+(k%4)*.08),x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;if(ground(x,z)>.3&&!blocked(x,z,1.2)){pos.push([x,z]);break}}}
  const order=[2,0,3,1];RST=pos.map((p,i)=>({x:p[0],z:p[1],s:order[i],lit:false}));RST.forEach(r=>{addC(r.x,r.z,.8);OUTS.push({x:r.x,z:r.z,r:2.2,lbl:"Toucher la pierre runique : "+RUNES[r.s],cond:()=>!P.rune,f:()=>runeHit(r)})});
  OUTS.push({x:t.x,z:t.z,r:3,lbl:"Lire la stèle ancienne",f:()=>say("Stèle ancienne",["« Quand le soleil se couche, la lune s'éveille.","Les étoiles la suivent, puis vient la tempête. »",P.rune?"(Les quatre pierres brillent encore doucement.)":"(Quatre pierres runiques entourent la stèle…)"])})}
function runeHit(r){const seq=RST.filter(x=>x.lit).length;if(r.lit)return;if(r.s!==RORD[seq]){RST.forEach(x=>x.lit=false);beep(140,.25,"sawtooth",.05);return toast("Les pierres s'éteignent… mauvais ordre.")}r.lit=true;beep(440+seq*120,.15,"triangle",.05);
  if(seq===3){P.rune=1;P.jw+=4000;P.items.plume=(P.items.plume||0)+2;P.mat=P.mat||{};P.mat["Éclat magique"]=(P.mat["Éclat magique"]||0)+4;banner("Le sceau des ruines s'ouvre !","gold");toast("+4 000 J, 2 Plumes du phénix, 4 Éclats magiques","gold");checkAch();save();hud()}}
/* régates d'Hargane */
NPCDEF.push(["regate","hargeon",-8,30,"Organisatrice des régates",L("#2a6ab0","#f4f4ff","#e8c070",{hat:"#f4f4ff"}),{regate:1}]);
let RACE=null,BUOYS=[];
function placeBuoys(){const d=DOCKS.find(x=>x.n&&/Hargane/.test(x.n))||DOCKS[0];if(!d)return;BUOYS=[];let a0=Math.atan2(d.bz-d.lz,d.bx-d.lx);for(let i=0;i<8;i++){const a=a0+(i-3.5)*.42;let best=null;for(let r=70;r<260&&!best;r+=10){const x=d.bx+Math.cos(a)*r,z=d.bz+Math.sin(a)*r;if(water(x,z)&&ground(x,z)<-2)best=[x,z]}if(best)BUOYS.push(best)}
  if(BUOYS.length>=4){const back=BUOYS.slice().reverse();BUOYS=BUOYS.concat(back.slice(1,4))}}
function raceTalk(n){if(!BUOYS.length)placeBuoys();if(RACE)return say(n.n,["La course est lancée ! Passe toutes les bouées rouges, vite !"]);
  say(n.n,["Bienvenue aux régates d'Hargane ! Monte sur ton bateau, puis passe les "+BUOYS.length+" bouées dans l'ordre.","Termine en moins de 150 secondes pour gagner. Record actuel : "+(P.raceBest?P.raceBest.toFixed(1)+" s":"aucun")+"."],[{t:"Je relève le défi !",f:()=>{RACE={i:0,t:null};toast("Monte sur ton bateau : le chrono démarre au départ.","gold")}},{t:"Plus tard"}])}
function raceTick(dt){let h=$("raceH");if(!RACE){if(h)h.style.display="none";return}if(!h){h=document.createElement("div");h.id="raceH";h.className="racehud";document.body.appendChild(h)}h.style.display="";
  if(!BOAT.on){h.textContent="⛵ Monte sur ton bateau pour démarrer";return}if(RACE.t==null)RACE.t=0;RACE.t+=dt;const b=BUOYS[RACE.i];h.textContent="⛵ Bouée "+(RACE.i+1)+" / "+BUOYS.length+" · "+RACE.t.toFixed(1)+" s";
  if(RACE.t>150){RACE=null;toast("Temps écoulé ! Retente ta chance auprès de l'organisatrice.");return}
  if(b&&Math.hypot(BOAT.x-b[0],BOAT.z-b[1])<11){RACE.i++;beep(660,.1,"triangle",.05);if(RACE.i>=BUOYS.length){const t=RACE.t;RACE=null;const rec=!P.raceBest||t<P.raceBest;if(rec)P.raceBest=t;P.race=1;const jw=Math.round(3000*Math.max(.4,(150-t)/90));P.jw+=jw;banner("Arrivée en "+t.toFixed(1)+" s !"+(rec?" Nouveau record !":""),"gold");toast("Prix des régates : +"+fmt(jw)+" J","gold");checkAch();save();hud()}}}
let BUOYM=null;function buoyGeo(){if(BUOYM)return BUOYM;const g=new Geo();cyl(g,T({}),.7,.9,1.4,10,"#e03a2a");cyl(g,T({y:1.4}),.5,.5,.5,10,"#f4f4f4");cyl(g,T({y:1.9}),.08,.08,1.6,4,"#333");sph(g,T({y:3.5,w:-1.2}),.25,"#ffd84a",6,3);return BUOYM=upload(g)}
/* points de pêche aux quais et au lac */
function placeFish(){for(const d of DOCKS){OUTS.push({x:d.lx,z:d.lz,r:3.2,lbl:"Pêcher",cond:()=>!BOAT.on,f:fishStart})}for(const id of["pecheur","pecheurLac","pecheurCiel"]){const n=npcBy(id);if(n)OUTS.push({x:n.x+1.5,z:n.z+1.5,r:2.6,lbl:"Pêcher",f:fishStart})}}

/* dessin des nouveautés */
{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(INSIDE||sp)return;try{
  if(CRY.length){const cm=cryGeo(),bm=brdGeo();for(const c of CRY){if(Math.abs(c.x-pl.x)>140||Math.abs(c.z-pl.z)>140)continue;const y=ground(c.x,c.z);drawMesh(cm,mdl(c.x,y+.3+Math.sin(t*1.6)*.25,c.z,t*.8,1),P.tp&&P.tp[c.id]?ONE:[.6,.7,.8],.4);drawMesh(bm,mdl(c.x+3.2,y,c.z,0,1))}}
  if(RST.length)for(const r of RST){if(Math.abs(r.x-pl.x)>120||Math.abs(r.z-pl.z)>120)continue;const m=cryGeo();drawMesh(m,mdl(r.x,ground(r.x,r.z)-.6,r.z,r.s,.6),r.lit||P.rune?[1.4,1.1,.4]:[.35,.35,.4],r.lit||P.rune?.8:0)}
  if(RACE&&BUOYS.length){const m=buoyGeo();BUOYS.forEach((b,i)=>{if(i<RACE.i)return;drawMesh(m,mdl(b[0],-.9+Math.sin(t*2+i)*.15,b[1],0,i===RACE.i?1.6:1),i===RACE.i?[1.3,1.1,.6]:ONE,i===RACE.i?.5:0)})}
  for(const n of WAND)if(n.wk>0&&n.parts&&Math.abs(n.x-pl.x)<60&&Math.abs(n.z-pl.z)<60){}}catch(e){}}}
/* tableau des missions dans le hall de la guilde et les halls des autres guildes */
{const _bi=buildInterior;buildInterior=function(e){_bi(e);if(INT&&(e.k==="guilde"||e.k==="hall")){const x=(INT.w||20)/2-3,z=(INT.d||20)/2-3.5;INT.acts=INT.acts||[];INT.acts.push({x,z,r:2.4,lbl:"Tableau des missions",f:openBoard});INT.board=[x,z]}}}
{const _di=drawInterior;if(typeof _di==="function")drawInterior=function(sp,t){_di.apply(this,arguments);if(INT&&INT.board&&!sp)drawMesh(brdGeo(),mdl(IX+INT.board[0],0,INT.board[1],Math.PI,1))}}

/* ================= 11. MENU : talents, forge, formation, missions, outils ================= */
GMC.splice(GMC.findIndex(c=>c[0]==="param"),0,["talents","🌟","Talents"],["forge","⚒️","Forge"],["formation","👥","Formation"],["missions","📋","Missions"],["outils","🧰","Outils"]);
{const _r=rGm;rGm=function(){_r();const m=$("gm"),main=m&&m.querySelector(".gmmain");if(!main||!["talents","forge","formation","missions","outils"].includes(gmCat))return;let h="";
  if(gmCat==="talents")h=talHTML();else if(gmCat==="forge")h=forgeHTML();else if(gmCat==="formation")h=formHTML();else if(gmCat==="missions")h='<div id="misP">'+misHTML()+"</div>";
  else h='<div class="mlist"><div class="mcard"><div class="tx"><b>Exporter la sauvegarde</b><small>Télécharge un fichier pour la garder ou la transférer sur un autre PC</small></div><button data-tool="exp">Exporter</button></div>'+
    '<div class="mcard"><div class="tx"><b>Importer une sauvegarde</b><small>Remplace la partie actuelle par un fichier exporté</small></div><button data-tool="imp">Importer</button></div>'+
    '<div class="mcard"><div class="tx"><b>Mode PC très faible</b><small>Moins de végétation, pas d\'ombres, distance de vue réduite, qualité automatique</small></div><button data-tool="low">Activer</button></div>'+
    '<div class="mcard"><div class="tx"><b>Musique en jeu</b><small>'+(OPT.gmus===false?"désactivée":"activée")+' · une ambiance par région, en combat et dans les donjons</small></div><button data-tool="mus">'+(OPT.gmus===false?"Activer":"Désactiver")+"</button></div>"+
    '<div class="mcard"><div class="tx"><b>Voix des personnages</b><small>'+(OPT.voices===false?"désactivées":"activées")+'</small></div><button data-tool="vox">'+(OPT.voices===false?"Activer":"Désactiver")+"</button></div>"+
    '<div class="mcard"><div class="tx"><b>Manette</b><small>'+(GP.on?"Manette connectée ✔":"Branche une manette et appuie sur un bouton")+" · stick gauche : bouger · stick droit : caméra · A : interagir/valider · B : retour · X : sauter · Y : menu · RB : courir · Start : menu</small></div></div></div>";
  main.insertAdjacentHTML("beforeend",h);
  main.querySelectorAll("[data-tal]").forEach(b=>b.onclick=()=>{click();const k=b.dataset.tal;P.tal=P.tal||{};if(k==="reset")P.tal={};else if(talP()>0&&(P.tal[k]||0)<10)P.tal[k]=(P.tal[k]||0)+1;P.team.forEach(t=>{t.hp=Math.min(t.hp,mhp(t.id))});save();hud();rGm()});
  main.querySelectorAll("[data-forge]").forEach(b=>b.onclick=()=>{click();const[id,sl]=b.dataset.forge.split(":");doForge(id,sl);rGm()});
  main.querySelectorAll("[data-form]").forEach(b=>b.onclick=()=>{click();const[op,id]=b.dataset.form.split(":");doForm(op,id);rGm()});bindMis();
  main.querySelectorAll("[data-tool]").forEach(b=>b.onclick=()=>{click();const k=b.dataset.tool;
    if(k==="exp"){save();const bl=new Blob([JSON.stringify(store.get("ft4-save"))],{type:"application/json"}),a=document.createElement("a");a.href=URL.createObjectURL(bl);a.download="Drakaina-Tail-sauvegarde-"+(P.name||"heros")+".json";a.click();toast("Sauvegarde exportée")}
    if(k==="imp"){const i=document.createElement("input");i.type="file";i.accept=".json,application/json";i.onchange=()=>{const f=i.files[0];if(!f)return;f.text().then(s=>{try{const d=JSON.parse(s);if(!d||!d.team)throw 0;store.set("ft4-save",d);toast("Sauvegarde importée : le jeu redémarre…","gold");setTimeout(()=>location.reload(),1200)}catch(e){toast("Ce fichier n'est pas une sauvegarde valide.")}})};i.click()}
    if(k==="low"){Object.assign(OPT,{preset:"bas",dist:170,veg:.3,shadows:false,rs:.6,low:true,autoq:true,rainfx:false});store.set("ft4-opt",OPT);applyOpt();toast("Mode PC très faible activé")}
    if(k==="mus"){OPT.gmus=OPT.gmus===false;store.set("ft4-opt",OPT)}if(k==="vox"){OPT.voices=OPT.voices===false;store.set("ft4-opt",OPT)}rGm()})}}

/* ================= 12. MANETTE ================= */
const GP={on:false,prev:{}};
function gpKey(k,down){document.dispatchEvent(new KeyboardEvent(down?"keydown":"keyup",{key:k,bubbles:true}))}
function gpLoop(){const pads=navigator.getGamepads?navigator.getGamepads():[];const g=[...pads].find(p=>p&&p.connected);GP.on=!!g;if(g&&P){const ax=g.axes,dz=v=>Math.abs(v)<.18?0:v,bt=i=>g.buttons[i]&&g.buttons[i].pressed;
    if(!joy.on){joy.f=-dz(ax[1]||0);joy.s=dz(ax[0]||0)}const rx=dz(ax[2]||0),ry=dz(ax[3]||0);if(rx||ry)rot(rx*14,ry*10);
    const map=[[0,D||BT||panel?"Enter":(BIND.interagir||"e")],[1,"Escape"],[2,BIND.sauter||" "],[12,"ArrowUp"],[13,"ArrowDown"],[14,"ArrowLeft"],[15,"ArrowRight"],[5,BIND.courir||"Shift"]];
    for(const[i,k]of map){const b=bt(i);if(b&&!GP.prev[i])gpKey(k,true);if(!b&&GP.prev[i])gpKey(GP.prev["k"+i]||k,false);if(b&&!GP.prev[i])GP.prev["k"+i]=k;GP.prev[i]=b}
    for(const i of[3,9]){const b=bt(i);if(b&&!GP.prev[i]){if($("gm")&&$("gm").classList.contains("on"))closeGm();else if(panel)closePanel();else gameMenu()}GP.prev[i]=b}}requestAnimationFrame(gpLoop)}
requestAnimationFrame(gpLoop);window.addEventListener("gamepadconnected",()=>toast("🎮 Manette connectée"));

/* ================= 13. MUSIQUE PROCÉDURALE ================= */
const MZ2={ctx:null,mood:null,g:null,next:0,step:0};
const MOODS={ville:{bpm:96,sc:[0,2,4,5,7,9,11],pr:[0,5,3,4],root:60,arp:1,v:.5},plaine:{bpm:84,sc:[0,2,4,7,9],pr:[0,3,4,0],root:62,arp:1,v:.45},foret:{bpm:72,sc:[0,2,3,5,7,9,10],pr:[0,6,3,4],root:57,arp:.6,v:.42},
  neige:{bpm:64,sc:[0,2,4,7,9],pr:[0,5,3,5],root:64,arp:.4,v:.36},mer:{bpm:70,sc:[0,2,4,7,9],pr:[0,4,5,3],root:58,arp:.5,v:.4},donjon:{bpm:66,sc:[0,1,3,5,7,8,10],pr:[0,5,1,4],root:50,arp:.35,v:.45,dark:1},
  interieur:{bpm:80,sc:[0,2,4,5,7,9,11],pr:[0,3,5,4],root:65,arp:.5,v:.3},nuit:{bpm:60,sc:[0,2,4,7,9],pr:[0,5,3,4],root:60,arp:.3,v:.3},combat:{bpm:138,sc:[0,2,3,5,7,8,10],pr:[0,5,3,4],root:52,arp:1,v:.55,drum:1},boss:{bpm:150,sc:[0,1,3,5,7,8,11],pr:[0,1,5,4],root:48,arp:1,v:.6,drum:1,dark:1}};
function moodNow(){if(BT)return BT.foes&&BT.foes.some(u=>u.boss)?"boss":"combat";if(INSIDE)return INT&&INT.k==="dg"?"donjon":"interieur";const r=region(pl.x,pl.z),h=hourNow();if(TOWN[r])return h>=21||h<6?"nuit":"ville";
  if(["foret","worth","shiro","kunugi","sudextreme"].includes(r))return"foret";if(["ocean","cote","iles","tenro","akane","galuna"].includes(r))return"mer";if(["hakobe","nord","nordlointain","hosenka"].includes(r))return"neige";return h>=21||h<6?"nuit":"plaine"}
const mf=n=>440*Math.pow(2,(n-69)/12);
function mNote(f,t,d,type,v,out){const c=MZ2.ctx,o=c.createOscillator(),g=c.createGain();o.type=type;o.frequency.value=f;g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(v,t+Math.min(.04,d*.2));g.gain.exponentialRampToValueAtTime(.0005,t+d);o.connect(g);g.connect(out);o.start(t);o.stop(t+d+.05)}
function mDrum(t,hi){const c=MZ2.ctx,n=c.sampleRate*.08|0,b=c.createBuffer(1,n,c.sampleRate),d=b.getChannelData(0);for(let i=0;i<n;i++)d[i]=(Math.random()*2-1)*(1-i/n);const s=c.createBufferSource(),g=c.createGain(),f=c.createBiquadFilter();f.type=hi?"highpass":"lowpass";f.frequency.value=hi?6000:180;s.buffer=b;g.gain.value=hi?.08:.35;s.connect(f);f.connect(g);g.connect(MZ2.g);s.start(t)}
function musGame(){const want=OPT.gmus!==false&&OPT.music&&OPT.sound&&P&&built&&$("vPlay").classList.contains("on")&&!STUDIO;if(!want){if(MZ2.g)MZ2.g.gain.setTargetAtTime(0,MZ2.ctx.currentTime,.4);return}
  if(!MZ2.ctx){try{MZ2.ctx=new(window.AudioContext||window.webkitAudioContext)();MZ2.g=MZ2.ctx.createGain();MZ2.g.gain.value=0;MZ2.g.connect(MZ2.ctx.destination);MZ2.next=MZ2.ctx.currentTime+.1}catch(e){return}}
  const c=MZ2.ctx;if(c.state==="suspended")c.resume();const mood=moodNow(),M=MOODS[mood],tv=M.v*.22*(OPT.mvol==null?.6:OPT.mvol)*(OPT.vol==null?1:OPT.vol);
  if(mood!==MZ2.mood){MZ2.mood=mood;MZ2.g.gain.setTargetAtTime(0,c.currentTime,.25);MZ2.step=0;MZ2.next=Math.max(MZ2.next,c.currentTime+.6)}MZ2.g.gain.setTargetAtTime(tv,c.currentTime+.5,.8);
  const sp=60/M.bpm/2;while(MZ2.next<c.currentTime+.35){const t=MZ2.next,s=MZ2.step,bar=Math.floor(s/16)%4,deg=M.pr[bar],ch=[0,2,4].map(k=>M.sc[(deg+k)%M.sc.length]+12*Math.floor((deg+k)/M.sc.length)),R=M.root;
    if(s%16===0){ch.forEach(n=>mNote(mf(R+n),t,sp*16,"triangle",.07,MZ2.g));mNote(mf(R-12+ch[0]),t,sp*8,"sine",.16,MZ2.g)}if(s%16===8)mNote(mf(R-12+ch[0]+(M.dark?0:7)),t,sp*8,"sine",.12,MZ2.g);
    if(Math.random()<M.arp&&s%2===0){const n=ch[(s/2|0)%3]+12+(Math.random()<.2?12:0);mNote(mf(R+n),t,sp*1.8,M.dark?"sawtooth":"triangle",M.dark?.025:.05,MZ2.g)}
    if(!M.drum&&s%8===4&&Math.random()<.35){const n=M.sc[Math.random()*M.sc.length|0]+24;mNote(mf(R+n),t,sp*3,"sine",.04,MZ2.g)}
    if(M.drum){if(s%4===0)mDrum(t,false);if(s%2===1)mDrum(t,true)}MZ2.step++;MZ2.next+=sp}}
setInterval(()=>{try{musGame()}catch(e){}},120);

/* mise en place après la construction du monde */
{const _bl=buildLabels;buildLabels=function(){const r=_bl.apply(this,arguments);try{if(!CRY.length){placeCry();placeRunes();initWander()}}catch(e){console.error(e)}return r}}
{const _il=initLife;initLife=function(){const r=_il.apply(this,arguments);try{placeFish();placeBuoys()}catch(e){console.error(e)}return r}}
