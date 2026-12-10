/* ===== Affinage : esquive/parade, magie de déplacement, colosses de nuit, magies des maîtres, saisons et fêtes,
   faune, maison du joueur, liens d'amitié, choix de dialogue, Tour des épreuves ===== */
var SPDM=1;
{const st=document.createElement("style");st.textContent=`
.dgp{position:fixed;left:50%;top:46%;width:120px;height:120px;margin:-60px 0 0 -60px;z-index:66;pointer-events:none;display:none}
.dgp i{position:absolute;inset:0;border:4px solid #fff;border-radius:50%;box-shadow:0 0 14px #fff}.dgp b{position:absolute;inset:38px;border:3px solid #ffd84a;border-radius:50%}
.dgp span{position:absolute;left:-60px;right:-60px;top:128px;text-align:center;color:#fff;font:800 15px system-ui;text-shadow:0 2px 6px #000}
.dgp.ok i{border-color:#ffd84a;box-shadow:0 0 22px #ffd84a}
.seas{position:fixed;left:12px;bottom:58px;z-index:30;padding:3px 9px;border-radius:9px;background:rgba(14,12,28,.55);color:#eee;font:11px system-ui;pointer-events:none}
.hearts{color:#ff6a8a;letter-spacing:1px}`;document.head.appendChild(st)}

/* ================= 1. ESQUIVE ET PARADE ================= */
let DG=null;{const _bu=bUpdate;bUpdate=function(dt){if(DG)DG.gt+=dt*(OPT.bs||1);return _bu(dt)}}
function dgShow(){let e=$("dgP");if(!e){e=document.createElement("div");e.id="dgP";e.className="dgp";e.innerHTML="<i></i><b></b><span>E / Espace : esquive !</span>";document.body.appendChild(e)}
  if(!DG){e.style.display="none";return}e.style.display="block";const k=clamp(DG.gt/DG.gd,0,1.3),s=Math.max(.32,1.6-k*1.28);e.querySelector("i").style.transform="scale("+s+")";e.classList.toggle("ok",k>=.35&&k<=1.2);
  if(k<1.4&&DG)requestAnimationFrame(dgShow);else e.style.display="none"}
{const _l=lunge;lunge=function(a,t,dur){if(a&&t&&a.side==="foe"&&t.side==="ally"&&OPT.dodge!==false&&t.hp>0){dur*=1.8;DG={u:t,f:a,gt:0,gd:dur,res:0,p:0};requestAnimationFrame(dgShow)}return _l(a,t,dur)}}
document.addEventListener("keydown",e=>{if(!DG||!BT||DG.p)return;const k=e.key;if(k!==" "&&k!=="e"&&k!=="E"&&k!=="Enter")return;if($("bCmd").classList.contains("on"))return;e.stopImmediatePropagation();e.preventDefault();
  DG.p=1;const x=DG.gt/DG.gd;DG.res=x>=.7&&x<=1.08?2:x>=.35&&x<=1.2?1:0},true);
{const _d=damage;damage=function(t,d,cls){if(DG&&DG.gt>DG.gd+1)DG=null;if(DG&&t===DG.u&&t.side==="ally"&&BT){const G=DG;DG=null;$("dgP")&&($("dgP").style.display="none");
    if(G.res===2){popNum(t,"Parade !","heal");sfx.spell();const f=G.f;setTimeout(()=>{if(!BT||f.hp<=0)return;const p=upos(f);p[1]+=f.h*f.sc*.5;burst(p,ELC.phys,16,6,.12);_d(f,Math.max(1,Math.round(t.atk*1.4-f.def*.4)),"crit");banner("Contre-attaque !","gold")},180);P.st=P.st||{};P.st.parry=(P.st.parry||0)+1;return}
    if(G.res===1){popNum(t,"Esquive !","heal");P.st=P.st||{};P.st.dodge=(P.st.dodge||0)+1;return}}
  return _d(t,d,cls)}}
ACH.push(["vi_parry","Maître de la parade","Réussir 25 parades en combat",()=>(P.st&&P.st.parry||0)>=25,"Lame vive",2500]);

/* ================= 2. MAGIE DE DÉPLACEMENT ================= */
const hasWings=()=>P&&(P.wings||P.team.some(t=>t.id==="mistigri")||(P.bench||[]).some(t=>t.id==="mistigri"));
let DASH=false;
document.addEventListener("keydown",e=>{if(!P||!built||busy()||BOAT.on||INSIDE&&!P)return;const k=!e.key?"":e.key.length===1?e.key.toLowerCase():e.key;if(!k)return;
  if(k==="f"&&!e.repeat){if(P.lvl<5)return toast("La course magique s'apprend au niveau 5.");DASH=!DASH;toast(DASH?"💨 Course magique activée (consomme des PMSH)":"Course magique désactivée")}
  if(k===(BIND.sauter||" ")&&pl.air&&hasWings()&&!pl.dj&&!e.repeat){pl.dj=1;pl.vy=8.6;sfx.spell()}},true);
{const _pp=platPhys;platPhys=function(dt){_pp(dt);if(!pl.air)pl.dj=0;const glide=hasWings()&&pl.air&&pl.vy<0&&keys[BIND.sauter||" "];if(glide)pl.vy=Math.max(pl.vy,-2.4);pl.glide=glide}}
setInterval(()=>{if(!P||!built)return;let m=1;const h=P.team.find(t=>t.id==="hero");if(DASH&&!INSIDE&&!BOAT.on){if(h&&h.mp>0){m=1.85;h.mp=Math.max(0,h.mp-.25);if(h.mp<=0){DASH=false;toast("Plus assez de PMSH pour la course magique")}}}if(pl.glide)m=Math.max(m,2.3);SPDM=m},250);

/* ================= 3. COLOSSES DE LA NUIT ================= */
Object.assign(K,{wb_behemoth:{n:"Béhémoth des plaines",boss:1,l:20,hp:5200,atk:90,def:38,spd:7,xp:4200,jw:8000,weak:"glace",s:"beast",c:["#5a4a3a","#c9a24a"],sp:"Charge titanesque",sz:2.6},
  wb_titan:{n:"Titan de pierre ancien",boss:1,l:30,hp:8200,atk:118,def:52,spd:6,xp:7500,jw:14000,weak:"foudre",s:"golem",c:["#8a8a92","#5ad8ff"],sp:"Séisme",sz:2.8},
  wb_hydre:{n:"Hydre des tempêtes",boss:1,l:40,hp:12000,atk:150,def:60,spd:10,xp:15000,jw:24000,weak:"foudre",s:"wyvern",c:["#2a5a6a","#8af0ff"],sp:"Souffle tempétueux",sz:3},
  wb_liche:{n:"Liche de la lune noire",boss:1,l:50,hp:16000,atk:180,def:70,spd:11,xp:26000,jw:40000,weak:"celeste",s:"ghost",c:["#2a1a3a","#c08aff"],sp:"Nuit éternelle",sz:2.6}});
let WB=null;
function wbTick(){if(!P||!built||!$("vPlay").classList.contains("on"))return;const h=hourNow(),night=h>=21||h<5;if(!night){if(WB&&!WB.dead)WB=null;return}if(WB||P.wbDay===(P.days||0)+(h<5?-.5:0))return;
  const ks=["wb_behemoth","wb_titan","wb_hydre","wb_liche"].filter(k=>K[k].l<=P.lvl+6);if(!ks.length)return;const k=ks[ks.length-1],lv=K[k].l;
  const zs=Object.keys(ZONES).filter(z=>{const Z=ZONES[z];return Z.kinds&&Z.lv&&!Z.area&&!zoneLocked(z)&&Z.cx!=null}).sort((a,b)=>Math.abs(ZONES[a].lv[1]-lv)-Math.abs(ZONES[b].lv[1]-lv));
  for(const z of zs.slice(0,4)){const Z=ZONES[z];for(let i=0;i<60;i++){const x=Z.cx+rf(-200,200),zz=Z.cz+rf(-200,200);if(region(x,zz)===z&&ground(x,zz)>1&&!blocked(x,zz,4)&&roadD(x,zz)>8){WB={k,x,z:zz,zone:z,ry:Math.random()*6};P.wbDay=(P.days||0)+(h<5?-.5:0);toast("🌑 Un colosse rôde cette nuit : "+K[k].n+" ("+Z.n+")","gold");return}}}}
setInterval(wbTick,2000);
function wbOut(){OUTS.push({get x(){return WB&&!WB.dead?WB.x:1e9},get z(){return WB&&!WB.dead?WB.z:1e9},r:7,lbl:"Affronter le colosse",f:()=>{if(WB)startBattle([{k:WB.k,l:K[WB.k].l}],{wb:1})}})}
{const _eb=endBattle;endBattle=function(res){const src=BT&&BT.src;_eb(res);if(src&&src.wb&&res==="win"&&WB){WB.dead=1;P.wbN=(P.wbN||0)+1;toast("Le colosse est tombé ! Les habitants de la région te remercient.","gold");checkAch();save()}}}
ACH.push(["vi_wb","Chasseur de colosses","Vaincre 5 colosses de la nuit",()=>(P.wbN||0)>=5,"Chasseur de colosses",4000]);

/* ================= 4. MAGIES ENSEIGNÉES PAR LES MAÎTRES ================= */
const LSP={peg_arch:[18,"Archive céleste",14,"one",2.5,"celeste"],lam_lance:[20,"Lances de glace",16,"all",1.5,"glace"],sab_rug:[26,"Rugissement du tigre",22,"one",3.1,"foudre"],
  cer_charge:[14,"Charge sauvage",12,"one",2.6,"feu"],sir_vague:[12,"Vague de sirène",14,"party",0,"glace",.4],kai_bene:[8,"Bénédiction de Kaït",10,"buff",0]};
const LEARN={aurele:["peg_arch",8000],ouragane:["lam_lance",9000],gorran:["sab_rug",15000],gouyar:["cer_charge",5000],kaira:["sir_vague",4000],ombel:["kai_bene",2500]};
function learnTalk(n){const[k,cost]=LEARN[n.id],s=LSP[k],ls=P.ls||(P.ls=[]),opts=[];
  if(!ls.includes(k))opts.push({t:"Apprendre « "+s[1]+" » ("+fmt(cost)+" J, niv. "+s[0]+")",f:()=>{if(P.lvl<s[0])return say(n.n,["Reviens quand tu seras niveau "+s[0]+". Cette magie est exigeante."]);if(P.jw<cost)return say(n.n,["Il te faut "+fmt(cost)+" joyaux."]);P.jw-=cost;ls.push(k);sfx.spell();toast("Nouvelle magie : "+s[1],"gold");save();hud()}});
  if(n.id==="aurele"&&!P.wings)opts.push({t:"Apprendre les Ailes de Pégase (6 000 J, niv. 15)",f:()=>{if(P.lvl<15)return say(n.n,["Les ailes demandent de l'élégance… et le niveau 15."]);if(P.jw<6000)return say(n.n,["6 000 joyaux, s'il te plaît. L'élégance a un prix."]);P.jw-=6000;P.wings=1;toast("Ailes de Pégase : double saut, et maintiens Saut en l'air pour planer !","gold");save();hud()}});
  if(!opts.length)return false;opts.push({t:"Parler d'autre chose",f:()=>{n._skipL=1;talk(n)}});say(n.n,["Tu veux apprendre la magie de notre guilde ?"],opts);return true}

/* ================= 5. SAISONS ET FÊTES ================= */
const SEAS=["Printemps","Été","Automne","Hiver"],seasNow=()=>Math.floor((P.days||0)/7)%4,seasDay=()=>(P.days||0)%7+1;
const FEST={0:[3,"Fête des cerisiers arc-en-ciel","Les cerisiers du parc de Magnélia brillent de toutes les couleurs !"],1:[4,"Fantasia","Grande parade de Magnélia : feux d'artifice ce soir au-dessus de la ville !"],2:[4,"Fête des récoltes","Les épiciers offrent un panier de saison aux voyageurs."],3:[6,"Nuit des étoiles d'hiver","Des cadeaux attendent les mages de la guilde !"]};
const festNow=()=>{const f=FEST[seasNow()];return f&&seasDay()===f[0]?f:null};
setInterval(()=>{if(!P||!built||!$("vPlay").classList.contains("on"))return;let c=$("seasC");if(!c){c=document.createElement("div");c.id="seasC";c.className="seas";document.body.appendChild(c)}const f=festNow();c.style.display=BT||STY?"none":"";
  c.textContent=["🌸","☀️","🍂","❄️"][seasNow()]+" "+SEAS[seasNow()]+" · jour "+seasDay()+"/7"+(f?" · 🎉 "+f[1]:"");
  if(f&&P.festSeen!==(P.days||0)){P.festSeen=P.days||0;toast("🎉 "+f[1]+" : "+f[2],"gold");if(seasNow()===2){P.items.pain=(P.items.pain||0)+3;P.items.pomme=(P.items.pomme||0)+3}if(seasNow()===3){P.items.hipot=(P.items.hipot||0)+3;P.items.plume=(P.items.plume||0)+1}save()}},1500);
{const _pw=pickWeather;pickWeather=function(){_pw();const s=P?seasNow():0,r=region(pl.x,pl.z);if(OPT.weather===false||areaAt(pl.x).id==="edolas"||r==="ocean")return;let k=null;const q=Math.random();
  if(s===3&&q<.45)k="neige";else if(s===1&&WX.k&&/pluie|orage/.test(WX.k)&&q<.5)k="clair";else if(s===2&&q<.25)k="nuageux";if(k&&WXT[k]){const d=WXT[k];WX.name=d[0];WX.k=k;for(const key in WX.g)WX.g[key]=d[1][key]||0}}}
/* particules de saison et feux d'artifice */
const PRTS=[];let PMSH={};
function pMesh(k){if(PMSH[k])return PMSH[k];const g=new Geo();if(k==="petale")box(g,T({w:-.3}),.14,.02,.1,"#ffb0d0");else if(k==="petaleR")box(g,T({w:-.6}),.14,.02,.1,"#ffffff");else if(k==="feuille")box(g,T({w:-.2}),.16,.02,.12,"#e0842a");else if(k==="luciole")sph(g,T({w:-2}),.06,"#e8ff8a",5,3);else sph(g,T({w:-2.2}),.22,"#ffffff",5,3);return PMSH[k]=upload(g)}
function prtTick(dt){if(!P||!built||INSIDE||BT){PRTS.length=0;return}const s=seasNow(),h=hourNow(),day=h>=7&&h<19,f=festNow();let want=null,n=0;
  if(s===0&&day){want="petale";n=f?60:30}else if(s===2){want="feuille";n=28}else if(s===1&&!day){want="luciole";n=36}
  for(let i=PRTS.length-1;i>=0;i--){const p=PRTS[i];p.l-=dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;if(p.k==="feu"){p.vy-=3*dt}if(p.l<=0||Math.hypot(p.x-pl.x,p.z-pl.z)>45&&p.k!=="feu")PRTS.splice(i,1)}
  const cnt=PRTS.filter(p=>p.k!=="feu").length;if(want&&cnt<n&&WX.c.rain<.3){for(let i=0;i<3;i++){const a=Math.random()*6.283,r=4+Math.random()*30,x=pl.x+Math.cos(a)*r,z=pl.z+Math.sin(a)*r,g=ground(x,z);
      PRTS.push(want==="luciole"?{k:want,x,y:g+.5+Math.random()*2.5,z,vx:rf(-.4,.4),vy:rf(-.15,.15),vz:rf(-.4,.4),l:rf(4,8),r:Math.random()*6}:{k:f&&s===0&&Math.random()<.5?"petaleR":want,x,y:g+6+Math.random()*8,z,vx:rf(.3,1.2),vy:rf(-.9,-.5),vz:rf(-.4,.4),l:12,r:Math.random()*6})}}
  if(f&&s===1&&!day){const M=TOWN.magnolia;if(Math.hypot(M.x-pl.x,M.z-pl.z)<500&&Math.random()<dt*1.2){const x=M.x+rf(-60,60),z=M.z+rf(-60,60),y=ground(M.x,M.z)+55+rf(0,25),c=Math.random()*5|0;for(let i=0;i<34;i++){const a=Math.random()*6.283,b=Math.random()*3.14,v=rf(9,14);PRTS.push({k:"feu",c,x,y,z,vx:Math.cos(a)*Math.sin(b)*v,vy:Math.cos(b)*v,vz:Math.sin(a)*Math.sin(b)*v,l:rf(1.4,2.2)})}if(OPT.sound)setTimeout(()=>beep(90,.35,"sawtooth",.06),Math.hypot(M.x-pl.x,M.z-pl.z)*2)}}}
const FWCOL=[[1.6,.5,.5],[.5,1.6,.6],[.5,.8,1.8],[1.8,1.5,.4],[1.4,.6,1.8]];
/* ================= 6. FAUNE ================= */
const FAUNA=[];let FMSH={};
function fMesh(k){if(FMSH[k])return FMSH[k];const g=new Geo();
  if(k==="cerf"){box(g,T({y:1.1}),.6,.6,1.5,"#a0703a");box(g,T({y:1.65,z:-.75,rx:-.5}),.3,.7,.3,"#a0703a");box(g,T({y:2,z:-.95}),.3,.3,.5,"#a0703a");for(const s of[-1,1]){cyl(g,T({x:s*.12,y:2.15,z:-.85,rz:s*.5}),.04,.02,.6,4,"#e8dcc0");for(const t of[-1,1])box(g,T({x:s*.22,y:.4,z:t*.55}),.12,.8,.12,"#7a5028")}box(g,T({y:1.2,z:.75}),.15,.2,.1,"#f4ecd8")}
  else if(k==="lapin"){sph(g,T({y:.25,sz:1.3}),.25,"#c8b8a0",6,4);sph(g,T({y:.42,z:-.25}),.15,"#c8b8a0",6,4);for(const s of[-1,1])box(g,T({x:s*.06,y:.65,z:-.25}),.05,.25,.04,"#c8b8a0");sph(g,T({y:.3,z:.3}),.07,"#ffffff",4,3)}
  else if(k==="papillon"){for(const s of[-1,1])box(g,T({x:s*.13,w:-.3}),.22,.02,.18,["#ff8ad8","#ffd84a","#8ad8ff"][Math.random()*3|0])}
  else if(k==="oiseau"||k==="oiseau2"){box(g,T({}),.14,.12,.4,"#2a2a32");const up=k==="oiseau"?.5:-.4;for(const s of[-1,1])box(g,T({x:s*.32,y:up*.15,rz:s*up}),.55,.03,.22,"#3a3a44")}
  else{box(g,T({w:-.1}),.12,.08,.45,"#c0c8d8");box(g,T({z:.28,w:-.1}),.02,.15,.12,"#c0c8d8")}return FMSH[k]=upload(g)}
function faunaTick(dt){if(!P||!built||INSIDE||BT){if(INSIDE)FAUNA.length=0;return}const h=hourNow(),day=h>=6&&h<20,r=region(pl.x,pl.z),wild=!TOWN[r]&&r!=="ocean";
  for(let i=FAUNA.length-1;i>=0;i--){const a=FAUNA[i],d=Math.hypot(a.x-pl.x,a.z-pl.z);if(d>95){FAUNA.splice(i,1);continue}a.t+=dt;
    if(a.k==="cerf"||a.k==="lapin"){if(d<(a.k==="cerf"?16:9)){a.flee=1}if(a.flee){const dx=a.x-pl.x,dz=a.z-pl.z,l=Math.hypot(dx,dz)||1,v=a.k==="cerf"?8:6,nx=a.x+dx/l*v*dt,nz=a.z+dz/l*v*dt;if(ground(nx,nz)>.4&&!blocked(nx,nz,.6)){a.x=nx;a.z=nz}a.ry=Math.atan2(-dx,-dz);if(d>45)a.flee=0}
      else if(a.t>a.nt){a.nt=a.t+rf(3,8);a.tx=a.x+rf(-5,5);a.tz=a.z+rf(-5,5)}else if(a.tx!=null){const dx=a.tx-a.x,dz=a.tz-a.z,l=Math.hypot(dx,dz);if(l>.2){const s=Math.min(l,1.2*dt);const nx=a.x+dx/l*s,nz=a.z+dz/l*s;if(ground(nx,nz)>.4&&!blocked(nx,nz,.6)){a.x=nx;a.z=nz;a.ry=Math.atan2(-dx,-dz)}else a.tx=null}}}
    else if(a.k==="papillon"){a.x+=Math.sin(a.t*1.3+a.s)*dt*1.2;a.z+=Math.cos(a.t*1.1+a.s)*dt*1.2;a.y=ground(a.x,a.z)+.8+Math.sin(a.t*2+a.s)*.5}
    else if(a.k==="oiseau"){a.a+=dt*.25;a.x=a.cx+Math.cos(a.a+a.s)*a.R;a.z=a.cz+Math.sin(a.a+a.s)*a.R;a.ry=-(a.a+a.s)}
    else if(a.k==="poisson"){a.a+=dt*.4;a.x=a.cx+Math.cos(a.a)*a.R;a.z=a.cz+Math.sin(a.a)*a.R;a.ry=-a.a}}
  const c={};FAUNA.forEach(a=>c[a.k]=(c[a.k]||0)+1);const sp=(k,ok)=>{for(let i=0;i<10;i++){const an=Math.random()*6.283,rr=22+Math.random()*45,x=pl.x+Math.cos(an)*rr,z=pl.z+Math.sin(an)*rr;if(ok(x,z))return[x,z]}return null};
  const land=(x,z)=>ground(x,z)>.8&&!TOWN[region(x,z)]&&!blocked(x,z,1)&&roadD(x,z)>4;
  if(day&&wild&&(c.cerf||0)<3&&Math.random()<dt*.5&&["plaine","foret","worth","shiro","kunugi","est","sud","nord","sudlointain","estlointain"].includes(r)){const p=sp("cerf",land);if(p)FAUNA.push({k:"cerf",x:p[0],z:p[1],t:0,nt:0,ry:Math.random()*6})}
  if(wild&&(c.lapin||0)<4&&Math.random()<dt*.6){const p=sp("lapin",land);if(p)FAUNA.push({k:"lapin",x:p[0],z:p[1],t:0,nt:0,ry:0})}
  if(day&&WX.c.rain<.3&&(c.papillon||0)<7&&Math.random()<dt){const p=sp("p",(x,z)=>ground(x,z)>.5);if(p)FAUNA.push({k:"papillon",x:p[0],z:p[1],y:1,t:0,s:Math.random()*9})}
  if(day&&(c.oiseau||0)<5&&Math.random()<dt*.3){const cx=pl.x+rf(-40,40),cz=pl.z+rf(-40,40),R=rf(12,22),y=ground(cx,cz)+rf(22,34),s0=Math.random()*6;for(let i=0;i<5;i++)FAUNA.push({k:"oiseau",cx,cz,R,y:y+i*.6,a:0,s:s0+i*.25,x:cx,z:cz,t:Math.random()})}
  if((c.poisson||0)<6&&Math.random()<dt){const p=sp("f",(x,z)=>ground(x,z)<-1.2&&ground(x,z)>-8);if(p)FAUNA.push({k:"poisson",cx:p[0],cz:p[1],R:rf(1.5,4),a:Math.random()*6,x:p[0],z:p[1],y:-1.05,t:0})}}
{const _u=update;update=function(dt){_u(dt);try{prtTick(dt);faunaTick(dt)}catch(e){}}}
{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(sp||INSIDE)return;try{
  for(const p of PRTS){if(p.k==="feu"){drawMesh(pMesh("feu"),mdl(p.x,p.y,p.z,0,.6+p.l*.3),FWCOL[p.c],1.4);continue}drawMesh(pMesh(p.k),mdl(p.x,p.y+(p.k==="luciole"?Math.sin(t*3+p.r)*.2:0),p.z,t*2+p.r,1),p.k==="luciole"?[1,1,1].map(v=>v*(.6+.4*Math.sin(t*4+p.r))):ONE,p.k==="luciole"?1:0)}
  for(const a of FAUNA){const y=a.k==="oiseau"?a.y:a.k==="papillon"?a.y:a.k==="poisson"?a.y:ground(a.x,a.z)+(a.k==="lapin"&&a.flee?Math.abs(Math.sin(t*12))*.3:0);
    const k=a.k==="oiseau"?(Math.sin(t*14+a.s*5)>0?"oiseau":"oiseau2"):a.k;drawMesh(fMesh(k),mdl(a.x,y,a.z,a.ry||0,a.k==="papillon"?1+Math.sin(t*20+a.s)*.0:1),a.k==="papillon"?[1,1,1]:ONE,0)}
  if(WB&&!WB.dead){const mg=MON[WB.k],s=K[WB.k],sc=(s.sz||1)*1.2,y=ground(WB.x,WB.z)+(s.s==="wyvern"||s.s==="ghost"?2+Math.sin(t*1.5):0);if(mg&&Math.abs(WB.x-pl.x)<220&&Math.abs(WB.z-pl.z)<220){if(mg.parts)drawChar(mg.parts,WB.x,y,WB.z,WB.ry,sc,t*2,[1.2,.9,1.3],.15,false);else drawMesh(mg.m,mdl(WB.x,y,WB.z,WB.ry,sc),[1.2,.9,1.3],.15)}}}catch(e){}}}

/* ================= 7. MAISON DU JOUEUR ================= */
const FURN={lit:["Grand lit",2500],table:["Table et chaises",1200],etagere:["Bibliothèque",1800],tapis:["Tapis brodé",800],plante:["Plantes",400],cheminee:["Cheminée",3500],aquarium:["Aquarium (tes poissons)",6000],trophees:["Vitrine des trophées",5000],banniere:["Bannière de Drakaina Tail",1500],piano:["Piano",7000],coffre:["Coffre décoratif",900],lanterne:["Lanternes",600]};
const HSLOT=[[-5.5,-4.5,"lit"],[0,-5.6,"cheminee"],[5.2,-5.2,"etagere"],[-5.6,.5,"aquarium"],[0,0,"tapis"],[0,.3,"table"],[5.4,.5,"trophees"],[-5.4,4,"plante"],[5.6,4,"piano"],[3.4,-5.6,"banniere"],[-3,4.8,"coffre"],[2.6,4.6,"lanterne"]];
let HOMEE=null;IKIND.home={n:"Maison",w:16,d:14,h:5};
function pickHome(){if(HOMEE)return;const M=TOWN.magnolia,c=ENTR.filter(e=>e.town==="magnolia"&&e.k==="maison").sort((a,b)=>Math.abs(Math.hypot(a.x-M.x,a.z-M.z)-55)-Math.abs(Math.hypot(b.x-M.x,b.z-M.z)-55))[0];if(!c)return;c.k="home";c.nm="Maison à vendre";HOMEE=c}
function buildHome(e,g,H){const B=H.B,h=P.home||{},sl=h.sl||{};floorTiles(H,-8,8,-7,7,"#b88a5a","#a87a4a",1.6);wallsRect(H,-8,8,-7,7,5,"#efe3cf",[{s:"s",at:0,w:2.4,hh:3}],.3);B(0,0,16,14,.2,"#8a5a32",5);for(let i=0;i<4;i++)H.torch(-7.7,-5+i*3.3,2.2);
  const acts=[];if(!h.own)acts.push({x:0,z:3,r:3,lbl:"Acheter la maison (50 000 J)",f:()=>{if(P.jw<50000)return say("Notaire de Magnélia",["Cette maison coûte 50 000 joyaux. Reviens quand tu les auras !"]);P.jw-=50000;P.home={own:1,sl:{},have:{}};toast("🏠 La maison est à toi ! Décore-la depuis l'intérieur.","gold");save();hud();enterBuilding(HOMEE)}});
  else{acts.push({x:0,z:4.2,r:2.6,lbl:"Décorer la maison",f:homeDeco});if(sl[0]==="lit")acts.push({x:-5.5,z:-3,r:2.4,lbl:"Dormir jusqu'au matin",f:()=>{loadingFade("Bonne nuit…",()=>{P.days=(P.days||0)+1;P.time=.3;P.lastT=.3;P.team.forEach(t=>{t.hp=mhp(t.id);t.mp=mmp(t.id)});hud();toast("Tu te réveilles en pleine forme.","gold")})}})}
  HSLOT.forEach(([x,z,def],i)=>{const f=sl[i];if(!f)return;
    if(f==="lit"){B(x,z,2.4,3.2,.5,"#6b4a2a",0,true);B(x,z+.2,2.2,2.6,.25,"#f4ecd8",.5);B(x,z-1.3,2.2,.6,.3,"#ffffff",.75);B(x,z+.5,2.2,1.8,.08,"#c03a2a",.76)}
    else if(f==="table"){H.table(x,z,3,1.6);H.chair(x-1,z-1.2);H.chair(x+1,z-1.2);H.chair(x-1,z+1.2);H.chair(x+1,z+1.2)}else if(f==="etagere")H.shelf(x,z,3,false,2.8);else if(f==="tapis")H.rug(x,z,5,4,"#a8302a");else if(f==="plante"){H.plant(x,z,1.2);H.plant(x+1.2,z,.8)}
    else if(f==="cheminee")H.fire(x,z);else if(f==="aquarium"){B(x,z,1.4,3,1,"#3a2a1a",0,true);B(x,z,1.3,2.9,1.2,"#6ac8ff",1,false,{w:-.25});const nf=Object.values(P.fish||{}).reduce((a,b)=>a+b,0);for(let q=0;q<Math.min(14,nf);q++)B(x+rf(-.4,.4),z+rf(-1.2,1.2),.12,.3,.1,["#ff8a2a","#ffd84a","#c0c8d8","#ff6a8a"][q%4],1.3+rf(0,.8))}
    else if(f==="trophees"){B(x,z,1,3,2.4,"#4a2e1a",0,true);const nb=Object.keys(P.boss||{}).length;for(let q=0;q<Math.min(12,nb);q++)H.S(x,.6+(q%3)*.75,z-1.1+(q/3|0)*.7,.2,"#ffd84a",{w:-.4},6,3)}
    else if(f==="banniere"){B(x,-6.8,1.8,.1,3,"#e85a2a",1.6);B(x,-6.75,.9,.1,.9,"#ffd84a",2.6)}else if(f==="piano"){B(x,z,1.4,2.2,1.1,"#1a1a1e",0,true);B(x+.5,z,.4,2,.06,"#f4f4f4",1.1)}else if(f==="coffre"){B(x,z,1.2,.8,.7,"#8a5a32",0,true);B(x,z,1.25,.85,.1,"#c9a24a",.7)}
    else if(f==="lanterne"){for(let q=0;q<3;q++)H.S(x-1+q,3.8,z,.25,["#ffd84a","#ff8a6a","#8ad8ff"][q],{w:-1.4},6,3)}});
  return{w:16,d:14,h:5,npcs:[],acts,chests:[],name:h.own?"Chez "+P.name:"Maison à vendre"}}
function homeDeco(){const h=P.home;h.have=h.have||{};h.sl=h.sl||{};const row=(i)=>{const opts=Object.keys(FURN).filter(k=>h.have[k]);return '<div class="mcard"><div class="tx"><b>Emplacement '+(i+1)+"</b></div><select data-sl='"+i+"'><option value=''>— vide —</option>"+opts.map(k=>"<option value='"+k+"'"+(h.sl[i]===k?" selected":"")+">"+esc(FURN[k][0])+"</option>").join("")+"</select></div>"};
  openPanel("<h3>🏠 Décoration</h3><h4>Catalogue</h4><div class='mlist'>"+Object.entries(FURN).map(([k,v])=>'<div class="mcard"><div class="tx"><b>'+esc(v[0])+"</b><small>"+fmt(v[1])+" J</small></div>"+(h.have[k]?"<small>possédé</small>":'<button data-buy="'+k+'"'+(P.jw<v[1]?" disabled":"")+">Acheter</button>")+"</div>").join("")+"</div><h4>Placement</h4><div class='mlist'>"+HSLOT.map((s,i)=>row(i)).join("")+"</div><button class='cta' id='hApply'>Appliquer</button>");
  $("pbox").querySelectorAll("[data-buy]").forEach(b=>b.onclick=()=>{const k=b.dataset.buy;if(P.jw<FURN[k][1])return;P.jw-=FURN[k][1];h.have[k]=1;const fr=HSLOT.findIndex((s,i)=>!h.sl[i]&&s[2]===k);if(fr>=0)h.sl[fr]=k;save();hud();homeDeco()});
  $("hApply").onclick=()=>{$("pbox").querySelectorAll("[data-sl]").forEach(s=>{h.sl[s.dataset.sl]=s.value||null});save();closePanel();enterBuilding(HOMEE)}}

/* ================= 8. LIENS D'AMITIÉ ET FEU DE CAMP ================= */
const CAMP={mina:[["Tu sais… avant de rejoindre la guilde, je soignais les blessés dans un petit village. Personne ne me remerciait.","Ici, c'est différent. Merci de compter sur moi."],["J'ai peur, parfois. Pas des monstres… de ne pas arriver à temps pour soigner quelqu'un.","Si un jour ça arrive… reste à côté de moi, d'accord ?"],["Il y a un endroit où j'allais avec ma mère : les sources de Hosenkaï. Tu viendrais avec moi ?"],["Grâce à toi, j'ai retrouvé confiance. Mes soins sont plus forts quand tu es là."],["Quoi qu'il arrive, je serai toujours ta mage de soin. Toujours."]],
  kaito:[["Hmpf. Je ne suis pas doué pour les discussions au coin du feu.","… Mais la soupe est bonne."],["Mon père était tailleur de pierre sur le mont Hakoré. Il disait : « La roche protège ceux qui la respectent. »"],["Je voudrais retourner au refuge du mont Hakoré. Il y a une chose que je dois y faire. Tu m'accompagnes ?"],["Tu es solide. Comme la roche. C'est un compliment, hein."],["Si quelqu'un touche à notre équipe, il devra passer à travers moi. Et je suis une montagne."]],
  sora:[["Regarde le ciel ! On voit la constellation du Dragon d'ici !","Un jour, je volerai plus haut que les nuages."],["Le vent me parle, tu sais. Il dit que tu es quelqu'un de bien. Enfin… je crois."],["Il paraît qu'à Éras, la tour du Conseil touche presque le ciel. On va voir le vent d'en haut ?"],["Avec toi, j'ai l'impression d'avoir des ailes. Même sans magie."],["Où que tu ailles, le vent arrière soufflera toujours pour toi."]],
  lioren:[["Je ne suis pas venu pour me faire des amis.","… Mais ce feu de camp n'est pas désagréable."],["Ma glace est née d'un hiver terrible. J'ai perdu beaucoup cette année-là."],["Tu te bats sans jamais abandonner. Ça me rappelle quelqu'un."],["Considère-moi comme un allié. Et un rival."],["Ma glace protégera ton équipe. C'est une promesse."]],
  mistigri:[["Aye ! On mange du poisson ce soir ?"],["Les Exceeds viennent d'un royaume dans le ciel, tu savais ? Moi, je préfère la terre. Il y a plus de poisson."],["Tu es mon meilleur ami. Après le poisson. Non, je rigole ! … Un peu."],["Aye sir ! Avec toi, je n'ai jamais peur."],["Je volerai toujours à tes côtés, partenaire !"]]};
Object.assign(Q,{p_mina:{ch:11,t:"Les sources de Mina",g:"mina_camp",rl:8,steps:[{k:"goto",x:TOWN.hosenka.x,z:TOWN.hosenka.z,r:14,label:"Sources de Hosenkaï",o:"Accompagne Mina jusqu'aux sources de Hosenkaï"}],xp:1500,jw:2000,items:{hipot:3}},
  p_kaito:{ch:11,t:"La roche du père",g:"kaito_camp",rl:12,steps:[{k:"goto",x:TOWN.refuge.x,z:TOWN.refuge.z,r:12,label:"Refuge du mont Hakoré",o:"Accompagne Kaito au refuge du mont Hakoré"},{k:"kill",kinds:["yeti","golemP"],n:6,zone:"hakobe",o:"Aide Kaito à chasser 6 monstres du mont Hakoré"}],xp:2600,jw:3000,items:{hiether:2}},
  p_sora:{ch:11,t:"Le vent d'en haut",g:"sora_camp",rl:16,steps:[{k:"goto",x:TOWN.era.x,z:TOWN.era.z,r:16,label:"Cité d'Éras",o:"Accompagne Sora jusqu'à la cité d'Éras"}],xp:2200,jw:2600,items:{plume:1}}});
const PQ={mina:"p_mina",kaito:"p_kaito",sora:"p_sora"};
const bondM=id=>id==="hero"||!P||!P.bond?1:1+(P.bond[id]||0)*.02;
{const _st=stat;stat=function(id,k){return Math.round(_st(id,k)*bondM(id))}}
{const _v=victory;victory=function(){_v();P.bond=P.bond||{};P.bondx=P.bondx||{};for(const t of P.team){if(t.id==="hero")continue;P.bondx[t.id]=(P.bondx[t.id]||0)+1;if(P.bondx[t.id]>=25&&(P.bond[t.id]||0)<5){P.bondx[t.id]=0;P.bond[t.id]=(P.bond[t.id]||0)+1;setTimeout(()=>toast("💞 Lien renforcé avec "+tName(t.id)+" ("+P.bond[t.id]+"/5)","gold"),1500)}}}}
let CAMPF=null;
function camp(){if(!P||busy()||INSIDE||BOAT.on)return;const r=region(pl.x,pl.z),h=hourNow();if(TOWN[r])return toast("On ne campe pas en ville ! Sors dans la nature.");if(!(h>=19||h<5))return toast("Le feu de camp, c'est pour le soir (à partir de 19 h).");
  const mem=P.team.filter(t=>t.id!=="hero");if(!mem.length)return toast("Il te faut au moins un coéquipier pour partager un feu de camp.");
  CAMPF={x:pl.x+Math.sin(pl.ry)*-2,z:pl.z+Math.cos(pl.ry)*-2};P.team.forEach(t=>{t.hp=mhp(t.id);t.mp=mmp(t.id)});hud();P.bond=P.bond||{};const today=P.days||0;
  if(P.campDay===today)return say("Feu de camp",["Le feu crépite doucement. L'équipe se repose et récupère ses forces."]);
  const m=mem.slice().sort((a,b)=>(P.bond[a.id]||0)-(P.bond[b.id]||0))[0],lv=Math.min(4,P.bond[m.id]||0),ls=(CAMP[m.id]||CAMP.mina)[lv];P.campDay=today;
  say(tName(m.id),ls,null,()=>{P.bond[m.id]=Math.min(5,(P.bond[m.id]||0)+1);toast("💞 Lien avec "+tName(m.id)+" : "+P.bond[m.id]+"/5","gold");const q=PQ[m.id];if(q&&P.bond[m.id]>=3&&!P.q[q]){accept(q)}save()})}
document.addEventListener("keydown",e=>{if((e.key==="c"||e.key==="C")&&!e.repeat&&P&&built&&$("vPlay").classList.contains("on")&&!busy())camp()});
let CFM=null;{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(!CAMPF||INSIDE||sp)return;if(Math.hypot(CAMPF.x-pl.x,CAMPF.z-pl.z)>60){CAMPF=null;return}if(!CFM){const g=new Geo();for(let i=0;i<5;i++)box(g,T({ry:i*1.25,y:.12}),1.2,.18,.18,"#6b4a2a");for(let i=0;i<7;i++){const a=i/7*6.283;sph(g,T({x:Math.cos(a)*.75,z:Math.sin(a)*.75}),.22,"#7a7470",5,3)}CFM=upload(g)}
  const y=ground(CAMPF.x,CAMPF.z);drawMesh(CFM,mdl(CAMPF.x,y,CAMPF.z,0,1));drawMesh(pMesh("feu"),mdl(CAMPF.x,y+.5+Math.sin(t*9)*.08,CAMPF.z,0,1.5+Math.sin(t*13)*.2),[2,1,.3],1.6);drawMesh(pMesh("feu"),mdl(CAMPF.x,y+.95,CAMPF.z,0,.8+Math.sin(t*11)*.15),[2,1.6,.4],1.6)}}

/* ================= 9. CHOIX DANS LES DIALOGUES ================= */
const CHOIX={f13:{npc:"collecteur",ask:"Le collecteur tend la main vers la bourse que tu as récupérée. Que fais-tu ?",o:[["Rendre l'argent aux habitants d'Onibra",["… Tu rends l'argent ? Hmpf. Tu n'es pas fait pour notre métier."],{rep:2,items:{hipot:2}}],["Donner la bourse à l'Ogre",["Voilà qui est raisonnable. Tiens, ta part."],{rep:-2,jw:3000}]]},
  f15:{npc:"cheminot",ask:"La flûte Berceuse est encore entre tes mains. Elle murmure doucement…",o:[["Briser la flûte",["Bien joué. Personne ne devrait jamais rejouer cette mélodie."],{rep:2,items:{plume:1}}],["Garder la flûte (elle renforce la magie)",["… Fais attention. Ce genre d'objet ronge le cœur."],{rep:-1,tal:1}]]},
  f19:{npc:"eclaireur",ask:"Ivarn est à terre et te supplie de le laisser partir.",o:[["Le livrer au Conseil",["Le Conseil t'en remercie officiellement. Ton nom sera inscrit dans les registres."],{rep:2,title:"Ami du Conseil"}],["Le laisser s'enfuir",["… Il a disparu. Il a laissé tomber cette bourse en fuyant."],{rep:-1,jw:9000}]]},
  m23:{npc:"ombel",ask:"Ombel te demande ce qu'il faut faire des archives de Nirvanis.",o:[["Sceller la cité pour toujours",["Sage décision. Le Refuge veillera sur le sceau."],{rep:2,items:{hiether:3}}],["Étudier ses secrets",["… Très bien. Mais n'oublie jamais ce que Nirvanis a failli faire."],{rep:-1,tal:2}]]}};
function applyCh(R){if(R.rep)P.rep=(P.rep||0)+R.rep;if(R.jw)P.jw+=R.jw;if(R.items)for(const k in R.items)P.items[k]=(P.items[k]||0)+R.items[k];if(R.tal)P.talB=(P.talB||0)+R.tal;if(R.title){P.titles=P.titles||[];if(!P.titles.includes(R.title))P.titles.push(R.title)}
  toast((R.rep>0?"Réputation +":"Réputation ")+R.rep+(R.tal?" · +"+R.tal+" point(s) de talent":""),R.rep>0?"gold":"");save();hud()}
{const _tp=talP;talP=()=>_tp()+((P&&P.talB)||0)}

/* ================= 10. TOUR DES ÉPREUVES ================= */
IKIND.epreuve={n:"Tour des épreuves",w:30,d:30,h:12};let TWE=null;
const TWC=[["#3a3550","#2a2838","#8ac8ff"],["#5a3a2a","#3a2418","#ff8a3a"],["#2a4a3a","#1a3a2a","#8aff9a"],["#4a2a4a","#2a1a2a","#ff6ad8"]];
function placeTower(){const t=TOWN.era;if(!t||TWE)return;for(let k=0;k<200;k++){const a=k*2.39996,r=Math.min(t.r*.85,14+Math.sqrt(k)*2.6),x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;if(ground(x,z)>.4&&!blocked(x,z,3)&&!NPCS.some(n=>Math.hypot(n.x-x,n.z-z)<5)){TWE={x,z,ox:0,oz:1,k:"epreuve",town:"era",seed:999,nm:"Tour des épreuves"};addC(x,z,1.2);
    OUTS.push({x,z,r:3,lbl:"Entrer dans la Tour des épreuves",f:towerEnter});return}}}
function towerEnter(){P.tw=P.tw||{best:0,cur:1};const cp=Math.floor(P.tw.best/10)*10+1;if(cp>1)say("Gardienne de la Tour",["Bienvenue dans la Tour des épreuves. Chaque étage est plus dur que le précédent.","Ton record : étage "+P.tw.best+"."],[{t:"Commencer à l'étage 1",f:()=>{P.tw.cur=1;enterBuilding(TWE)}},{t:"Reprendre à l'étage "+cp,f:()=>{P.tw.cur=cp;enterBuilding(TWE)}},{t:"Plus tard"}]);
  else say("Gardienne de la Tour",["Bienvenue dans la Tour des épreuves. Chaque étage est plus dur que le précédent.","Tous les 10 étages, tu pourras reprendre directement depuis l'entrée."],[{t:"Entrer",f:()=>{P.tw.cur=1;enterBuilding(TWE)}},{t:"Plus tard"}])}
function buildTower(e,g,H){const f=P.tw.cur,c=TWC[Math.floor((f-1)/5)%4],B=H.B;floorTiles(H,-15,15,-15,15,c[0],c[1],2.5);wallsRect(H,-15,15,-15,15,12,c[0],[{s:"s",at:0,w:3,hh:3.4}],.6);B(0,0,30,30,.4,mixc(c[0],"#000000",.4),12);
  for(let i=0;i<8;i++){const a=i/8*6.283;H.pillar(Math.cos(a)*11,Math.sin(a)*11,.6,12,c[0])}H.C(0,-4,4,4,.12,24,c[2],0,{w:-.4});for(let i=0;i<6;i++)H.torch(-14.6,-10+i*4,2.4);
  const lv=Math.max(1,Math.min(70,P.lvl-6+f)),boss=f%10===0,elite=f%5===0;let list;
  if(boss){const bs=Object.keys(K).filter(k=>K[k].boss&&K[k].l<=lv+4&&K[k].l>=lv-12&&!/^wb_|nox|champion/.test(k));const k=bs.length?bs[Math.floor(Math.random()*bs.length)]:"vesper";list=[{k,l:K[k].l}]}
  else{const pool=Object.keys(K).filter(k=>!K[k].boss&&K[k].s);list=[];for(let i=0;i<(elite?3:2);i++)list.push({k:pool[(f*7+i*13)%pool.length],l:lv+(elite?3:0)})}
  const acts=[{x:0,z:-1,r:4,lbl:"Étage "+f+" · affronter : "+list.map(m=>K[m.k].n).filter((v,i,a)=>a.indexOf(v)===i).join(", "),cond:()=>!P.tw.ok,f:()=>startBattle(list,{tw:f})},
    {x:0,z:-10,r:3,lbl:"Monter à l'étage "+(f+1),cond:()=>P.tw.ok,f:()=>{P.tw.cur=f+1;P.tw.ok=0;enterBuilding(TWE)}}];
  return{w:30,d:30,h:12,npcs:[],acts,chests:[],fights:[{key:"tw"+f,x:0,z:-4,list,ry:Math.PI}],name:"Tour des épreuves · étage "+f}}
{const _bi=buildInterior;buildInterior=function(e){if(e.k!=="home"&&e.k!=="epreuve")return _bi(e);clearIntCollisions();const g=new Geo(),H=IBld(g),ss=seed;seed=4321;let r;try{if(e.k==="epreuve"){P.tw.ok=0;r=buildTower(e,g,H)}else r=buildHome(e,g,H)}finally{seed=ss}
  if(intM)gl.deleteBuffer(intM.b);intM=upload(g);INT=Object.assign({k:e.k,npcs:[],acts:[],chests:[]},r);delete INT.dark;if(e.k==="epreuve")INT.fights=r.fights.map(F=>Object.assign({},F))}}
{const _rn=roleName;roleName=function(e){return e.k==="home"?(P.home&&P.home.own?"Chez "+P.name:"Maison à vendre"):e.k==="epreuve"?"Tour des épreuves · étage "+(P.tw?P.tw.cur:1):_rn(e)}}
{const _eb=endBattle;endBattle=function(res){const src=BT&&BT.src;_eb(res);if(src&&src.tw&&res==="win"){const f=src.tw;P.tw.ok=1;P.dg=P.dg||{};P.dg["tw"+f]=1;if(f>P.tw.best)P.tw.best=f;const jw=60*f+(f%10===0?2000:0);P.jw+=jw;P.mat=P.mat||{};P.mat["Éclat magique"]=(P.mat["Éclat magique"]||0)+(f%5===0?2:0);
    toast("Étage "+f+" réussi ! +"+fmt(jw)+" J · record : "+P.tw.best,"gold");checkAch();save();hud()}if(src&&src.tw&&res==="lose")P.tw.cur=1}}
{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(INSIDE&&INT&&INT.k==="epreuve"&&INT.fights){P.dg=P.dg||{};const F=INT.fights[0];if(P.tw.ok)P.dg[F.key]=1;else delete P.dg[F.key]}
  if(!INSIDE&&!sp&&TWE&&typeof portalM!=="undefined"&&Math.abs(TWE.x-pl.x)<150&&Math.abs(TWE.z-pl.z)<150)drawMesh(portalM,mdl(TWE.x,ground(TWE.x,TWE.z),TWE.z,t*.6,1.2+Math.sin(t*2)*.05),[1.2,.8,1.6],.7)}}
ACH.push(["vi_tw10","Grimpeur","Atteindre l'étage 10 de la Tour des épreuves",()=>P.tw&&P.tw.best>=10,"Grimpeur de la Tour",2000],["vi_tw30","Sans limite","Atteindre l'étage 30 de la Tour des épreuves",()=>P.tw&&P.tw.best>=30,"Sans limite",6000],["vi_home","Chez soi","Acheter ta maison à Magnélia",()=>P.home&&P.home.own,"Propriétaire",1500]);

/* ================= PNJ : magies, choix ================= */
{const _t=talk;talk=function(n){if(!n)return _t.apply(this,arguments);
  for(const id in CHOIX){const C=CHOIX[id];if(C.npc===n.id&&active(id)&&!(P.chs&&P.chs[id])){const q=Q[id],s=step(id);if(s&&s.k==="talk"&&s.npc===n.id&&P.q[id].s===q.steps.length-1){
      return say(n.n,[C.ask],C.o.map((o,i)=>({t:o[0],f:()=>{P.chs=P.chs||{};P.chs[id]=i+1;applyCh(o[2]);say(n.n,o[1],null,()=>_t(n))}})))}}}
  if(LEARN[n.id]&&!n._skipL){const giv=Object.keys(Q).some(id=>Q[id].g===n.id&&qAvail(id))||actives().some(id=>{const s=step(id);return s&&s.k==="talk"&&s.npc===n.id});if(!giv&&learnTalk(n))return}
  n._skipL=0;return _t.apply(this,arguments)}}

/* ================= MENU : liens, réputation, saisons ================= */
GMC.splice(GMC.findIndex(c=>c[0]==="param"),0,["liens","💞","Liens"]);
{const _r=rGm;rGm=function(){_r();const m=$("gm"),main=m&&m.querySelector(".gmmain");if(!main)return;
  if(gmCat==="liens"){P.bond=P.bond||{};const all=P.team.concat(P.bench||[]).filter(t=>t.id!=="hero");
    main.insertAdjacentHTML("beforeend","<p>Saison : <b>"+SEAS[seasNow()]+"</b> (jour "+seasDay()+"/7) · Réputation : <b>"+(P.rep||0)+"</b>"+((P.rep||0)>=5?" (héros du peuple)":(P.rep||0)<=-5?" (mage de l'ombre)":"")+"</p><div class='mlist'>"+(all.length?all.map(t=>{const b=P.bond[t.id]||0;return'<div class="mcard"><div class="tx"><b>'+esc(tName(t.id))+'</b> <span class="hearts">'+"♥".repeat(b)+"♡".repeat(5-b)+"</span><small>+"+b*2+" % à toutes ses stats · combats ensemble : "+((P.bondx||{})[t.id]||0)+"/25</small></div></div>"}).join(""):"<p class='muted'>Recrute des coéquipiers pour tisser des liens.</p>")+
      "</div><p class='muted'>Le soir, hors des villes, appuie sur <b>C</b> pour allumer un feu de camp : l'équipe récupère et un coéquipier se confie (une fois par jour). À 3 cœurs, certains te demandent de les accompagner quelque part.</p>"+
      "<h4>Déplacements</h4><p class='muted'><b>F</b> : course magique (niv. 5, consomme des PMSH). "+(hasWings()?"<b>Ailes</b> : double saut, et maintiens Saut en l'air pour planer.":"Les Ailes de Pégase s'apprennent auprès du maître de Pégase d'Azur (niv. 15).")+"</p>")}
  if(gmCat==="outils"&&!main.querySelector("[data-dodge]")){main.insertAdjacentHTML("beforeend",'<div class="mlist" style="margin-top:8px"><div class="mcard"><div class="tx"><b>Esquive et parade en combat</b><small>'+(OPT.dodge===false?"désactivées":"activées")+' · appuie sur E ou Espace quand le cercle devient doré</small></div><button data-dodge>'+(OPT.dodge===false?"Activer":"Désactiver")+"</button></div></div>");
    main.querySelector("[data-dodge]").onclick=()=>{click();OPT.dodge=OPT.dodge===false;store.set("ft4-opt",OPT);rGm()}}}}

/* mise en place */
{const _il=initLife;initLife=function(){const r=_il.apply(this,arguments);try{pickHome();placeTower();wbOut()}catch(e){console.error(e)}return r}}
