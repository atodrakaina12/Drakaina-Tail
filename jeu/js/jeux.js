/* ===== Les Grands Jeux Magiques : tournoi complet sur six jours au Domus Flora ===== */
const GUILDS=[["dt","Drakaina Tail","#e85a2a",0],["sabre","Croc de Sabre","#c9a24a",.92],["lamya","Écaille de Lamya","#2a8a5a",.78],["pegase","Pégase d'Azur","#3a7ad8",.68],["sirene","Nageoire de Sirène","#2ab0c0",.62],["cerbere","Quatuor Cerbère","#a8301a",.56],["ogre","Ogre du Crépuscule","#6a1a2a",.34]];
const GEV=[["orbes","Jour 1 · La chasse aux orbes","Attrape un maximum d'orbes de lumière dans l'arène avant les autres guildes !"],["pandemonium","Jour 2 · Pandémonium","Choisis ta difficulté et enchaîne trois combats sans repos."],
  ["mpf","Jour 3 · Le Mesureur de Puissance","Frappe la sphère au bon moment : la plus grosse puissance magique l'emporte."],["labyrinthe","Jour 4 · Le Labyrinthe céleste","Traverse le labyrinthe dressé dans l'arène le plus vite possible."],
  ["duel","Jour 5 · Les duels","Combat en duo contre les dragons jumeaux de Croc de Sabre."],["finale","Jour 6 · La grande finale","Trois combats d'affilée contre les champions des meilleures guildes."]];
const PTS=[10,8,6,4,3,2,1];
Object.assign(K,{aurelien:{n:"Aurélien, champion de Pégase d'Azur",boss:1,l:32,hp:5200,atk:110,def:46,spd:12,xp:5000,jw:8000,weak:"tenebres",s:"knight",c:["#f4f4ff","#3a7ad8"],sp:"Parfum étincelant",sz:1.2},
  torvald:{n:"Torvald, saint d'Écaille de Lamya",boss:1,l:34,hp:6400,atk:120,def:52,spd:9,xp:6500,jw:10000,weak:"foudre",s:"golem",c:["#3a8a5a","#e8e0c8"],sp:"Dragon de roche",sz:1.4},
  minera:{n:"Minéra, princesse de Croc de Sabre",boss:1,l:36,hp:7600,atk:130,def:56,spd:12,xp:8000,jw:14000,weak:null,s:"knight",c:["#1a1a2a","#c9a24a"],sp:"Territoire",sz:1.25}});
Object.assign(Q,{g1:{ch:8,t:"Le tournoi des Grands Jeux Magiques",g:"organisateur",req:["s25"],rl:30,offer:()=>["Les vrais Grands Jeux commencent ! Six jours, six épreuves, sept guildes. Les meilleurs mages du royaume au Domus Flora.","Drakaina Tail est inscrite. Entre par la grande porte de l'arène et parle à l'arbitre Potiron."],
  steps:[{k:"gmg",o:"Remporte le tournoi des Grands Jeux Magiques au Domus Flora"},{k:"talk",npc:"organisateur",o:"Retourne voir l'organisateur des Grands Jeux",say:["Incroyable ! Drakaina Tail, première guilde de Fiora !","Le roi lui-même veut vous féliciter. Tenez : la couronne des champions et la récompense des Jeux."]}],xp:20000,jw:60000,items:{plume:3,hiether:3},gear:8}});
ACH.push(["gmg_win","Première guilde de Fiora","Remporter les Grands Jeux Magiques",()=>P.gmg&&P.gmg.won,"Champion des Grands Jeux",8000],["gmg_mpf","Puissance titanesque","Dépasser 9 000 au Mesureur de Puissance",()=>P.gmg&&P.gmg.mpf>=9000,"Titan du Domus",2000]);

/* entrée du Domus Flora (ancien espace) */
{const od=NPCDEF.find(d=>d[0]==="organisateur");if(od){od[2]=-23;od[3]=53}}
{const _nt=newTowns;newTowns=function(){for(let i=-3;i<=3;i++)for(let j=-3;j<=3;j++){if(Math.hypot(i*5,j*5)<=15)addC(290+i*5,40+j*5,3.6)}for(let i=0;i<24;i++){const a=i/24*6.283;if(Math.abs(a-Math.PI/2)<.2)continue;addC(290+Math.cos(a)*19,40+Math.sin(a)*19,2.6)}
  _nt.apply(this,arguments);try{const x=290,z=56.2,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x:x-2.6,y,z}),1.2,9,1.6,"#b89e72");box(g,T({x:x+2.6,y,z}),1.2,9,1.6,"#b89e72");box(g,T({x,y:y+8.2,z}),6.4,1.4,1.8,"#c9b28a");
  for(let i=0;i<GUILDS.length;i++){const a=i/GUILDS.length*6.283;box(CG(x,z),T({x:290+Math.cos(a)*16.5,y:y+10.5,z:40+Math.sin(a)*16.5,ry:-a}),.15,2.6,1.6,GUILDS[i][2])}
  ENTR.push({x,z:59.8,ox:0,oz:1,k:"arene",town:"crocus",seed:777,nm:"Domus Flora"})}catch(e){console.error(e)}}}
const GENT=()=>ENTR.find(e=>e.k==="arene");
{const _sp=stepPos;stepPos=function(id){const s=step(id);if(s&&s.k==="gmg"){const e=GENT();return e?[e.x,e.z]:null}return _sp(id)}}
{const _st=stepText;stepText=function(id){const s=step(id);if(s&&s.k==="gmg"){const G=P.gmg;return s.o+(G&&G.d?" (jour "+Math.min(6,G.d+1)+" / 6)":"")}return _st(id)}}
{const _rn=roleName;roleName=function(e){return e.k==="arene"?"Domus Flora":_rn(e)}}
IKIND.arene={n:"Domus Flora",w:96,d:96,h:28};
const gS=()=>{const G=P.gmg||(P.gmg={d:0,last:-1,pts:{},season:1,won:false,mpf:0});for(const g of GUILDS)if(G.pts[g[0]]==null)G.pts[g[0]]=0;return G};

/* --- l'arène --- */
function buildArena(e,g,H){const B=H.B,R=rngS(4242),skin=["#fde0c8","#e8b890","#c98a5a","#8a5a3a"];
  floorTiles(H,-48,48,-48,48,"#cdbb98","#bfae8a",4);wallsRect(H,-48,48,-48,48,26,"#c9b28a",[{s:"s",at:0,w:4,hh:5}],.8);
  H.C(0,0,30.5,30.5,.14,40,"#d8c08a",-.06);H.C(0,0,4,4,.16,24,"#c9a24a",-.04);
  for(let k=0;k<6;k++){const r=33+k*2.3,y=k*1.45;for(let i=0;i<44;i++){const a=i/44*6.283;if(Math.abs(a-Math.PI/2)<.2)continue;const x=Math.cos(a)*r,z=Math.sin(a)*r,w=6.283*r/44+.15;
      B(x,z,w,2.4,1.45,k%2?"#b89e72":"#c9b28a",y,false,{ry:-a+Math.PI/2});
      for(let q=0;q<3;q++){const u=(q-1)*w/3.2,px=x+Math.cos(a+Math.PI/2)*u,pz=z+Math.sin(a+Math.PI/2)*u,c=GUILDS[(i+k+q)%GUILDS.length][2];if(R()<.15)continue;
        B(px,pz,.5,.36,.8,R()<.5?c:["#e8e0d0","#3a3a5a","#8a3a2a","#2a6a4a"][(i+q)%4],y+1.45);H.S(px,y+2.55,pz,.22,skin[(i*3+q)%4],{},5,3)}}}
  for(let i=0;i<88;i++){const a=i/88*6.283;if(Math.abs(a-Math.PI/2)<.13)continue;addC(IX+Math.cos(a)*32,Math.sin(a)*32,1.1)}
  B(0,-46.5,26,.6,9,"#1a2a4a",13);B(0,-46.2,24,.3,7.6,"#6ac8ff",13.7,false,{w:-.9});
  GUILDS.forEach((gd,i)=>{const x=-36+i*12;B(x,-47.4,3.6,.2,7,gd[2],16);B(x,-47.2,1.6,.1,1.6,"#f4ecd8",19)});
  for(let i=0;i<8;i++){const a=i/8*6.283+.2;H.pillar(Math.cos(a)*45,Math.sin(a)*45,.9,26,"#b89e72")}for(let i=0;i<12;i++)H.torch(-46+i*8.4,-47.6,6);
  B(0,-40,8,4,3,"#5a3a20",8.7);B(0,-40,8.4,4.4,.2,"#c9a24a",11.7);
  const npcs=[],NPC=(x,z,n,lk,ex)=>{const q=Object.assign({id:"gmg_"+n,x:IX+x,z,n,look:lk,ry:0},ex||{});q.parts=charParts(Object.assign({seed:n,name:n},lk));npcs.push(q);addC(q.x,q.z,.6)};
  NPC(0,-24,"Arbitre Potiron",{robe:"#ff8a2a",robe2:"#3a2a1a",hair:"#3a7a2a",hat:"#ff8a2a"},{say:["Bienvenue aux Grands Jeux Magiques ! Kabo !"]});
  NPC(0,-39.6,"Commentateur Mathéo",{robe:"#2a2a3a",robe2:"#e8e0d0",hair:"#3a2418"},{say:["Quelle ambiance au Domus Flora ! Les sept guildes sont prêtes !"]});
  GUILDS.slice(1).forEach((gd,i)=>{const a=-2.6+i*.32,x=Math.cos(a)*27,z=Math.sin(a)*27;NPC(x,z,"Équipe "+gd[1],{robe:gd[2],robe2:"#2a2a2a",hair:["#2a1a10","#e8c070","#c8d8e8","#8a2a2a"][i%4]},{say:[["On va vous écraser, Drakaina Tail !","Que le meilleur gagne… et ce sera nous.","Nos mages sont prêts. Et les vôtres ?","Le public est avec nous aujourd'hui !","SAUVAAAGE !","Hé hé… tout le monde a un prix."][i]]})});
  const acts=[{x:0,z:-21.5,r:3,lbl:"Parler à l'arbitre (épreuve du jour)",f:gmgMenu},{x:-6,z:-21.5,r:2.4,lbl:"Voir le classement des guildes",f:()=>gmgBoard()}];
  if(GM.maze){const N=7,C=7,o=-N*C/2,MR=rngS(gS().season*97+13),wall=Array.from({length:N},()=>Array.from({length:N},()=>({n:1,e:1,s:1,w:1}))),vis=new Set(),st=[[3,6]];vis.add("3,6");
    while(st.length){const[cx,cz]=st[st.length-1],nb=[[0,-1,"n","s"],[1,0,"e","w"],[0,1,"s","n"],[-1,0,"w","e"]].map(d=>[cx+d[0],cz+d[1],d[2],d[3]]).filter(([x,z])=>x>=0&&z>=0&&x<N&&z<N&&!vis.has(x+","+z));
      if(!nb.length){st.pop();continue}const[nx,nz,a,b]=nb[Math.floor(MR()*nb.length)];wall[cz][cx][a]=0;wall[nz][nx][b]=0;vis.add(nx+","+nz);st.push([nx,nz])}
    wall[6][3].s=0;wall[0][3].n=0;const hedge=(x,z,w,d)=>{B(x,z,w,d,3.2,"#3a7a3a",0,true);B(x,z,w+.1,d+.1,.25,"#58a84a",3.2)};
    for(let z=0;z<N;z++)for(let x=0;x<N;x++){const c=wall[z][x],X=o+x*C,Z=o+z*C;if(c.n)hedge(X+C/2,Z,C+.5,.6);if(c.w)hedge(X,Z+C/2,.6,C+.5);if(x===N-1&&c.e)hedge(X+C,Z+C/2,.6,C+.5);if(z===N-1&&c.s)hedge(X+C/2,Z+C,C+.5,.6)}
    H.S(0,1.5,o-2,1,"#ffd84a",{w:-1.4},8,5)}
  return{w:96,d:96,h:28,npcs,acts,chests:[],name:"Domus Flora"}}
{const _bi=buildInterior;buildInterior=function(e){if(e.k!=="arene")return _bi(e);clearIntCollisions();const g=new Geo(),H=IBld(g),ss=seed;seed=777;let r;try{r=buildArena(e,g,H)}finally{seed=ss}
  if(intM)gl.deleteBuffer(intM.b);intM=upload(g);INT=Object.assign({k:"arene",npcs:[],acts:[],chests:[]},r);delete INT.dark}}

/* --- déroulement --- */
const GM={ev:null,maze:false,orbs:[],t:0,score:0,riv:{},series:null};
function ann(txt,sub){let e=$("gmgA");if(!e){e=document.createElement("div");e.id="gmgA";e.style.cssText="position:fixed;left:0;right:0;top:30%;text-align:center;z-index:65;pointer-events:none;color:#fff;font:800 34px Georgia,serif;text-shadow:0 3px 12px #000;transition:opacity .5s";document.body.appendChild(e)}
  e.innerHTML=esc(txt)+(sub?'<div style="font:600 17px system-ui;margin-top:6px;opacity:.9">'+esc(sub)+"</div>":"");e.style.opacity=1;clearTimeout(e._t);e._t=setTimeout(()=>e.style.opacity=0,2600)}
function cheer(v){if(!OPT.sound)return;try{const c=MZ2.ctx||(ac=ac||new(window.AudioContext||window.webkitAudioContext)());const n=c.sampleRate*1.6|0,b=c.createBuffer(1,n,c.sampleRate),d=b.getChannelData(0);for(let i=0;i<n;i++){const t=i/n;d[i]=(Math.random()*2-1)*Math.min(1,t*8)*(1-t)*(.6+.4*Math.sin(i*.002))}
  const s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();f.type="bandpass";f.frequency.value=1300;f.Q.value=.6;g.gain.value=(v||.25)*(OPT.vol==null?1:OPT.vol);s.buffer=b;s.connect(f);f.connect(g);g.connect(c.destination);s.start()}catch(e){}}
function gmgHud(t){let h=$("gmgH");if(!t){if(h)h.style.display="none";return}if(!h){h=document.createElement("div");h.id="gmgH";h.className="racehud";document.body.appendChild(h)}h.style.display="";h.textContent=t}
const canToday=()=>{const G=gS();return G.last!==(P.days||0)};
function gmgMenu(){if(!active("g1")||step("g1").k!=="gmg")return say("Arbitre Potiron",["Kabo ! Le tournoi n'a pas encore commencé pour toi.","Inscris ta guilde auprès de l'organisateur des Grands Jeux, sur la place de Crocéa."]);
  const G=gS();if(G.d>=6)return gmgFinal();const ev=GEV[G.d];if(GM.ev)return say("Arbitre Potiron",["L'épreuve est en cours ! Kabo !"]);
  if(!canToday())return say("Arbitre Potiron",["Bravo pour aujourd'hui ! L'épreuve suivante aura lieu demain.","Tu peux te reposer jusqu'au matin, si tu veux."],[{t:"Dormir jusqu'au lendemain",f:gmgSleep},{t:"Voir le classement",f:gmgBoard},{t:"Plus tard"}]);
  say("Arbitre Potiron",[ev[1]+" !",ev[2]],[{t:"C'est parti !",f:()=>gmgStart(ev[0])},{t:"Voir le classement",f:gmgBoard},{t:"Pas encore"}])}
function gmgSleep(){fade(()=>{P.days=(P.days||0)+1;P.time=.3;P.lastT=.3;P.team.forEach(t=>{t.hp=mhp(t.id);t.mp=mmp(t.id)});hud();toast("Une nuit à l'auberge Honey Bone… L'équipe est en pleine forme !","gold")})}
function rivals(base,spread){const r={};for(const g of GUILDS.slice(1))r[g[0]]=Math.max(0,base*g[3]*rf(1-spread,1+spread));return r}
function gmgStart(k){GM.ev=k;GM.t=0;GM.score=0;cheer(.3);ann(GEV.find(e=>e[0]===k)[1],"Que l'épreuve commence !");
  if(k==="orbes"){GM.orbs=[];for(let i=0;i<26;i++){const a=Math.random()*6.283,r=6+Math.random()*22;GM.orbs.push([IX+Math.cos(a)*r,Math.sin(a)*r])}GM.riv={};GUILDS.slice(1).forEach(g=>GM.riv[g[0]]=0);GM.next=2}
  else if(k==="pandemonium")say("Arbitre Potiron",["Choisis la difficulté. Plus elle est haute, plus chaque victoire rapporte de points !"],["D","C","B","A","S"].map((r,i)=>({t:"Rang "+r+" · monstres niv. "+Math.max(1,P.lvl-6+i*3),f:()=>{GM.series={n:0,i,lv:Math.max(1,P.lvl-6+i*3)};gmgFight()}})));
  else if(k==="mpf")mpfStart();
  else if(k==="labyrinthe"){GM.maze=true;const e=GENT();enterBuilding(e);setTimeout(()=>{GM.t=0;ann("Le labyrinthe céleste !","Rejoins l'étoile dorée au nord du labyrinthe")},900)}
  else if(k==="duel"){GM.series={n:0,duel:1};startBattle([{k:"jumeaux",l:30}],{gmg:"duel"})}
  else if(k==="finale"){GM.series={n:0,fin:["aurelien","torvald","minera"]};gmgFight()}}
const PANDE=["chevalier","golemP","spectre","yeti","loupN","demonL","wyverne"].filter(k=>K[k]&&!K[k].boss);
function gmgFight(){const S=GM.series;if(S.fin){const k=S.fin[S.n];ann("Finale · combat "+(S.n+1)+" / 3",K[k].n);setTimeout(()=>startBattle([{k,l:K[k].l}],{gmg:"fin"}),900);return}
  const n=2+(S.n>0?1:0),list=[];for(let i=0;i<n;i++)list.push({k:PANDE[Math.floor(Math.random()*PANDE.length)],l:S.lv+(i%2)});ann("Pandémonium · combat "+(S.n+1)+" / 3");setTimeout(()=>startBattle(list,{gmg:"pande"}),900)}
{const _eb=endBattle;endBattle=function(res){const src=BT&&BT.src;if(src&&src.gmg&&res==="lose"){_eb("flee");P.team.forEach(t=>{t.hp=Math.max(t.hp,Math.round(mhp(t.id)*.3))});hud();return gmgBattleEnd(src.gmg,false)}
  _eb(res);if(src&&src.gmg&&res==="win")gmgBattleEnd(src.gmg,true);else if(src&&src.gmg&&res==="flee")gmgBattleEnd(src.gmg,false)}}
function gmgBattleEnd(kind,won){const S=GM.series;if(!S)return;if(won){S.n++;cheer(.35)}
  if(kind==="pande"){if(won&&S.n<3)return setTimeout(gmgFight,1200);const sc=S.n*(S.i+1)*10;gmgResult(sc,rivals(42,.45),S.n+" victoire(s) au rang "+"DCBAS"[S.i]+" · "+sc+" points")}
  else if(kind==="duel"){gmgResult(won?100:20,rivals(62,.4),won?"Les dragons jumeaux sont à terre !":"Les dragons jumeaux l'emportent…")}
  else if(kind==="fin"){if(won&&S.n<3)return setTimeout(gmgFight,1400);gmgResult(S.n*40,rivals(70,.35),S.n+" champion(s) vaincu(s) sur 3")}}
function gmgResult(score,riv,txt){GM.ev=null;GM.series=null;GM.maze=false;gmgHud(null);const G=gS(),list=[["dt",score]].concat(Object.entries(riv)).sort((a,b)=>b[1]-a[1]);list.forEach((r,i)=>G.pts[r[0]]+=PTS[i]);
  const rk=list.findIndex(r=>r[0]==="dt")+1;G.d++;G.last=P.days||0;save();cheer(rk<=2?.45:.2);ann(rk===1?"Drakaina Tail remporte l'épreuve !":"Drakaina Tail termine "+rk+(rk===1?"re":"e"),txt);
  setTimeout(()=>gmgBoard("Résultats de l'épreuve",list,rk),1800)}
function gmgBoard(title,list,rk){const G=gS(),T=GUILDS.map(g=>[g,G.pts[g[0]]]).sort((a,b)=>b[1]-a[1]),mx=Math.max(1,...T.map(t=>t[1]));
  openPanel("<h3>🏟️ "+esc(title||"Classement des Grands Jeux")+"</h3>"+(list?"<p>"+list.map((r,i)=>(i+1)+". "+esc(GUILDS.find(g=>g[0]===r[0])[1])+" (+"+PTS[i]+")").join(" · ")+"</p>":"")+
    "<p class='muted'>Après "+G.d+" épreuve(s) sur 6 · saison "+G.season+"</p><div class='mlist'>"+T.map(([g,p],i)=>'<div class="mcard"'+(g[0]==="dt"?' style="border-color:#ffd84a"':"")+'><b class="rk" style="background:'+g[2]+'">'+(i+1)+'</b><div class="tx"><b>'+esc(g[1])+'</b><small><span style="display:inline-block;height:7px;border-radius:4px;background:'+g[2]+";width:"+Math.round(p/mx*160)+'px"></span> '+p+" pts</small></div></div>").join("")+"</div><button class='cta' data-x>Fermer</button>")}
function gmgFinal(){const G=gS(),T=GUILDS.map(g=>[g[0],G.pts[g[0]]]).sort((a,b)=>b[1]-a[1]);if(T[0][0]==="dt"){if(!G.won){G.won=true;P.title="Champion des Grands Jeux";cheer(.6);ann("DRAKAINA TAIL EST LA PREMIÈRE GUILDE DE FIORA !","Le Domus Flora explose de joie");if(active("g1")&&step("g1").k==="gmg")advance("g1");checkAch();save();hud()}
    return say("Arbitre Potiron",["Kabo ! Drakaina Tail remporte les Grands Jeux Magiques !","Va voir l'organisateur sur la place, il a ta récompense."])}
  say("Arbitre Potiron",["Les Jeux sont terminés… "+GUILDS.find(g=>g[0]===T[0][0])[1]+" l'emporte cette année.","Drakaina Tail peut retenter sa chance lors de la prochaine saison !"],[{t:"Recommencer une nouvelle saison",f:()=>{const s=G.season+1;P.gmg={d:0,last:-1,pts:{},season:s,won:false,mpf:G.mpf};gS();save();toast("Saison "+s+" des Grands Jeux !","gold")}},{t:"Plus tard"}])}
/* épreuve des orbes et du labyrinthe */
{const _u=update;update=function(dt){_u(dt);if(!GM.ev||BT||!INSIDE||!INT||INT.k!=="arene")return;GM.t+=dt;
  if(GM.ev==="orbes"){for(let i=GM.orbs.length-1;i>=0;i--){const o=GM.orbs[i];if(Math.hypot(o[0]-pl.x,o[1]-pl.z)<1.8){GM.orbs.splice(i,1);GM.score++;beep(880+GM.score*20,.08,"triangle",.05)}}
    GM.next-=dt;if(GM.next<=0&&GM.orbs.length){GM.next=1.1+Math.random()*1.6;const g=GUILDS.slice(1)[Math.floor(Math.random()*6)];if(Math.random()<g[3]){GM.riv[g[0]]++;GM.orbs.splice(Math.floor(Math.random()*GM.orbs.length),1);toast(g[1]+" attrape un orbe !")}}
    gmgHud("✨ Orbes : "+GM.score+" · restants : "+GM.orbs.length+" · "+Math.max(0,75-GM.t).toFixed(0)+" s");if(!GM.orbs.length||GM.t>75){const r={};for(const k in GM.riv)r[k]=GM.riv[k];gmgResult(GM.score,r,GM.score+" orbes attrapés")}}
  if(GM.ev==="labyrinthe"&&GM.maze){gmgHud("🌿 Labyrinthe · "+GM.t.toFixed(1)+" s");if(pl.z<-26&&Math.abs(pl.x-IX)<4){const t=GM.t,sc=Math.max(0,Math.round(200-t)),riv=rivals(110,.35);gmgResult(sc,riv,"Sorti en "+t.toFixed(1)+" s");const e=GENT();setTimeout(()=>enterBuilding(e),2600)}
    else if(GM.t>150){gmgResult(0,rivals(110,.35),"Temps écoulé…");const e=GENT();setTimeout(()=>enterBuilding(e),2600)}}}}
let ORBM=null;{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(sp||!INSIDE||!INT||INT.k!=="arene"||GM.ev!=="orbes")return;if(!ORBM){const g=new Geo();sph(g,T({w:-1.6}),.45,"#fff6a8",8,5);ORBM=upload(g)}GM.orbs.forEach((o,i)=>drawMesh(ORBM,mdl(o[0],1+Math.sin(t*3+i)*.25,o[1],0,1)))}}
/* mesureur de puissance */
function mpfStart(){panel=true;clearInput();const S={n:0,best:0,p:0,dir:1,v:1.4};const e=document.createElement("div");e.className="fishg";e.id="mpfG";e.innerHTML='<b>💥 Mesureur de Puissance</b><div id="mpT">3 essais : frappe quand le curseur est au centre !</div><div class="tr"><div class="ok" style="left:44%;width:12%"></div><div class="cur" id="mpC"></div></div><div id="mpV" style="font:800 26px system-ui">—</div><small>E / Espace / clic pour frapper</small>';document.body.appendChild(e);
  const pw=()=>stat("hero","mag")+stat("hero","atk")+P.team.reduce((a,t)=>a+stat(t.id,"mag")*.25,0);
  const key=ev=>{if(ev.type==="pointerdown"||ev.key==="e"||ev.key==="E"||ev.key===" "||ev.key==="Enter"){ev.stopImmediatePropagation();ev.preventDefault();if(S.lock)return;const q=Math.max(0,1-Math.abs(S.p-.5)/.5),v=Math.round(pw()*(18+q*q*44)*rf(.96,1.04));S.best=Math.max(S.best,v);S.n++;$("mpV").textContent=fmt(v);cheer(.15+q*.3);S.lock=1;S.v+=.35;
      setTimeout(()=>{S.lock=0;if(S.n>=3){document.removeEventListener("keydown",key,true);document.removeEventListener("pointerdown",key,true);e.remove();panel=false;S.done=1;const G=gS();G.mpf=Math.max(G.mpf||0,S.best);gmgResult(S.best,rivals(pw()*34,.3),"Puissance mesurée : "+fmt(S.best));checkAch()}},900)}};
  document.addEventListener("keydown",key,true);document.addEventListener("pointerdown",key,true);const loop=()=>{if(S.done)return;if(!S.lock){S.p+=S.dir*S.v*.016;if(S.p>1||S.p<0){S.dir*=-1;S.p=clamp(S.p,0,1)}const c=$("mpC");if(c)c.style.left=S.p*100+"%"}requestAnimationFrame(loop)};loop()}
/* l'organisateur renvoie vers l'arène */
{const _t=talk;talk=function(n){if(n&&n.id==="gmg_Arbitre Potiron")return gmgMenu();if(n&&n.id==="organisateur"&&active("g1")&&step("g1").k==="gmg")return say(n.n,["Le tournoi se déroule au Domus Flora, juste à côté. L'arbitre Potiron t'attend au centre de l'arène !"],[{t:"Entrer dans le Domus Flora",f:()=>{const e=GENT();if(e)enterBuilding(e)}},{t:"Plus tard"}]);return _t.apply(this,arguments)}}
{const _m=mark;mark=function(n){if(n&&n.id==="organisateur"&&active("g1")&&step("g1").k==="gmg")return"?";return _m(n)}}

/* ===== Musique : thèmes composés ===== */
const CHD={I:[0,4,7],ii:[2,5,9],iii:[4,7,11],IV:[5,9,12],V:[7,11,14],vi:[9,12,16],i:[0,3,7],iv:[5,8,12],v:[7,10,14],VI:[8,12,15],III:[3,7,10],VII:[10,14,17],bII:[1,5,8],VM:[7,11,14],IVd:[5,9,12]};
const MTHEMES={
 plaine:{bpm:96,root:62,ch:["I","V","vi","IV","I","V","IV","V"],mel:[[[7,2],[9,1],[11,1],[12,3],[11,1]],[[9,4],[7,2],[4,2]],[[4,2],[7,2],[11,3],[9,1]],[[7,6],[null,2]],[[12,2],[14,2],[16,3],[14,1]],[[14,2],[12,2],[11,2],[9,2]],[[7,2],[9,2],[11,2],[7,2]],[[9,6],[null,2]]],arp:1},
 ville:{bpm:112,root:65,ch:["I","IV","V","I","vi","IV","V","I"],mel:[[[0,1],[4,1],[7,2],[9,2],[7,2]],[[9,2],[12,2],[9,2],[5,2]],[[7,3],[5,1],[4,2],[2,2]],[[0,4],[null,2],[7,2]],[[9,2],[12,2],[16,2],[14,2]],[[12,2],[9,2],[12,4]],[[14,2],[11,2],[7,2],[11,2]],[[12,6],[null,2]]],arp:1,bass:"march"},
 foret:{bpm:76,root:57,ch:["i","VII","IVd","i","i","v","IVd","VII"],mel:[[[7,4],[10,2],[12,2]],[[14,4],[12,2],[10,2]],[[9,6],[7,2]],[[7,8]],[[3,2],[5,2],[7,4]],[[10,4],[7,2],[5,2]],[[9,4],[12,4]],[[10,6],[null,2]]],arp:1},
 mer:{bpm:66,root:63,ch:["I","vi","IV","V","I","vi","ii","V"],mel:[[[4,3],[7,1],[12,4]],[[11,4],[9,4]],[[9,3],[7,1],[5,4]],[[7,8]],[[4,3],[7,1],[14,4]],[[12,4],[11,2],[9,2]],[[9,4],[12,4]],[[12,8]]],arp:1},
 neige:{bpm:60,root:64,ch:["I","iii","IV","I","vi","IV","V","I"],mel:[[[16,4],[19,4]],[[14,8]],[[12,4],[9,4]],[[7,8]],[[9,4],[12,4]],[[14,4],[12,2],[9,2]],[[11,8]],[[12,8]]],arp:.5},
 nuit:{bpm:58,root:60,ch:["I","vi","IV","V","I","vi","IV","V"],mel:[[[7,3],[9,1],[7,4]],[[4,8]],[[5,3],[7,1],[9,4]],[[7,8]],[[12,3],[11,1],[9,4]],[[7,4],[4,4]],[[5,4],[2,4]],[[0,8]]],arp:.6},
 interieur:{bpm:88,root:67,ch:["I","IV","I","V","I","IV","V","I"],mel:[[[4,2],[5,2],[7,4]],[[9,4],[7,4]],[[4,2],[2,2],[0,4]],[[2,8]],[[4,2],[5,2],[7,4]],[[9,2],[12,2],[9,4]],[[7,4],[2,4]],[[0,8]]],arp:.7},
 donjon:{bpm:70,root:50,ch:["i","iv","i","VM","VI","iv","VM","i"],mel:[[[0,4],[3,2],[2,2]],[[0,4],[-1,4]],[[0,2],[3,2],[7,4]],[[6,8]],[[8,4],[7,4]],[[5,4],[3,4]],[[2,4],[-1,4]],[[0,8]]],arp:.5,dark:1},
 combat:{bpm:150,root:52,ch:["i","VI","III","VII","i","VI","iv","VM"],mel:[[[12,1],[12,1],[15,2],[14,2],[12,2]],[[10,2],[12,2],[15,4]],[[15,1],[15,1],[17,2],[19,2],[17,2]],[[14,4],[10,4]],[[12,1],[12,1],[15,2],[19,2],[17,2]],[[15,2],[12,2],[15,2],[20,2]],[[17,2],[15,2],[12,2],[10,2]],[[11,4],[14,4]]],drum:1,bass:"pump"},
 boss:{bpm:160,root:48,ch:["i","bII","i","VM","iv","VI","bII","VM"],mel:[[[12,2],[13,2],[12,2],[7,2]],[[13,4],[17,4]],[[15,2],[12,2],[8,2],[7,2]],[[11,4],[14,4]],[[17,2],[15,2],[12,2],[17,2]],[[20,4],[19,4]],[[18,2],[13,2],[17,2],[13,2]],[[11,6],[null,2]]],drum:1,bass:"pump",dark:1},
 jeux:{bpm:120,root:58,ch:["I","IV","V","I","I","vi","IV","V"],mel:[[[0,1],[0,1],[0,1],[7,5]],[[9,2],[12,2],[9,2],[5,2]],[[7,2],[11,2],[14,4]],[[12,8]],[[12,1],[12,1],[12,1],[16,5]],[[14,2],[12,2],[9,4]],[[9,2],[12,2],[14,2],[12,2]],[[14,6],[null,2]]],drum:1,bass:"march"}};
for(const k in MTHEMES){const th=MTHEMES[k],ev={};th.mel.forEach((bar,b)=>{let s=b*8;for(const[n,d]of bar){if(n!=null)ev[s]=[n,d];s+=d}});th.ev=ev}
{const _mn=moodNow;moodNow=function(){if(!BT&&INSIDE&&INT&&INT.k==="arene")return"jeux";return _mn()}}
function mLead(f,t,d,v,out,soft){const c=MZ2.ctx,o1=c.createOscillator(),o2=c.createOscillator(),lf=c.createOscillator(),lg=c.createGain(),g=c.createGain(),fl=c.createBiquadFilter();o1.type=soft?"sine":"triangle";o2.type=soft?"triangle":"square";o1.frequency.value=f;o2.frequency.value=f*1.003;
  lf.frequency.value=5.2;lg.gain.value=f*.006;lf.connect(lg);lg.connect(o1.frequency);lg.connect(o2.frequency);fl.type="lowpass";fl.frequency.value=soft?2200:2600;const m=c.createGain();m.gain.value=.22;o2.connect(m);m.connect(fl);o1.connect(fl);fl.connect(g);g.connect(out);
  g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(v,t+.03);g.gain.setValueAtTime(v*.85,t+Math.max(.04,d-.08));g.gain.exponentialRampToValueAtTime(.0005,t+d+.12);for(const o of[o1,o2,lf]){o.start(t);o.stop(t+d+.2)}}
musGame=function(){const want=OPT.gmus!==false&&OPT.music&&OPT.sound&&P&&built&&$("vPlay").classList.contains("on")&&!STUDIO;if(!want){if(MZ2.g)MZ2.g.gain.setTargetAtTime(0,MZ2.ctx.currentTime,.4);return}
  if(!MZ2.ctx){try{MZ2.ctx=new(window.AudioContext||window.webkitAudioContext)();MZ2.g=MZ2.ctx.createGain();MZ2.g.gain.value=0;MZ2.g.connect(MZ2.ctx.destination);MZ2.next=MZ2.ctx.currentTime+.1}catch(e){return}}
  const c=MZ2.ctx;if(c.state==="suspended")c.resume();const mood=moodNow(),M=MTHEMES[mood]||MTHEMES.plaine,tv=.2*(OPT.mvol==null?.6:OPT.mvol)*(OPT.vol==null?1:OPT.vol)*(mood==="nuit"||mood==="interieur"?.7:1);
  if(mood!==MZ2.mood){MZ2.mood=mood;MZ2.g.gain.setTargetAtTime(0,c.currentTime,.25);MZ2.step=0;MZ2.next=Math.max(MZ2.next,c.currentTime+.7)}MZ2.g.gain.setTargetAtTime(tv,c.currentTime+.6,.8);
  const sp=60/M.bpm/2,R=M.root;while(MZ2.next<c.currentTime+.4){const t=MZ2.next,s=MZ2.step%64,loop=Math.floor(MZ2.step/64),bar=Math.floor(s/8),ch=CHD[M.ch[bar]],out=MZ2.g;
    if(s%8===0){ch.forEach(n=>mNote(mf(R+n),t,sp*8,M.dark?"sawtooth":"triangle",M.dark?.018:.045,out));mNote(mf(R-12+ch[0]),t,sp*(M.bass?2:8),"sine",.2,out)}
    if(M.bass==="pump"&&s%2===0&&s%8)mNote(mf(R-12+ch[0]),t,sp*1.6,"sine",.16,out);if(M.bass==="march"&&s%4===0&&s%8)mNote(mf(R-12+ch[2]),t,sp*2,"sine",.14,out);if(!M.bass&&s%8===4)mNote(mf(R-12+ch[2]),t,sp*4,"sine",.12,out);
    if(M.arp&&!M.drum){const n=ch[[0,1,2,1][s%4]]+12;mNote(mf(R+n),t,sp*1.6,"triangle",.028*M.arp,out)}
    const e=M.ev[s];if(e){const n=e[0]+12+(loop%2&&!M.drum?12:0);mLead(mf(R+n),t,sp*e[1]*.95,M.drum?.07:.06,out,loop%2===1)}
    if(M.drum){if(s%4===0)mDrum(t,false);if(s%2===1)mDrum(t,true);if(s%8===4)mDrum(t+.001,true)}MZ2.step++;MZ2.next+=sp}};
