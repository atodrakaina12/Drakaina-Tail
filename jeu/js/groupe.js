/* =====================================================================
   groupe.js : V1.1, groupe d'amis avec chef, invitations, expulsion,
   barre d'équipe sur le côté
   ===================================================================== */
const PARTY={leader:null,members:[],invites:{}};
const inParty=()=>PARTY.members.length>1;
const isLeader=()=>PARTY.leader===accUid();
function partySend(to,ev,d){return rtBc("realtime:drk-p-"+to,ev,Object.assign({to,from:accUid()},d||{}))}
function partyState(){if(!isLeader())return;const d={to:"*",leader:PARTY.leader,members:PARTY.members.slice()};rtBc(SOC.myT,"pstate",d)}
function partySet(leader,members){const me=accUid(),was=inParty();PARTY.leader=members.length>1?leader:null;PARTY.members=members.length>1?members.slice():[];
  socProfiles(PARTY.members).then(()=>{partyBar();if($("socHub")&&$("socHub").classList.contains("on")&&SOC.tab==="groupe")socHub()}).catch(()=>{});
  for(const id of PARTY.members)if(id!==me&&!SOC.joins["realtime:drk-p-"+id])rtJoin("drk-p-"+id,{},{bc:(ev,pl)=>socGhostMsg(id,ev,pl)});partyBar()}
function partyInvite(id){if(PARTY.members.length>=6)return toast("Le groupe est complet (6 joueurs).");if(inParty()&&!isLeader())return toast("Seul le chef du groupe peut inviter.");
  const me=accUid();if(!inParty()){PARTY.leader=me;PARTY.members=[me]}
  if(partySend(id,"pinv",{leader:PARTY.leader,members:PARTY.members}))toast("Invitation envoyée à "+socN(SOC.prof[id]),"gold");else toast("Ton ami n'est pas joignable pour le moment.")}
function partyKick(id){if(!isLeader()||id===accUid())return;PARTY.members=PARTY.members.filter(m=>m!==id);partySend(id,"pkick",{});partyState();if(PARTY.members.length<2)partySet(null,[]);toast(socN(SOC.prof[id])+" a été expulsé du groupe.");partyBar()}
function partyPromote(id){if(!isLeader()||!PARTY.members.includes(id))return;PARTY.leader=id;rtBc(SOC.myT,"pstate",{to:"*",leader:id,members:PARTY.members.slice()});partySend(id,"plead",{members:PARTY.members.slice()});toast(socN(SOC.prof[id])+" est maintenant chef du groupe.");partyBar()}
function partyLeave(){if(!inParty())return;const me=accUid();if(isLeader()){const rest=PARTY.members.filter(m=>m!==me);if(rest.length>=2){rtBc(SOC.myT,"pstate",{to:"*",leader:me,members:PARTY.members.slice()});partySend(rest[0],"plead",{members:rest})}else if(rest.length===1)partySend(rest[0],"pkick",{soft:1})}
  else partySend(PARTY.leader,"pleave",{});partySet(null,[]);toast("Tu as quitté le groupe.")}
function partyOn(ev,d,via){const me=accUid();if(!d||!me)return;if(d.to!==me&&d.to!=="*")return;const from=d.from||via;
  if(ev==="pinv"){if(inParty()&&PARTY.leader!==from)return partySend(from,"pbusy",{});PARTY.invites[from]=Date.now();socProfiles([from]).then(()=>partyPrompt(from))}
  else if(ev==="pacc"||ev==="pjoin"){if(!(isLeader()||!inParty()))return partySend(from,"pnot",{leader:PARTY.leader});if(!SOC.friends.some(f=>f.p.id===from)&&!PARTY.members.includes(from)&&ev==="pjoin")return;
    if(ev==="pacc"&&!PARTY.invites2?.[from]&&!isLeader())return;if(!inParty()){PARTY.leader=me;PARTY.members=[me]}if(PARTY.members.length>=6)return partySend(from,"pfull",{});
    if(!PARTY.members.includes(from))PARTY.members.push(from);partySet(PARTY.leader,PARTY.members);partyState();socProfiles([from]).then(()=>toast("👥 "+socN(SOC.prof[from])+" a rejoint ton groupe. Tu es le chef : tu peux l'expulser depuis le Social (O).","gold"))}
  else if(ev==="pstate"){if(!d.members||!d.members.includes(me)){if(inParty()&&PARTY.leader===from&&from!==me){partySet(null,[]);toast("Tu n'es plus dans le groupe.")}return}partySet(d.leader,d.members)}
  else if(ev==="plead"){if(d.members&&d.members.includes(me)){PARTY.leader=me;partySet(me,d.members);partyState();toast("👑 Tu es maintenant chef du groupe.","gold")}}
  else if(ev==="pkick"){if(PARTY.leader===from||!inParty()){partySet(null,[]);toast(d.soft?"Le groupe a été dissous.":"Tu as été retiré du groupe.")}}
  else if(ev==="pleave"){if(isLeader()){PARTY.members=PARTY.members.filter(m=>m!==from);if(PARTY.members.length<2)partySet(null,[]);else{partySet(PARTY.leader,PARTY.members);partyState()}toast(socN(SOC.prof[from])+" a quitté le groupe.")}}
  else if(ev==="pbusy")toast(socN(SOC.prof[from])+" est déjà dans un autre groupe.");
  else if(ev==="pfull")toast("Ce groupe est complet.");
  else if(ev==="pnot")toast("Ce joueur n'est pas le chef de son groupe.")}
PARTY.invites2={};
{const _pi=partyInvite;partyInvite=function(id){PARTY.invites2[id]=Date.now();return _pi(id)}}
function partyPrompt(from){const p=SOC.prof[from]||{pseudo:"?"};let el=$("partyInv");if(!el){el=document.createElement("div");el.id="partyInv";document.body.appendChild(el)}
  el.innerHTML='<div class="pi">'+socAv(p)+'<div class="t"><b>'+socNH(p)+'</b><small>t\'invite dans son groupe</small></div><button class="g" id="piY">Rejoindre</button><button id="piN">Refuser</button></div>';el.style.display="block";
  const close=()=>{el.style.display="none"};$("piY").onclick=()=>{close();partySend(from,"pacc",{});toast("Tu rejoins le groupe de "+socN(p),"gold")};$("piN").onclick=close;clearTimeout(el._t);el._t=setTimeout(close,30000)}

/* messages reçus sur mon canal et sur ceux des amis */
{const _mc=socMyChan;socMyChan=function(){_mc.apply(this,arguments);const j=SOC.joins[SOC.myT];if(j)j.h.bc=(ev,d)=>{if(ev[0]==="p")partyOn(ev,d,d&&d.from)}}}
{const _gm=socGhostMsg;socGhostMsg=function(id,ev,d){if(ev&&ev[0]==="p"&&ev!=="pos"){partyOn(ev,d,id);return}return _gm.apply(this,arguments)}}
/* garder le lien avec les membres du groupe même s'ils ne sont pas amis */
{const _wf=socWatchFriends;socWatchFriends=function(){_wf.apply(this,arguments);for(const id of PARTY.members)if(id!==accUid()&&!SOC.joins["realtime:drk-p-"+id])rtJoin("drk-p-"+id,{},{bc:(ev,pl)=>socGhostMsg(id,ev,pl)})}}
/* « Rejoindre » un ami = entrer dans son groupe */
{const _jf=socJoinFriend;socJoinFriend=function(id){const g=SOC.ghosts[id];const ok=g&&Date.now()-g.t<15000&&!g.room&&!INSIDE&&!BT&&!BOAT.on;_jf.apply(this,arguments);if(ok&&!PARTY.members.includes(id)){if(inParty()&&!isLeader())partyLeave();partySend(id,"pjoin",{})}}}
/* PV et PM envoyés avec la position, pour la barre d'équipe */
{const _bc=rtBc;rtBc=function(t,ev,d){if(t===SOC.myT&&(ev==="pos"||ev==="hi")&&P&&P.team&&P.team[0]){const h=P.team[0];d.hp=[Math.round(h.hp),Math.round(mhp(h.id))];d.mp=[Math.round(h.mp),Math.round(mmp(h.id))];d.nm=P.name}return _bc(t,ev,d)}}
{const _gm=socGhostMsg;socGhostMsg=function(id,ev,d){const r=_gm.apply(this,arguments);const g=SOC.ghosts[id];if(g&&d){if(d.hp)g.hp=d.hp;if(d.mp)g.mp=d.mp}if(PARTY.members.includes(id))partyBarSoon();return r}}

/* ----- barre d'équipe (discrète, à gauche) ----- */
let pbT=null;const partyBarSoon=()=>{if(!pbT)pbT=setTimeout(()=>{pbT=null;partyBar()},400)};
function partyBar(){socCss();let b=$("partyBar");if(!b){b=document.createElement("div");b.id="partyBar";document.body.appendChild(b);const st=document.createElement("style");st.textContent=`
#partyBar{position:fixed;left:60px;top:126px;z-index:55;display:none;flex-direction:column;gap:5px;width:178px;pointer-events:auto}
#partyBar .pm{background:linear-gradient(90deg,#1a0820d8,#1a082080);border:1px solid #c9a24a44;border-radius:10px;padding:4px 7px;font-size:11.5px;color:#f3e8ff;cursor:pointer;position:relative}
#partyBar .pm b{display:flex;align-items:center;gap:4px;font-size:12px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}#partyBar .pm b small{opacity:.65;font-weight:700;margin-left:auto}
#partyBar .bar{height:4px;border-radius:3px;background:#ffffff1c;margin-top:3px;overflow:hidden}#partyBar .bar i{display:block;height:100%;background:linear-gradient(90deg,#4ee0a8,#2ab070)}#partyBar .bar.m i{background:linear-gradient(90deg,#6ab8ff,#3a7ad8)}
#partyBar .pm.off{opacity:.45}#partyBar .x{position:absolute;right:-7px;top:-7px;display:none;width:18px;height:18px;border-radius:50%;border:0;background:#ff3b5c;color:#fff;font-size:11px;line-height:18px;cursor:pointer;padding:0}#partyBar .pm:hover .x{display:block}
#partyBar .hd{font-size:10.5px;letter-spacing:1.5px;color:#ffd86b;font-weight:900;text-transform:uppercase;padding-left:2px;text-shadow:0 1px 3px #000}
#partyInv{position:fixed;top:90px;left:50%;transform:translateX(-50%);z-index:240;display:none}#partyInv .pi{display:flex;align-items:center;gap:10px;background:linear-gradient(#2a1030f4,#1a0820f4);border:2px solid #c9a24a;border-radius:16px;padding:10px 14px;box-shadow:0 14px 40px #000a;color:#f3e8ff}
#partyInv .t b{display:block}#partyInv .t small{opacity:.75}#partyInv button{border:1px solid #ffffff2a;background:#ffffff14;color:#f3e8ff;border-radius:10px;padding:7px 11px;font-weight:800;cursor:pointer}#partyInv button.g{background:linear-gradient(#ffd97a,#e8a630);color:#2a0508;border:0}`;document.head.appendChild(st)}
  const show=inParty()&&typeof P!=="undefined"&&P&&!BT&&$("vPlay")&&$("vPlay").classList.contains("on");b.style.display=show?"flex":"none";if(!show)return;const me=accUid();
  b.innerHTML='<div class="hd">Groupe · '+PARTY.members.length+'/6</div>'+PARTY.members.map(id=>{const p=id===me?Object.assign({},ACC.prof,{id}):SOC.prof[id]||{id,pseudo:"?"},g=SOC.ghosts[id],self=id===me,on=self||(g&&Date.now()-g.t<20000);
    const hp=self&&P.team[0]?[P.team[0].hp,mhp(P.team[0].id)]:g&&g.hp,mp=self&&P.team[0]?[P.team[0].mp,mmp(P.team[0].id)]:g&&g.mp,lv=self?P.lvl:(g&&g.lvl)||p.lvl||1,dist=!self&&g&&on&&!g.room&&!INSIDE?Math.round(Math.hypot(g.x-pl.x,g.z-pl.z)):null;
    return'<div class="pm'+(on?"":" off")+'" data-pc="'+id+'"><b>'+(PARTY.leader===id?"👑 ":"")+socE(p.pseudo||"?")+"<small>niv. "+lv+(dist!=null?" · "+(dist>999?(dist/1000).toFixed(1)+" km":dist+" m"):"")+"</small></b>"+
      '<div class="bar"><i style="width:'+(hp?Math.max(0,Math.min(100,hp[0]/hp[1]*100)):100)+'%"></i></div><div class="bar m"><i style="width:'+(mp?Math.max(0,Math.min(100,mp[0]/mp[1]*100)):100)+'%"></i></div>'+
      (isLeader()&&!self?'<button class="x" data-kick="'+id+'" title="Expulser">✕</button>':"")+"</div>"}).join("");
  b.querySelectorAll("[data-pc]").forEach(e=>e.onclick=ev=>{if(ev.target.dataset.kick){ev.stopPropagation();if(confirm("Expulser "+socN(SOC.prof[ev.target.dataset.kick])+" du groupe ?"))partyKick(ev.target.dataset.kick);return}if(e.dataset.pc!==me)playerCard(e.dataset.pc)})}
setInterval(()=>{if(inParty()){partyBar();const L=PARTY.leader;if(L&&L!==accUid()){const g=SOC.ghosts[L];if(!g||Date.now()-g.t>120000){if(!g||Date.now()-g.t>120000){partySet(null,[]);toast("Le chef du groupe s'est déconnecté : le groupe est dissous.")}}}}else{const b=$("partyBar");if(b)b.style.display="none"}},1500);

/* ----- onglet « Groupe » dans le Social ----- */
{const _sh=socHub;socHub=function(){_sh.apply(this,arguments);const h=$("socHub");if(!h||!h.classList.contains("on"))return;const tabs=h.querySelector(".htabs");
  if(tabs&&!tabs.querySelector('[data-tab="groupe"]')){const bt=document.createElement("button");bt.dataset.tab="groupe";bt.innerHTML="Groupe"+(inParty()?"<i>"+PARTY.members.length+"</i>":"");if(SOC.tab==="groupe")bt.className="on";bt.onclick=()=>{SOC.tab="groupe";socHub()};tabs.insertBefore(bt,tabs.children[1]||null)}
  if(SOC.tab!=="groupe")return;tabs.querySelectorAll("button").forEach(b=>b.classList.toggle("on",b.dataset.tab==="groupe"));const body=h.querySelector(".hbody"),me=accUid(),lead=isLeader();
  const mem=PARTY.members.map(id=>{const p=id===me?Object.assign({},ACC.prof,{id}):SOC.prof[id]||{id,pseudo:"?"};return'<div class="card">'+socAv(p)+'<div class="who"><b>'+(PARTY.leader===id?"👑 ":"")+socNH(p)+(id===me?" <small>(toi)</small>":"")+"</b><small>"+(PARTY.leader===id?"Chef du groupe":"Membre")+"</small></div>"+
    (lead&&id!==me?'<button class="btn" data-prom="'+id+'">👑 Nommer chef</button><button class="btn r" data-pk="'+id+'">Expulser</button>':"")+"</div>"}).join("");
  const can=SOC.friends.filter(({p})=>!PARTY.members.includes(p.id)&&socOn(p));
  body.innerHTML='<div class="sec">Mon groupe '+(inParty()?"· "+PARTY.members.length+"/6":"")+'</div>'+(inParty()?mem+'<button class="btn r" id="pLeave" style="margin-top:6px">Quitter le groupe</button>':'<div class="empty">Tu n\'es dans aucun groupe.<br>Invite un ami en ligne ci-dessous, ou utilise « Rejoindre » sur un ami : tu entreras dans son groupe.</div>')+
    '<div class="sec" style="margin-top:18px">Inviter un ami en ligne</div>'+(can.length?can.map(({p})=>'<div class="card">'+socAv(p)+'<div class="who"><b>'+socNH(p)+"</b><small>Niveau "+(p.lvl||1)+'</small></div><button class="btn g" data-pinv="'+p.id+'">Inviter</button></div>').join(""):'<div class="hint">Aucun ami en ligne à inviter pour le moment.</div>')+
    '<p class="hint" style="margin-top:14px">Le chef du groupe peut expulser un membre ou nommer un autre chef. Les membres du groupe se voient dans le monde et apparaissent dans la barre d\'équipe, à gauche de l\'écran.</p>';
  body.querySelectorAll("[data-pinv]").forEach(e=>e.onclick=()=>{partyInvite(e.dataset.pinv);socHub()});body.querySelectorAll("[data-pk]").forEach(e=>e.onclick=()=>{partyKick(e.dataset.pk);socHub()});
  body.querySelectorAll("[data-prom]").forEach(e=>e.onclick=()=>{partyPromote(e.dataset.prom);socHub()});const lv=$("pLeave");if(lv)lv.onclick=()=>{partyLeave();socHub()}}}
window.addEventListener("pagehide",()=>{try{if(inParty())partyLeave()}catch(e){}});
