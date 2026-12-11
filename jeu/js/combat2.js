/* =====================================================================
   combat2.js : V1.1, combats plus riches
   - effets d'état selon l'élément (brûlure, gel, paralysie, poison,
     déséquilibre, aveuglement)
   - combo d'équipe (+5 % de dégâts par coup, jusqu'à +50 %)
   - maîtrise des sorts (les sorts gagnent en puissance à l'usage)
   - coups critiques magiques, nombres et secousses plus marqués
   ===================================================================== */
const STEF={brule:{n:"Brûlure",i:"🔥",d:3},gel:{n:"Gel",i:"❄️",d:1},para:{n:"Paralysie",i:"⚡",d:2},poison:{n:"Poison",i:"☠️",d:3},desq:{n:"Déséquilibre",i:"🌀",d:2},aveugle:{n:"Aveuglement",i:"✨",d:2},etour:{n:"Étourdi",i:"💫",d:1}};
const ELST={feu:["brule",.45],glace:["gel",.3],foudre:["para",.4],tenebres:["poison",.45],vent:["desq",.5],celeste:["aveugle",.4],terre:["etour",.22]};
const mastLv=n=>{const u=(P.mast&&P.mast[n])||0;return u>=150?5:u>=80?4:u>=35?3:u>=12?2:1};
function stIcons(t){if(!t.tag)return;let e=t.tag.querySelector(".stx");if(!e){e=document.createElement("div");e.className="stx";e.style.cssText="font-size:13px;line-height:1;margin-top:2px;text-align:center;text-shadow:0 1px 3px #000";t.tag.appendChild(e)}
  e.textContent=Object.keys(t.st||{}).filter(k=>t.st[k]>0).map(k=>STEF[k].i).join(" ")}
function comboShow(){let e=$("bCombo");if(!e){e=document.createElement("div");e.id="bCombo";e.style.cssText="position:fixed;right:24px;top:38%;z-index:70;font:900 26px Georgia,serif;color:#ffd86b;text-shadow:0 3px 12px #000,0 0 18px #ff8a2a;pointer-events:none;transition:transform .15s;text-align:right";document.body.appendChild(e)}
  const c=BT?BT.combo||0:0;e.style.display=c>=2?"block":"none";if(c>=2){e.innerHTML="Combo ×"+c+'<div style="font:800 13px system-ui;color:#fff3d0">+'+Math.round(Math.min(.5,c*.05)*100)+" % de dégâts</div>";e.style.transform="scale(1.25)";setTimeout(()=>{e.style.transform="scale(1)"},120)}}
{const _sb=startBattle;startBattle=function(){const r=_sb.apply(this,arguments);if(BT){BT.combo=0;BT.units&&BT.units.forEach(u=>u.st={});(BT.foes||[]).forEach(u=>u.st={});(BT.team||[]).forEach(u=>u.st={})}comboShow();return r}}
{const _eb=endBattle;endBattle=function(){const e=$("bCombo");if(e)e.style.display="none";return _eb.apply(this,arguments)}}
{const _as=actSpell;actSpell=async function(a,s,targets){if(!BT)return _as.apply(this,arguments);const off=!(s.heal||s.tg==="revive"||s.tg==="buff"||s.tg==="haste");BT.curSp=off&&a.side==="ally"?{el:s.el,n:s.n,m:mastLv(s.n)}:null;
  try{return await _as.apply(this,arguments)}finally{if(BT&&BT.curSp&&a.side==="ally"&&P){P.mast=P.mast||{};const before=mastLv(s.n);P.mast[s.n]=(P.mast[s.n]||0)+1;const after=mastLv(s.n);if(after>before)setTimeout(()=>banner("✨ Maîtrise de "+s.n+" : niveau "+after+" (+"+(after-1)*8+" % de puissance)","gold"),700)}if(BT)BT.curSp=null}}}
{const _dm=damage;damage=function(t,d,cls){if(!BT||typeof d!=="number")return _dm.apply(this,arguments);
  if(t.side==="foe"&&d>0){let m=1+Math.min(.5,(BT.combo||0)*.05);const sp=BT.curSp;if(sp){m*=1+.08*(sp.m-1);if(cls!=="crit"&&Math.random()<.08){cls="crit";m*=1.5;banner("Sort critique !","gold");BT.camShake=.5}}
    if(t.st&&t.st.desq>0)m*=1.25;d=Math.max(1,Math.round(d*m));BT.combo=(BT.combo||0)+1;comboShow();if(cls==="crit")BT.camShake=Math.max(BT.camShake||0,.45);
    if(sp&&ELST[sp.el]&&t.hp-d>0){const[st,ch]=ELST[sp.el];if(Math.random()<ch){t.st=t.st||{};const fresh=!(t.st[st]>0);t.st[st]=STEF[st].d;if(fresh)setTimeout(()=>{if(BT)popNum(t,STEF[st].i+" "+STEF[st].n,"weak")},260);stIcons(t)}}}
  else if(t.side==="ally"&&d>0){if(BT.blind&&Math.random()<.35){popNum(t,"Raté !","heal");return}if(BT.combo>=2)setTimeout(()=>banner("Combo interrompu","red"),100);BT.combo=0;comboShow()}
  return _dm.call(this,t,d,cls)}}
{const _fa=foeAct;foeAct=async function(f){if(!BT||f.hp<=0)return _fa.apply(this,arguments);const st=f.st=f.st||{};BT.blind=false;
  const tick=async(k,pct,lbl)=>{if(st[k]>0){const v=Math.max(1,Math.ceil(f.max*pct));BT.curSp=null;const c=BT.combo;f.hp=Math.max(0,f.hp-v);f.flash=1;popNum(f,STEF[k].i+" "+v,"");const i=f.tag&&f.tag.querySelector(".hb i");if(i)i.style.width=f.hp/f.max*100+"%";BT.combo=c;st[k]--;stIcons(f);await wait(.35)}};
  await tick("brule",.06);await tick("poison",.05);
  if(f.hp<=0){f.ct=1e9;rParty();return afterAct(f,1)}
  const skip=(k,lbl,prob)=>{if(st[k]>0){st[k]--;stIcons(f);if(Math.random()<prob){banner(f.n+" "+lbl,"spell");popNum(f,STEF[k].i,"");return true}}return false};
  if(skip("gel","est gelé et ne peut pas bouger !",1)||skip("etour","est étourdi !",1)||skip("para","est paralysé !",.5)){await wait(.5);return afterAct(f,1)}
  if(st.aveugle>0){st.aveugle--;stIcons(f);BT.blind=true}if(st.desq>0){st.desq--;stIcons(f)}
  try{return await _fa.apply(this,arguments)}finally{if(BT)BT.blind=false}}}
/* afficher la maîtrise dans le menu Magie */
{const _mm=magicMenu;magicMenu=function(a){const r=_mm.apply(this,arguments);try{if(a&&a.id==="hero"){const L=spells(a.id);document.querySelectorAll("#bCmd button, #bMenu button, .bmenu button").forEach(b=>{const s=L.find(x=>b.textContent.indexOf(x.n)===0);if(s&&!b.dataset.m){b.dataset.m=1;const lv=mastLv(s.n);if(lv>1)b.insertAdjacentHTML("beforeend",' <small style="color:#ffd86b">★'+lv+"</small>")}})}}catch(e){}return r}}
