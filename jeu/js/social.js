/* =====================================================================
   social.js : V1.0.0, Pseudo#1234, amis en direct, chat (général, privé,
   groupes), joueurs amis visibles dans le monde. Serveur : Supabase.
   ===================================================================== */
const SOC={ws:null,ref:0,joins:{},hb:null,retry:0,rt:null,prof:{},friends:[],reqIn:[],reqOut:[],groups:[],msgs:{},loaded:{},unread:{},lastId:0,chan:"general",open:false,ghosts:{},myT:null,lastSend:0,last:null,tab:"amis",poll:null,hb2:null,started:false};
const socE=s=>String(s==null?"":s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const socN=p=>p?p.pseudo+"#"+(p.tag||"????"):"Mage";
const socNH=p=>p?socE(p.pseudo)+'<span class="soctag">#'+(p.tag||"????")+"</span>":"Mage";
const socCol=s=>{let h=0;for(const c of String(s||""))h=(h*31+c.charCodeAt(0))|0;return"hsl("+(Math.abs(h)%360)+",62%,52%)"};
const socAv=p=>'<span class="socav" style="background:'+socCol(p&&p.id)+'">'+socE(((p&&p.pseudo)||"?")[0].toUpperCase())+"</span>";
const socOn=p=>p&&((SOC.ghosts[p.id]&&Date.now()-SOC.ghosts[p.id].t<15000)||(p.last_seen&&Date.now()-Date.parse(p.last_seen)<3*60000));
const socDM=id=>{const a=accUid(),b=id;return"dm:"+(a<b?a+":"+b:b+":"+a)};
const socAgo=t=>{const s=(Date.now()-t)/1000;return s<60?"à l'instant":s<3600?Math.floor(s/60)+" min":s<86400?Math.floor(s/3600)+" h":Math.floor(s/86400)+" j"};

/* ================= temps réel (Supabase Realtime, protocole Phoenix) ================= */
function rtUrl(){return ACC.cfg.url.replace(/^http/,"ws").replace(/\/+$/,"")+"/realtime/v1/websocket?apikey="+encodeURIComponent(ACC.cfg.key)+"&vsn=1.0.0"}
function rtConnect(){if(!accOn()||!ACC.s||ACC.offline||SOC.ws)return;let ws;try{ws=new WebSocket(rtUrl())}catch(e){return rtRetry()}SOC.ws=ws;
  ws.onopen=()=>{SOC.retry=0;for(const t in SOC.joins)rtJoinSend(t);clearInterval(SOC.hb);SOC.hb=setInterval(()=>rtSend("phoenix","heartbeat",{}),25000)};
  ws.onmessage=e=>{let m;try{m=JSON.parse(e.data)}catch(x){return}try{rtOn(m)}catch(x){console.warn(x)}};
  ws.onclose=()=>{if(SOC.ws===ws)SOC.ws=null;clearInterval(SOC.hb);for(const t in SOC.joins)SOC.joins[t].ok=false;rtRetry()};
  ws.onerror=()=>{try{ws.close()}catch(x){}}}
function rtRetry(){if(!ACC.s)return;clearTimeout(SOC.rt);SOC.rt=setTimeout(rtConnect,Math.min(30000,1500*Math.pow(2,SOC.retry++)))}
function rtSend(topic,event,payload,jr,ref){if(!SOC.ws||SOC.ws.readyState!==1)return null;ref=ref||String(++SOC.ref);SOC.ws.send(JSON.stringify({topic,event,payload,ref,join_ref:jr||null}));return ref}
function rtJoin(name,cfg,h){const t="realtime:"+name;if(SOC.joins[t])return t;SOC.joins[t]={cfg,h,ok:false,jr:null};rtJoinSend(t);return t}
function rtJoinSend(t){const j=SOC.joins[t];if(!j||!SOC.ws||SOC.ws.readyState!==1)return;const r=String(++SOC.ref);j.jr=r;
  rtSend(t,"phx_join",{config:Object.assign({broadcast:{ack:false,self:false},presence:{key:""},postgres_changes:[],private:false},j.cfg),access_token:ACC.s&&ACC.s.access_token},r,r)}
function rtLeave(t){const j=SOC.joins[t];if(!j)return;rtSend(t,"phx_leave",{},j.jr);delete SOC.joins[t]}
function rtOn(m){const j=SOC.joins[m.topic];if(!j)return;
  if(m.event==="phx_reply"&&m.ref===j.jr){j.ok=!!(m.payload&&m.payload.status==="ok");if(!j.ok)console.warn("temps réel refusé",m.topic,m.payload);else if(j.h.ok)j.h.ok();return}
  if(m.event==="broadcast"&&j.h.bc&&m.payload)j.h.bc(m.payload.event,m.payload.payload||{});
  else if(m.event==="postgres_changes"&&j.h.pg&&m.payload)j.h.pg(m.payload.data||{});
  else if(m.event==="phx_error"||m.event==="phx_close"){j.ok=false;setTimeout(()=>{if(SOC.joins[m.topic])rtJoinSend(m.topic)},4000)}}
function rtBc(t,event,payload){const j=SOC.joins[t];if(!j||!j.ok)return false;rtSend(t,"broadcast",{type:"broadcast",event,payload},j.jr);return true}
{const _ss=accSetSess;accSetSess=function(j){_ss(j);if(SOC.ws&&SOC.ws.readyState===1&&ACC.s)for(const t in SOC.joins)if(SOC.joins[t].ok)rtSend(t,"access_token",{access_token:ACC.s.access_token},SOC.joins[t].jr)}}

/* ================= profils ================= */
async function socProfiles(ids){ids=[...new Set(ids)].filter(i=>i&&!SOC.prof[i]);if(!ids.length)return;
  for(let k=0;k<ids.length;k+=60){const r=await accReq("/rest/v1/profiles?select=id,pseudo,tag,hero,lvl,tower,last_seen,look&id=in.("+ids.slice(k,k+60).join(",")+")");(r||[]).forEach(p=>SOC.prof[p.id]=p)}}

/* ================= amis ================= */
async function socLoadFriends(){const me=accUid();if(!me)return;
  const fr=await accReq("/rest/v1/friendships?select=id,requester,addressee,status,created_at&order=created_at.desc");const ids=(fr||[]).map(f=>f.requester===me?f.addressee:f.requester);
  for(let k=0;k<ids.length;k+=60){const r=await accReq("/rest/v1/profiles?select=id,pseudo,tag,hero,lvl,tower,last_seen,look&id=in.("+ids.slice(k,k+60).join(",")+")");(r||[]).forEach(p=>SOC.prof[p.id]=p)}const o=f=>SOC.prof[f.requester===me?f.addressee:f.requester]||{id:f.requester===me?f.addressee:f.requester,pseudo:"?"};
  SOC.friends=(fr||[]).filter(f=>f.status==="ami").map(f=>({f,p:o(f)}));SOC.reqIn=(fr||[]).filter(f=>f.status==="attente"&&f.addressee===me).map(f=>({f,p:o(f)}));SOC.reqOut=(fr||[]).filter(f=>f.status==="attente"&&f.requester===me).map(f=>({f,p:o(f)}));
  socWatchFriends();socBadge()}
async function socAddFriend(q){q=String(q||"").trim();const m=q.match(/^(.{3,16})#(\d{4})$/);if(!m)throw{msg:"Écris le pseudo complet avec son numéro, par exemple Lyra#4821."};
  if(ACC.prof&&m[1].toLowerCase()===String(ACC.prof.pseudo).toLowerCase()&&+m[2]===ACC.prof.tag)throw{msg:"C'est ton propre pseudo !"};
  const r=await accReq("/rest/v1/profiles?select=id,pseudo,tag&pseudo=ilike."+encodeURIComponent(m[1].replace(/[\\_%*]/g,c=>"\\"+c))+"&tag=eq."+m[2]+"&limit=1");if(!r||!r.length)throw{msg:"Aucun joueur ne s'appelle « "+q+" »."};
  try{await accReq("/rest/v1/friendships",{method:"POST",headers:{Prefer:"return=minimal"},body:{requester:accUid(),addressee:r[0].id}})}catch(e){if(e.status===409)throw{msg:"Vous êtes déjà amis, ou une demande est déjà en cours."};throw e}
  return r[0]}

/* ================= messages ================= */
async function socHistory(chan){const r=await accReq("/rest/v1/messages?select=id,chan,sender,body,created_at&chan=eq."+encodeURIComponent(chan)+"&order=id.desc&limit=60");const L=(r||[]).reverse();
  await socProfiles(L.map(m=>m.sender));SOC.msgs[chan]=L;SOC.loaded[chan]=1;for(const m of L)SOC.lastId=Math.max(SOC.lastId,m.id)}
function socIngest(m,live){if(!m||!m.id||!m.chan)return;const L=SOC.msgs[m.chan];if(L&&L.some(x=>x.id===m.id))return;SOC.lastId=Math.max(SOC.lastId,m.id);
  if(L){L.push(m);if(L.length>200)L.shift()}
  const mine=m.sender===accUid();if(!mine&&!(SOC.open&&SOC.chan===m.chan))SOC.unread[m.chan]=(SOC.unread[m.chan]||0)+1;
  if(live){const g=SOC.ghosts[m.sender];if(g&&m.chan==="general"||g&&m.chan.startsWith("dm:")){g.bub=m.body;g.bubT=Date.now()}
    if(!mine&&m.chan.startsWith("dm:")&&!(SOC.open&&SOC.chan===m.chan)){const p=SOC.prof[m.sender];toast("💬 "+socN(p)+" : "+String(m.body).slice(0,60),"gold")}}
  socProfiles([m.sender]).then(()=>{socChatRender();socBadge()})}
async function socSend(chan,body){body=String(body||"").trim().slice(0,300);if(!body)return;
  const r=await accReq("/rest/v1/messages",{method:"POST",headers:{Prefer:"return=representation"},body:{chan,body}});if(r&&r[0])socIngest(r[0],false);
  if(chan==="general"||chan.startsWith("dm:")){SOC.myBub=body;SOC.myBubT=Date.now()}}
async function socPoll(){if(!ACC.s||ACC.offline)return;try{
  if(!SOC.lastId){const r=await accReq("/rest/v1/messages?select=id&order=id.desc&limit=1");SOC.lastId=r&&r[0]?r[0].id:0;return}
  const r=await accReq("/rest/v1/messages?select=id,chan,sender,body,created_at&id=gt."+SOC.lastId+"&order=id.asc&limit=80");for(const m of r||[])socIngest(m,true)}catch(e){}}

/* ================= groupes ================= */
async function socLoadGroups(){const r=await accReq("/rest/v1/chat_groups?select=id,name,owner,group_members(user_id)&order=id.asc");SOC.groups=r||[];await socProfiles(SOC.groups.flatMap(g=>(g.group_members||[]).map(m=>m.user_id)))}

/* ================= positions des amis (joueurs visibles) ================= */
function socRoom(){return INSIDE&&INT?String(INT.k||"")+":"+String(INT.name||""):""}
function socWatchFriends(){const keep=new Set();for(const{p}of SOC.friends){if(!p||!p.id)continue;const t="realtime:drk-p-"+p.id;keep.add(t);
    if(!SOC.joins[t])rtJoin("drk-p-"+p.id,{},{bc:(ev,pl)=>socGhostMsg(p.id,ev,pl)})}
  for(const t in SOC.joins)if(t.startsWith("realtime:drk-p-")&&t!==SOC.myT&&!keep.has(t))rtLeave(t)}
function socGhostMsg(id,ev,d){let g=SOC.ghosts[id];const p=SOC.prof[id]||{id,pseudo:"?"};
  if(!g){g=SOC.ghosts[id]={x:d.x||0,z:d.z||0,y:d.y||0,ry:d.r||0,tx:d.x||0,tz:d.z||0,ty:d.y||0,tr:d.r||0,wk:0,mv:false,t:0,look:null,model:null,el:null}}
  if(ev==="hi"||ev==="pos"){if(d.look&&JSON.stringify(d.look)!==JSON.stringify(g.look)){g.look=d.look;g.model=null}
    if(typeof d.x==="number"){g.tx=d.x;g.tz=d.z;g.ty=d.y||0;g.tr=d.r||0;g.mv=!!d.m;g.room=d.room||"";g.zone=d.zone||"";g.t=Date.now();g.lvl=d.lv}
    if(ev==="hi"&&!g.greeted){g.greeted=1;toast("🟢 "+socN(p)+" est en ligne","gold")}}
  else if(ev==="bye"){g.t=0}}
function socMyChan(){if(!ACC.s)return;const t="realtime:drk-p-"+accUid();if(SOC.myT!==t){if(SOC.myT)rtLeave(SOC.myT);SOC.myT=t;rtJoin("drk-p-"+accUid(),{},{ok:()=>socSendPos(true)})}}
function socSendPos(force){if(!SOC.myT||!P||typeof pl==="undefined")return;const now=Date.now(),L=SOC.last;let look=null;try{look=curLook()}catch(e){}
  const d={x:+pl.x.toFixed(2),z:+pl.z.toFixed(2),y:+((pl.y||ground(pl.x,pl.z))||0).toFixed(2),r:+pl.ry.toFixed(2),m:pl.mv?1:0,room:socRoom(),lv:P.lvl||1};
  const moved=!L||Math.abs(L.x-d.x)>.08||Math.abs(L.z-d.z)>.08||Math.abs(L.r-d.r)>.1||L.room!==d.room||L.m!==d.m;
  if(!force&&!moved&&now-SOC.lastSend<4000)return;if(!force&&now-SOC.lastSend<220)return;
  const hi=force||!SOC.hiT||now-SOC.hiT>20000;if(hi){d.look=look;SOC.hiT=now}
  if(rtBc(SOC.myT,hi?"hi":"pos",d)){SOC.lastSend=now;SOC.last=d}}
const SOCMDL={};function socModel(g){if(g.model)return g.model;const k=JSON.stringify(g.look||{});if(!SOCMDL[k]){try{SOCMDL[k]=heroModel(g.look||undefined)}catch(e){SOCMDL[k]=charParts({robe:"#3a5a9a",robe2:"#1a2a4a",hair:"#3a2418"})}}return g.model=SOCMDL[k]}
function socGhostTick(dt){const now=Date.now(),room=socRoom();for(const id in SOC.ghosts){const g=SOC.ghosts[id];const k=1-Math.exp(-dt*10);g.x+=(g.tx-g.x)*k;g.z+=(g.tz-g.z)*k;g.y+=(g.ty-g.y)*k;let dr=g.tr-g.ry;while(dr>Math.PI)dr-=6.2832;while(dr<-Math.PI)dr+=6.2832;g.ry+=dr*k;
    const sp=Math.hypot(g.tx-g.x,g.tz-g.z);if(g.mv||sp>.15)g.wk+=dt*9;g.vis=now-g.t<9000&&g.room===room&&!BT}}
function socGhostDraw(sp){if(typeof pl==="undefined")return;for(const id in SOC.ghosts){const g=SOC.ghosts[id];if(!g.vis)continue;if(Math.hypot(g.x-pl.x,g.z-pl.z)>(OPT.dist||340))continue;
  try{drawChar(socModel(g),g.x,INSIDE?0:ground(g.x,g.z),g.z,g.ry,1,(g.mv?g.wk:0),null,0,sp)}catch(e){}}}
function socLabels(VP,w,h){const Lb=$("labels");if(!Lb)return;for(const id in SOC.ghosts){const g=SOC.ghosts[id];if(!g.el){g.el=document.createElement("div");g.el.className="lab soclab";Lb.appendChild(g.el)}
  const d=Math.hypot(g.x-pl.x,g.z-pl.z);if(!g.vis||d>90){g.el.style.display="none";continue}const y=(INSIDE?0:ground(g.x,g.z))+2.6,x=g.x,z=g.z;
  const c=[VP[0]*x+VP[4]*y+VP[8]*z+VP[12],VP[1]*x+VP[5]*y+VP[9]*z+VP[13],VP[3]*x+VP[7]*y+VP[11]*z+VP[15]];if(c[2]<=.1){g.el.style.display="none";continue}
  g.el.style.display="block";g.el.style.left=((c[0]/c[2])*.5+.5)*w+"px";g.el.style.top=(1-((c[1]/c[2])*.5+.5))*h+"px";
  const p=SOC.prof[id],bub=g.bub&&Date.now()-g.bubT<7000?g.bub:"",key=(p&&p.pseudo)+bub+(g.lvl||"");if(g.k!==key){g.k=key;g.el.innerHTML=(bub?'<div class="socbub">'+socE(bub)+"</div>":"")+'<div class="socnm">'+socNH(p)+(g.lvl?' <small>niv. '+g.lvl+"</small>":"")+"</div>"}}}
{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(!sp&&accOn()&&ACC.s){const now=performance.now(),dt=Math.min(.1,(now-(SOC.gt||now))/1000);SOC.gt=now;socGhostTick(dt);socSendPos(false)}if(!BT)socGhostDraw(sp)}}
{const _tl=titleLabel;titleLabel=function(VP,w,h){_tl(VP,w,h);try{socLabels(VP,w,h)}catch(e){}}}
function socJoinFriend(id){const g=SOC.ghosts[id];if(!g||Date.now()-g.t>15000)return toast("Ton ami n'est pas visible pour le moment.");if(g.room)return toast("Ton ami est dans un bâtiment : attends qu'il ressorte.");if(INSIDE)return toast("Sors d'abord du bâtiment.");if(BT||BOAT.on)return toast("Impossible maintenant.");
  closeSoc();loadingFade("Tu rejoins ton ami…",()=>{pl.x=g.x+1.6;pl.z=g.z+1.2;eye=null;streamTick(pl.x,pl.z,1e9);placeFollowers()})}

/* ================= démarrage / arrêt ================= */
async function socStart(){if(!accOn()||!ACC.s||ACC.offline)return;SOC.started=true;rtConnect();socMyChan();
  rtJoin("drk-chat",{postgres_changes:[{event:"INSERT",schema:"public",table:"messages"}]},{pg:d=>{const m=d.record||d.new;if(m)socIngest(m,true)}});
  try{await socLoadFriends()}catch(e){console.warn(e)}try{await socLoadGroups()}catch(e){}try{await socPoll()}catch(e){}
  clearInterval(SOC.poll);SOC.poll=setInterval(()=>{const live=SOC.joins["realtime:drk-chat"]&&SOC.joins["realtime:drk-chat"].ok;if(!live||Date.now()-(SOC.lp||0)>60000){SOC.lp=Date.now();socPoll()}},8000);
  clearInterval(SOC.hb2);SOC.hb2=setInterval(()=>{if(ACC.s&&P&&!document.hidden)accReq("/rest/v1/profiles?id=eq."+accUid(),{method:"PATCH",headers:{Prefer:"return=minimal"},body:{last_seen:new Date().toISOString()}}).catch(()=>{});socLoadFriends().catch(()=>{})},60000);
  socUI()}
{const _al=accAfterLogin;accAfterLogin=async function(){await _al.apply(this,arguments);setTimeout(()=>socStart(),300)}}
window.addEventListener("pagehide",()=>{try{if(SOC.myT)rtBc(SOC.myT,"bye",{})}catch(e){}});

/* ================= interface : bulle de chat ================= */
function socCss(){if($("socCss"))return;const s=document.createElement("style");s.id="socCss";s.textContent=`
.soctag{opacity:.62;font-weight:700;margin-left:1px}
.socav{display:inline-grid;place-items:center;width:34px;height:34px;border-radius:50%;color:#fff;font-weight:900;font-size:15px;flex:none;box-shadow:inset 0 -3px 0 #0003,0 2px 6px #0006}
.soclab .socnm{background:#1a0b2acc;border:1px solid #c9a24a88;border-radius:10px;padding:2px 9px;font-size:12px;color:#fff3d0}.soclab .socnm small{color:#9fe8ff;font-weight:700}
.soclab .socbub{background:#fffdf5;color:#2a1a0a;border-radius:12px;padding:5px 10px;margin:0 auto 4px;max-width:220px;white-space:normal;font-weight:700;font-size:13px;text-shadow:none;box-shadow:0 4px 14px #0007;position:relative}
.soclab .socbub:after{content:"";position:absolute;left:50%;bottom:-6px;margin-left:-6px;border:6px solid transparent;border-top-color:#fffdf5;border-bottom:0}
#socChat{position:fixed;left:122px;bottom:86px;width:min(380px,calc(100vw - 136px));z-index:60;font-size:13.5px;pointer-events:none}#socChat.open{left:14px;bottom:128px;width:min(380px,calc(100vw - 28px))}
#socChat .cbar{pointer-events:auto;display:inline-flex;align-items:center;gap:7px;max-width:260px;background:linear-gradient(#2a1030dd,#1a0820dd);border:1px solid #c9a24a55;border-radius:12px;padding:5px 9px;cursor:pointer;box-shadow:0 6px 18px #0007;color:#f3e8ff;font-size:12.5px}
#socChat .cbar b{color:#ffd86b}#socChat .cbar .last{flex:1;overflow:hidden;white-space:nowrap;text-overflow:ellipsis;opacity:.8}
#socChat .badge{background:#ff3b5c;color:#fff;border-radius:999px;padding:0 7px;font-weight:900;font-size:12px;line-height:19px;min-width:19px;text-align:center}
#socChat .cbox{pointer-events:auto;display:none;flex-direction:column;height:min(380px,52vh);background:linear-gradient(#241030f2,#140818f2);border:1px solid #c9a24a88;border-radius:16px;box-shadow:0 14px 40px #000a;overflow:hidden;backdrop-filter:blur(6px)}
#socChat.open .cbox{display:flex}#socChat.open .cbar{display:none}
#socChat .chead{display:flex;align-items:center;gap:6px;padding:8px 10px;border-bottom:1px solid #ffffff18;background:#00000030}
#socChat .chips{display:flex;gap:6px;overflow-x:auto;flex:1;scrollbar-width:none}#socChat .chips::-webkit-scrollbar{display:none}
#socChat .chip{flex:none;background:#ffffff12;border:1px solid #ffffff22;color:#f3e8ff;border-radius:999px;padding:4px 10px;font-weight:800;font-size:12.5px;cursor:pointer;position:relative}
#socChat .chip.on{background:linear-gradient(#ffd97a,#e8a630);color:#2a0508;border-color:#ffd97a}#socChat .chip i{position:absolute;top:-5px;right:-4px;background:#ff3b5c;color:#fff;border-radius:999px;font-style:normal;font-size:10px;padding:0 5px;line-height:15px}
#socChat .x{background:none;border:0;color:#f3e8ff;font-size:18px;cursor:pointer;padding:0 4px;opacity:.8}
#socChat .clist{flex:1;overflow-y:auto;padding:10px 12px;display:flex;flex-direction:column;gap:7px}
#socChat .m{display:flex;gap:8px;align-items:flex-start;color:#f3e8ff;line-height:1.35}#socChat .m .socav{width:26px;height:26px;font-size:12px}
#socChat .m .tx{background:#ffffff10;border-radius:4px 12px 12px 12px;padding:5px 10px;max-width:86%;word-wrap:break-word}#socChat .m .tx b{display:block;font-size:12px;color:#ffd86b}#socChat .m .tx b span{color:#ffffff66;font-weight:600;margin-left:6px;font-size:11px}
#socChat .m.me{flex-direction:row-reverse}#socChat .m.me .tx{background:linear-gradient(#5a2a7a,#3e1a5a);border-radius:12px 4px 12px 12px}#socChat .m.me .tx b{color:#9fe8ff;text-align:right}
#socChat .cin{display:flex;gap:6px;padding:8px;border-top:1px solid #ffffff18;background:#00000030}
#socChat .cin input{flex:1;background:#0c0410;border:1px solid #ffffff30;border-radius:10px;color:#fff;padding:9px 11px;font:inherit}#socChat .cin input:focus{outline:none;border-color:#ffd86b}
#socChat .cin button{background:linear-gradient(#ffd97a,#e8a630);color:#2a0508;border:0;border-radius:10px;font-weight:900;padding:0 14px;cursor:pointer}
#socChat .empty{margin:auto;text-align:center;opacity:.6}
#socBtn{position:fixed;left:14px;bottom:86px;z-index:60;display:flex;gap:8px}
#socBtn button{background:linear-gradient(#2a1030dd,#1a0820dd);border:1px solid #c9a24a77;color:#fff3d0;border-radius:11px;padding:5px 10px;font-weight:900;font-size:12.5px;cursor:pointer;box-shadow:0 6px 18px #0007;position:relative}
#socBtn button i{position:absolute;top:-6px;right:-6px;background:#ff3b5c;color:#fff;border-radius:999px;font-style:normal;font-size:11px;padding:0 6px;line-height:17px}
#socHub{position:fixed;inset:0;z-index:250;display:none;align-items:center;justify-content:center;background:#0a0410aa;backdrop-filter:blur(5px);padding:14px}#socHub.on{display:flex}
#socHub .hub{width:min(760px,100%);height:min(620px,94vh);display:flex;flex-direction:column;background:radial-gradient(120% 80% at 0% 0%,#4a1a5a,#1a0820 60%);border:2px solid #c9a24a;border-radius:22px;box-shadow:0 30px 90px #000c;color:#f3e8ff;overflow:hidden}
#socHub .htop{display:flex;align-items:center;gap:12px;padding:16px 20px;border-bottom:1px solid #ffffff1c;background:linear-gradient(90deg,#00000040,#0000)}
#socHub .htop h2{margin:0;font:900 24px Georgia,serif;color:#ffd86b;flex:1}#socHub .me{display:flex;align-items:center;gap:10px;background:#ffffff10;border:1px solid #ffffff22;border-radius:999px;padding:4px 6px 4px 4px}
#socHub .me b{font-size:15px}#socHub .me button,#socHub .close{background:none;border:0;color:#f3e8ff;cursor:pointer;font-size:14px}#socHub .close{font-size:24px;line-height:1;padding:0 4px}
#socHub .htabs{display:flex;gap:6px;padding:12px 20px 0}#socHub .htabs button{background:none;border:0;color:#f3e8ffaa;font-weight:900;font-size:15px;padding:8px 14px;border-radius:12px 12px 0 0;cursor:pointer;position:relative}
#socHub .htabs button.on{color:#2a0508;background:linear-gradient(#ffd97a,#e8a630)}#socHub .htabs i{background:#ff3b5c;color:#fff;border-radius:999px;font-style:normal;font-size:11px;padding:0 6px;margin-left:5px}
#socHub .hbody{flex:1;overflow-y:auto;padding:16px 20px;border-top:2px solid #e8a630}
#socHub .sec{margin:4px 0 10px;font-size:13px;letter-spacing:1.5px;color:#ffd86b;font-weight:900;text-transform:uppercase}
#socHub .card{display:flex;align-items:center;gap:12px;background:#ffffff0c;border:1px solid #ffffff18;border-radius:14px;padding:10px 12px;margin-bottom:8px;transition:background .15s}#socHub .card:hover{background:#ffffff16}
#socHub .card .who{flex:1;min-width:0}#socHub .card .who b{display:block;font-size:15px}#socHub .card .who small{opacity:.75;text-transform:none;letter-spacing:0;font-size:12.5px}
#socHub .dot{display:inline-block;width:9px;height:9px;border-radius:50%;background:#777;margin-right:6px;vertical-align:1px}#socHub .dot.on{background:#4ee0a8;box-shadow:0 0 8px #4ee0a8}
#socHub .btn{background:#ffffff14;border:1px solid #ffffff2a;color:#f3e8ff;border-radius:10px;padding:7px 11px;font-weight:800;cursor:pointer;white-space:nowrap}#socHub .btn:hover{background:#ffffff26}
#socHub .btn.g{background:linear-gradient(#ffd97a,#e8a630);color:#2a0508;border:0}#socHub .btn.r{color:#ffb0bc}
#socHub .add{display:flex;gap:8px;margin-bottom:8px}#socHub .add input{flex:1;background:#0c0410;border:1px solid #ffffff30;border-radius:12px;color:#fff;padding:11px 13px;font:inherit;font-size:15px}#socHub .add input:focus{outline:none;border-color:#ffd86b}
#socHub .hint{opacity:.7;font-size:13px;line-height:1.5}#socHub .empty{text-align:center;opacity:.65;padding:26px 10px}
#socHub .gmem{display:flex;flex-wrap:wrap;gap:4px;margin-top:4px}#socHub .gmem span{background:#ffffff12;border-radius:999px;padding:1px 8px;font-size:12px}
#socHub select{background:#0c0410;color:#fff;border:1px solid #ffffff30;border-radius:10px;padding:7px}`;document.head.appendChild(s)}

function socUI(){socCss();if(!$("socChat")){const c=document.createElement("div");c.id="socChat";c.innerHTML='<div class="cbar" title="Chat (Entrée)"><span>💬</span><span class="last">Chat (Entrée)</span><span class="badge" style="display:none"></span></div><div class="cbox"><div class="chead"><div class="chips"></div><button class="x" title="Fermer (Échap)">✕</button></div><div class="clist"></div><div class="cin"><input maxlength="300" placeholder="Écris un message… (Entrée pour envoyer)"><button>Envoyer</button></div></div>';
    document.body.appendChild(c);c.querySelector(".cbar").onclick=()=>socChatOpen(true);c.querySelector(".x").onclick=()=>socChatOpen(false);
    const inp=c.querySelector(".cin input");inp.addEventListener("keydown",e=>{e.stopPropagation();if(e.key==="Enter"){socChatSend()}else if(e.key==="Escape"){socChatOpen(false)}});inp.addEventListener("keyup",e=>e.stopPropagation());
    c.querySelector(".cin button").onclick=()=>socChatSend()}
  if(!$("socBtn")){const b=document.createElement("div");b.id="socBtn";b.innerHTML='<button id="socHubB" title="Social (O)">🤝 Social<i style="display:none"></i></button>';document.body.appendChild(b);$("socHubB").onclick=()=>openSoc()}
  socShowUI();socChatRender();socBadge()}
function socShowUI(){const playing=typeof P!=="undefined"&&P&&$("vPlay")&&$("vPlay").classList.contains("on")&&!BT&&!document.body.classList.contains("cine"),busy=(typeof D!=="undefined"&&D)||(typeof panel!=="undefined"&&panel),on=accOn()&&ACC.s&&!ACC.offline&&playing&&(!busy||SOC.open);
  for(const id of["socChat","socBtn"]){const e=$(id);if(e)e.style.display=on?"":"none"}}
setInterval(()=>{if(SOC.started)socShowUI()},300);
function socChatOpen(v){SOC.open=v;const c=$("socChat");if(!c)return;c.classList.toggle("open",v);if(v){SOC.unread[SOC.chan]=0;socChatRender();socBadge();setTimeout(()=>{const i=c.querySelector(".cin input");i&&i.focus()},30);if(!SOC.loaded[SOC.chan])socHistory(SOC.chan).then(socChatRender).catch(e=>toast(e.msg||"Chat indisponible"))}
  else{const i=c.querySelector(".cin input");i&&i.blur()}}
function socChans(){const L=[{id:"general",n:"🌍 Général"}];for(const{p}of SOC.friends)L.push({id:socDM(p.id),n:"✉️ "+p.pseudo,p});for(const g of SOC.groups)L.push({id:"grp:"+g.id,n:"👥 "+g.name});
  if(!L.some(c=>c.id===SOC.chan))L.push({id:SOC.chan,n:"…"});return L}
function socChatSel(ch){SOC.chan=ch;SOC.unread[ch]=0;socChatRender();socBadge();if(!SOC.loaded[ch])socHistory(ch).then(socChatRender).catch(e=>toast(e.msg||"Erreur"))}
function socChatRender(){const c=$("socChat");if(!c)return;const chips=c.querySelector(".chips"),list=c.querySelector(".clist"),bar=c.querySelector(".cbar .last");
  const ch=socChans();chips.innerHTML=ch.map(x=>'<span class="chip'+(x.id===SOC.chan?" on":"")+'" data-c="'+socE(x.id)+'">'+socE(x.n)+(SOC.unread[x.id]&&x.id!==SOC.chan?"<i>"+SOC.unread[x.id]+"</i>":"")+"</span>").join("");
  chips.querySelectorAll("[data-c]").forEach(e=>e.onclick=()=>socChatSel(e.dataset.c));
  const L=SOC.msgs[SOC.chan],me=accUid();
  if(!L)list.innerHTML='<div class="empty">Chargement…</div>';else if(!L.length)list.innerHTML='<div class="empty">'+(SOC.chan==="general"?"Personne n'a encore parlé. Dis bonjour à tout le royaume !":"Aucun message pour l'instant.")+"</div>";
  else{const atEnd=list.scrollHeight-list.scrollTop-list.clientHeight<40;list.innerHTML=L.map(m=>{const p=SOC.prof[m.sender]||{id:m.sender,pseudo:"?"};return'<div class="m'+(m.sender===me?" me":"")+'">'+socAv(p)+'<div class="tx"><b>'+socNH(p)+"<span>"+new Date(m.created_at).toLocaleTimeString("fr-FR",{hour:"2-digit",minute:"2-digit"})+"</span></b>"+socE(m.body)+"</div></div>"}).join("");if(atEnd||!list.dataset.s){list.scrollTop=list.scrollHeight;list.dataset.s=1}}
  const g=SOC.msgs.general;if(bar){const lm=g&&g[g.length-1];bar.innerHTML=lm?"<b>"+socE((SOC.prof[lm.sender]||{}).pseudo||"?")+"</b> "+socE(lm.body):"Chat (Entrée)"}}
async function socChatSend(){const c=$("socChat"),i=c&&c.querySelector(".cin input");if(!i||!i.value.trim())return;const v=i.value;i.value="";
  try{await socSend(SOC.chan,v)}catch(e){i.value=v;toast(/trop_de_messages/.test(JSON.stringify(e.raw||""))?"Doucement ! Attends quelques secondes entre tes messages.":e.status===403?"Tu ne peux pas écrire ici (vous n'êtes peut-être plus amis).":e.msg||"Message non envoyé")}}
function socBadge(){const tot=Object.values(SOC.unread).reduce((a,b)=>a+b,0),c=$("socChat"),bd=c&&c.querySelector(".cbar .badge");if(bd){bd.style.display=tot?"":"none";bd.textContent=tot}
  const hb=$("socHubB"),n=SOC.reqIn.length;if(hb){const i=hb.querySelector("i");i.style.display=n?"":"none";i.textContent=n}}
document.addEventListener("keydown",e=>{if(!SOC.started||!$("socChat")||$("socChat").style.display==="none")return;const t=e.target;if(t&&(t.tagName==="INPUT"||t.tagName==="TEXTAREA"))return;
  if(e.key==="Enter"&&!SOC.open&&!(typeof D!=="undefined"&&D)&&!(typeof panel!=="undefined"&&panel)){e.preventDefault();socChatOpen(true)}
  else if((e.key==="o"||e.key==="O")&&!e.ctrlKey&&!e.metaKey&&!(typeof panel!=="undefined"&&panel)){e.preventDefault();openSoc()}},true);

/* ================= interface : le Social (amis, demandes, groupes) ================= */
function openSoc(tab){socCss();let h=$("socHub");if(!h){h=document.createElement("div");h.id="socHub";h.addEventListener("keydown",e=>{e.stopPropagation();if(e.key==="Escape")closeSoc()});h.addEventListener("click",e=>{if(e.target===h)closeSoc()});document.body.appendChild(h)}
  if(tab)SOC.tab=tab;h.classList.add("on");socHub();socLoadFriends().then(socHub).catch(()=>{});socLoadGroups().then(()=>{if(SOC.tab==="groupes")socHub()}).catch(()=>{})}
function closeSoc(){const h=$("socHub");if(h)h.classList.remove("on")}
function socHub(){const h=$("socHub");if(!h||!h.classList.contains("on"))return;const me=ACC.prof||{};const nIn=SOC.reqIn.length,on=SOC.friends.filter(f=>socOn(f.p)).length;
  const tabs=[["amis","Amis",on?on+" en ligne":""],["demandes","Demandes",nIn||""],["ajouter","Ajouter",""],["groupes","Discussions",""]];
  let b="";
  if(SOC.tab==="amis"){const F=SOC.friends.slice().sort((a,c)=>(socOn(c.p)?1:0)-(socOn(a.p)?1:0)||(c.p.lvl||0)-(a.p.lvl||0));
    b='<div class="sec">Mes amis · '+F.length+"</div>"+(F.length?F.map(({f,p})=>{const o=socOn(p),g=SOC.ghosts[p.id],vis=g&&Date.now()-g.t<15000;
      return'<div class="card">'+socAv(p)+'<div class="who"><b><span class="dot'+(o?" on":"")+'"></span>'+socNH(p)+'</b><small>'+[o?(vis?(g.room?"Dans un bâtiment":"En jeu · "+socE(RN(region(g.x,g.z))||"")):"En ligne"):"Vu il y a "+(p.last_seen?socAgo(Date.parse(p.last_seen)):"longtemps"),p.hero?socE(p.hero):"","niveau "+((vis&&g.lvl)||p.lvl||1)].filter(Boolean).join(" · ")+"</small></div>"+
      '<button class="btn" data-msg="'+p.id+'">💬</button>'+(vis&&!g.room?'<button class="btn g" data-join="'+p.id+'">Rejoindre</button>':"")+'<button class="btn r" data-del="'+f.id+'" title="Retirer">✕</button></div>'}).join(""):'<div class="empty">Tu n\'as pas encore d\'amis.<br><br><button class="btn g" data-tab="ajouter">Ajouter un ami</button></div>')}
  else if(SOC.tab==="demandes"){b='<div class="sec">Demandes reçues · '+nIn+"</div>"+(nIn?SOC.reqIn.map(({f,p})=>'<div class="card">'+socAv(p)+'<div class="who"><b>'+socNH(p)+"</b><small>Niveau "+(p.lvl||1)+" · veut devenir ton ami</small></div>"+'<button class="btn g" data-acc="'+f.id+'">Accepter</button><button class="btn r" data-del="'+f.id+'">Refuser</button></div>').join(""):'<div class="empty">Aucune demande pour l\'instant.</div>')+
      '<div class="sec" style="margin-top:18px">Demandes envoyées · '+SOC.reqOut.length+"</div>"+(SOC.reqOut.length?SOC.reqOut.map(({f,p})=>'<div class="card">'+socAv(p)+'<div class="who"><b>'+socNH(p)+'</b><small>En attente de réponse</small></div><button class="btn" data-del="'+f.id+'">Annuler</button></div>').join(""):'<div class="hint">Aucune.</div>')}
  else if(SOC.tab==="ajouter"){b='<div class="sec">Ajouter un ami</div><div class="add"><input id="socQ" maxlength="21" placeholder="Pseudo#1234" autocomplete="off"><button class="btn g" id="socQB">Envoyer la demande</button></div>'+
      '<p class="hint">Demande à ton ami son pseudo complet avec son numéro : il le voit en haut de cette fenêtre. Plusieurs joueurs peuvent avoir le même pseudo, c\'est le numéro qui fait la différence.</p>'+
      '<div class="card" style="margin-top:14px">'+socAv(me)+'<div class="who"><b>'+socNH(me)+'</b><small>C\'est toi ! Donne ce pseudo à tes amis.</small></div><button class="btn" data-copy="1">Copier</button></div>'}
  else{b='<div class="sec">Mes groupes de discussion</div><div class="add"><input id="socGN" maxlength="30" placeholder="Nom du nouveau groupe"><button class="btn g" id="socGNB">Créer</button></div>'+
      (SOC.groups.length?SOC.groups.map(g=>{const mem=(g.group_members||[]).map(m=>SOC.prof[m.user_id]).filter(Boolean),own=g.owner===accUid(),cand=SOC.friends.filter(({p})=>!mem.some(m=>m.id===p.id));
        return'<div class="card" style="flex-wrap:wrap"><span class="socav" style="background:'+socCol("g"+g.id)+'">👥</span><div class="who"><b>'+socE(g.name)+(own?' <small>(chef)</small>':"")+'</b><div class="gmem">'+mem.map(p=>"<span>"+socNH(p)+"</span>").join("")+"</div></div>"+
        '<button class="btn" data-gchat="'+g.id+'">💬 Ouvrir</button>'+(own&&cand.length?'<select data-gsel="'+g.id+'"><option value="">+ Ajouter un ami…</option>'+cand.map(({p})=>'<option value="'+p.id+'">'+socE(socN(p))+"</option>").join("")+"</select>":"")+
        '<button class="btn r" data-gleave="'+g.id+'" data-own="'+(own?1:0)+'">'+(own?"Supprimer":"Quitter")+"</button></div>"}).join(""):'<div class="empty">Crée un groupe pour discuter avec plusieurs amis à la fois.</div>')}
  h.innerHTML='<div class="hub" role="dialog" aria-label="Social"><div class="htop"><h2>🤝 Social</h2><div class="me">'+socAv(me)+"<b>"+socNH(me)+'</b><button data-copy="1" title="Copier mon pseudo">📋</button></div><button class="close" title="Fermer (Échap)">✕</button></div>'+
    '<div class="htabs">'+tabs.map(t=>'<button data-tab="'+t[0]+'" class="'+(SOC.tab===t[0]?"on":"")+'">'+t[1]+(t[2]?"<i>"+t[2]+"</i>":"")+"</button>").join("")+'</div><div class="hbody">'+b+"</div></div>";
  const Q=s=>h.querySelectorAll(s);h.querySelector(".close").onclick=closeSoc;
  Q("[data-tab]").forEach(e=>e.onclick=()=>{SOC.tab=e.dataset.tab;socHub()});
  Q("[data-copy]").forEach(e=>e.onclick=()=>{const t=socN(me);try{navigator.clipboard.writeText(t);toast("Copié : "+t,"gold")}catch(x){toast(t)}});
  Q("[data-msg]").forEach(e=>e.onclick=()=>{closeSoc();socChatSel(socDM(e.dataset.msg));socChatOpen(true)});
  Q("[data-join]").forEach(e=>e.onclick=()=>socJoinFriend(e.dataset.join));
  Q("[data-acc]").forEach(e=>e.onclick=async()=>{try{await accReq("/rest/v1/friendships?id=eq."+e.dataset.acc,{method:"PATCH",headers:{Prefer:"return=minimal"},body:{status:"ami"}});toast("Nouvel ami !","gold");await socLoadFriends();socHub()}catch(x){toast(x.msg)}});
  Q("[data-del]").forEach(e=>e.onclick=async()=>{if(!e.dataset.c&&SOC.tab==="amis"){e.dataset.c=1;e.textContent="Sûr ?";return}try{await accReq("/rest/v1/friendships?id=eq."+e.dataset.del,{method:"DELETE"});await socLoadFriends();socHub()}catch(x){toast(x.msg)}});
  const q=$("socQ");if(q){const go=async()=>{try{const p=await socAddFriend(q.value);toast("Demande envoyée à "+socN(p),"gold");q.value="";await socLoadFriends();SOC.tab="demandes";socHub()}catch(x){toast(x.msg||"Erreur")}};$("socQB").onclick=go;q.onkeydown=e=>{if(e.key==="Enter")go()};setTimeout(()=>q.focus(),30)}
  const gn=$("socGN");if(gn){const go=async()=>{const n=gn.value.trim();if(!n)return;try{await accReq("/rest/v1/chat_groups",{method:"POST",headers:{Prefer:"return=minimal"},body:{name:n,owner:accUid()}});toast("Groupe créé : "+n,"gold");await socLoadGroups();socHub()}catch(x){toast(x.msg)}};$("socGNB").onclick=go;gn.onkeydown=e=>{if(e.key==="Enter")go()}}
  Q("[data-gchat]").forEach(e=>e.onclick=()=>{closeSoc();socChatSel("grp:"+e.dataset.gchat);socChatOpen(true)});
  Q("[data-gsel]").forEach(e=>e.onchange=async()=>{if(!e.value)return;try{await accReq("/rest/v1/group_members",{method:"POST",headers:{Prefer:"return=minimal"},body:{group_id:+e.dataset.gsel,user_id:e.value}});toast("Ami ajouté au groupe","gold");await socLoadGroups();socHub()}catch(x){toast(x.status===403?"Tu ne peux ajouter que tes amis (20 membres maximum).":x.msg)}});
  Q("[data-gleave]").forEach(e=>e.onclick=async()=>{if(!e.dataset.c){e.dataset.c=1;e.textContent="Sûr ?";return}try{if(e.dataset.own==="1")await accReq("/rest/v1/chat_groups?id=eq."+e.dataset.gleave,{method:"DELETE"});else await accReq("/rest/v1/group_members?group_id=eq."+e.dataset.gleave+"&user_id=eq."+accUid(),{method:"DELETE"});await socLoadGroups();socHub()}catch(x){toast(x.msg)}})}

/* le menu « Amis » du jeu ouvre le Social */
{const _r=rGm;rGm=function(){_r.apply(this,arguments);if(gmCat==="amis"&&ACC.s&&ACC.prof){const p=$("accP");if(p)p.innerHTML='<div class="mlist"><div class="mcard"><div class="tx"><b>🤝 Ouvrir le Social</b><small>Amis en direct, demandes, groupes et chat. Raccourci : touche O.</small></div><button id="socFromMenu">Ouvrir</button></div></div>';const b=$("socFromMenu");if(b)b.onclick=()=>{click();closeGm&&closeGm();openSoc("amis")}}}}
