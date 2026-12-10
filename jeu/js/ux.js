/* ===== Barre d'objets sur le côté, portes bloquées, niveaux des zones, zones verrouillées, carte de Fiora ===== */
document.head.insertAdjacentHTML("beforeend",`<style>
.hotbar{left:14px!important;top:50%!important;bottom:auto!important;transform:translateY(-50%)!important;flex-direction:column!important}
.zonebar{position:absolute;top:12px;left:50%;transform:translateX(-50%);z-index:6;padding:6px 16px;border-radius:999px;background:#140c22cc;border:1px solid #ffffff22;color:#efe6ff;font:600 13px Inter,system-ui,sans-serif;display:flex;gap:10px;align-items:center;pointer-events:none;transition:transform .35s,box-shadow .35s;white-space:nowrap}
.zonebar b{font-weight:800}.zonebar i{font-style:normal;padding:2px 9px;border-radius:999px;font-size:12px;font-weight:800}.zonebar.pop{transform:translateX(-50%) scale(1.12);box-shadow:0 0 26px #ffd76a66}
.zonebar i.ok{background:#2f8a4a}.zonebar i.mid{background:#c08a1a}.zonebar i.hard{background:#b0303a}.zonebar i.safe{background:#2a6ab0}.zonebar i.lock{background:#5a2a6a}
body:has(.chal) .zonebar{top:auto;bottom:16px}
</style>`);
/* ---------- portes : impossible de traverser ---------- */
{const _bi=buildInterior;buildInterior=function(e){_bi(e);if(INT&&INT.d)addB(IX-2.3,INT.d/2-.2,IX+2.3,INT.d/2+.8)}}
{const _re=registerEntrances;registerEntrances=function(){_re.apply(this,arguments);for(const hs of HOUSES){if(!hs.sh||!HSH[hs.sh])continue;const ry=hs.ry,al=Math.abs(Math.sin(ry))>.99||Math.abs(Math.cos(ry))>.99;if(al)continue;
  const dims=HSH[hs.sh],s=hs.d/dims[1],hw=dims[0]/2*s,hd=hs.d/2,c=Math.cos(ry),sn=Math.sin(ry);for(let u=-hw+.5;u<=hw-.4;u+=1.1)for(let v=-hd+.5;v<=hd-.4;v+=1.1)addC(hs.x+u*c+v*sn,hs.z-u*sn+v*c,.75)}}}
/* ---------- niveaux et verrous des zones ---------- */
const ZLOCK={galuna:{q:"m12",t:"Termine la quête « Convocation à Éras »"},iles:{lvl:18},tenro:{q:"m16",t:"Commence la quête « L'appel de Tenrya »"},ruines:{q:"m13"},nordlointain:{lvl:26},estlointain:{lvl:26},sudextreme:{lvl:30}};
function zoneInfo(r){const Z=ZONES[r];if(TOWN[r])return{n:TOWN[r].n.split(",")[0],safe:1};if(r==="ocean")return{n:"Océan de Fiora",sea:1};if(r==="interieur")return null;return{n:Z?Z.n:RN(r),lv:Z&&Z.lv}}
function zoneLocked(r){if(!P||TOWN[r])return null;const L=ZLOCK[r],Z=ZONES[r];if(L&&L.q&&!(done(L.q)||active(L.q)||Object.keys(Q).some(id=>Q[id].main&&done(id)&&+id.slice(1)>+L.q.slice(1))))return L.t||("Termine d'abord la quête « "+Q[L.q].t+" »");
  const need=L&&L.lvl?L.lvl:Z&&Z.lv&&Z.lv[0]>=10?Z.lv[0]-3:0;if(need&&P.lvl<need)return"Niveau "+need+" requis (tu es niveau "+P.lvl+")";return null}
{const zb=document.createElement("div");zb.className="zonebar";zb.style.display="none";$("vPlay").appendChild(zb);let lastZ="",lastL=-1,lt=0;
  setInterval(()=>{if(!P||!built||!$("vPlay").classList.contains("on")){zb.style.display="none";return}if(INSIDE){zb.style.display="none";lastZ="";return}
    const r=region(pl.x,pl.z),inf=zoneInfo(r);if(!inf){zb.style.display="none";return}zb.style.display="";if(r===lastZ&&P.lvl===lastL)return;const isNew=r!==lastZ;lastZ=r;lastL=P.lvl;
    let tag;if(inf.safe)tag='<i class="safe">Zone sûre</i>';else if(inf.sea)tag='<i class="safe">En mer</i>';else if(inf.lv){const d=inf.lv[0]-P.lvl;tag='<i class="'+(d>=3?"hard":d>=0?"mid":"ok")+'">Monstres niv. '+inf.lv[0]+"–"+inf.lv[1]+"</i>"}else tag="";
    zb.innerHTML="📍 <b>"+esc(inf.n)+"</b>"+tag;if(isNew){zb.classList.add("pop");setTimeout(()=>zb.classList.remove("pop"),450)}},300)}
{const _u=update;update=function(dt){const ox=pl.x,oz=pl.z,bx=BOAT.x,bz=BOAT.z,r0=region(pl.x,pl.z);_u(dt);if(!P||INSIDE)return;
  if(BOAT.on){const r=region(BOAT.x,BOAT.z);if(r!==region(bx,bz)){const why=zoneLocked(r);if(why){BOAT.x=bx;BOAT.z=bz;BOAT.v=0;pl.x=bx;pl.z=bz;lockMsg(r,why)}}return}
  const r=region(pl.x,pl.z);if(r!==r0){const why=zoneLocked(r);if(why&&!zoneLocked(r0)){pl.x=ox;pl.z=oz;lockMsg(r,why)}}}}
let lockT=0;function lockMsg(r,why){const n=now();if(n-lockT<2.5)return;lockT=n;const inf=zoneInfo(r)||{n:RN(r)};toast("🔒 "+inf.n+" est verrouillée : "+why);sfx.hurt&&sfx.hurt()}
/* ---------- carte façon Fiora (parchemin) ---------- */
function fioraMap(A){if(A.fimg)return A.fimg;const s=A.img,w=s.width,h=s.height,sx=s.getContext("2d").getImageData(0,0,w,h).data,K=3,W=w*K,Hh=h*K;
  const cls=new Uint8Array(w*h);const eq=(o,c)=>Math.abs(sx[o]-c[0])<3&&Math.abs(sx[o+1]-c[1])<3&&Math.abs(sx[o+2]-c[2])<3;
  for(let i=0;i<w*h;i++){const o=i*4;cls[i]=eq(o,[40,100,170])?1:eq(o,[70,150,200])?2:eq(o,[236,208,160])?3:eq(o,[125,110,102])?4:eq(o,[212,178,124])?5:eq(o,[246,248,250])?6:eq(o,[200,210,210])?7:eq(o,[130,160,120])?8:eq(o,[230,210,154])?9:
    (eq(o,[50,120,55])||eq(o,[40,90,55])||eq(o,[52,140,62])||eq(o,[82,128,80]))?10:11}
  const COL={1:[134,166,178],2:[163,192,196],3:[200,160,112],4:[150,134,118],5:[176,128,78],6:[243,238,226],7:[190,164,124],8:[212,196,148],9:[236,218,168],10:[176,188,132],11:[230,216,172]};
  const c=document.createElement("canvas");c.width=W;c.height=Hh;const x=c.getContext("2d"),img=x.createImageData(W,Hh),d=img.data;let seedN=1;const rnd=()=>{seedN=(seedN*16807)%2147483647;return seedN/2147483647};
  for(let j=0;j<Hh;j++)for(let i=0;i<W;i++){const k=cls[(j/K|0)*w+(i/K|0)],col=COL[k],n=(rnd()-.5)*10,o=(j*W+i)*4,e=Math.min(i,j,W-1-i,Hh-1-j),vig=Math.min(1,e/90)*.12+.88;
    d[o]=(col[0]+n)*vig;d[o+1]=(col[1]+n)*vig;d[o+2]=(col[2]+n*.8)*vig;d[o+3]=255}
  // côtes
  const water=k=>k===1||k===2;for(let j=1;j<h-1;j++)for(let i=1;i<w-1;i++){const k=cls[j*w+i];if(water(k))continue;if(water(cls[j*w+i-1])||water(cls[j*w+i+1])||water(cls[(j-1)*w+i])||water(cls[(j+1)*w+i]))for(let a=0;a<K;a++)for(let b=0;b<K;b++){const o=((j*K+b)*W+i*K+a)*4;d[o]=88;d[o+1]=70;d[o+2]=48}}
  x.putImageData(img,0,0);
  // vaguelettes près des côtes
  x.strokeStyle="#6f8f9c88";x.lineWidth=1;for(let n=0;n<2600;n++){const i=rnd()*w|0,j=rnd()*h|0;if(cls[j*w+i]!==2)continue;x.beginPath();x.arc(i*K,j*K,3,Math.PI*1.1,Math.PI*1.9);x.stroke()}
  // forêts et montagnes dessinées
  for(let j=2;j<h-2;j+=3)for(let i=2;i<w-2;i+=3){const k=cls[j*w+i],px=i*K+(rnd()-.5)*3,py=j*K+(rnd()-.5)*3;
    if(k===10&&rnd()<.75){x.fillStyle="#6a7d4a";x.beginPath();x.arc(px,py-2,2.6,0,7);x.fill();x.fillStyle="#5a4630";x.fillRect(px-.4,py,1,2.2)}
    else if((k===7||k===6)&&rnd()<.55){x.fillStyle=k===6?"#f6f2ea":"#a88a62";x.strokeStyle="#5a4630";x.lineWidth=.8;x.beginPath();x.moveTo(px-4,py+3);x.lineTo(px,py-4);x.lineTo(px+4,py+3);x.closePath();x.fill();x.stroke()}}
  const P2=(wx,wz)=>[(wx-A.x0)/A.mms*K,(wz-A.z0)/A.mms*K];
  const lab=(t,wx,wz,sz,col,st)=>{const p=P2(wx,wz);x.font=(st||"italic 700 ")+sz+"px Georgia,serif";x.textAlign="center";x.lineWidth=5;x.lineJoin="round";x.strokeStyle="#f6ecd2";x.strokeText(t,p[0],p[1]);x.fillStyle=col;x.fillText(t,p[0],p[1])};
  for(const k in ZONES){const Z=ZONES[k];if((Z.area||"main")!==A.id||Z.cx==null)continue;lab(Z.n,Z.cx,Z.cz+14,13,"#4a2a10")}
  if(A.id==="main"){lab("Océan de l'Ouest",...WF(-2400,-300),20,"#3e5e6e","italic 700 ");lab("Mer de Tenrya",...WF(-1280,240),18,"#3e5e6e");lab("Mer du Sud",...WF(400,1200),22,"#3e5e6e","italic 700 ");lab("Golfe de l'Est",...WF(1700,-900),20,"#3e5e6e");
    // cartouche du titre
    x.fillStyle="#f2e6c4ee";x.strokeStyle="#5a4630";x.lineWidth=3;x.beginPath();x.roundRect(30,26,330,84,12);x.fill();x.stroke();x.lineWidth=1;x.beginPath();x.roundRect(37,33,316,70,9);x.stroke();
    x.fillStyle="#4a3420";x.textAlign="center";x.font="700 30px Georgia,serif";x.fillText("Royaume de Fiora",195,70);x.font="italic 14px Georgia,serif";x.fillText("Terre des guildes et de la magie",195,94);
    // rose des vents
    const cx=W-110,cy=Hh-110;x.save();x.translate(cx,cy);for(let i=0;i<8;i++){x.rotate(Math.PI/4);x.fillStyle=i%2?"#c8a878":"#5a4630";x.beginPath();x.moveTo(0,-(i%2?38:62));x.lineTo(9,0);x.lineTo(-9,0);x.closePath();x.fill()}x.restore();
    x.beginPath();x.arc(cx,cy,30,0,7);x.strokeStyle="#5a4630";x.lineWidth=2;x.stroke();x.fillStyle="#4a3420";x.font="700 18px Georgia,serif";x.fillText("N",cx,cy-70)}
  x.strokeStyle="#5a4630";x.lineWidth=6;x.strokeRect(5,5,W-10,Hh-10);x.lineWidth=1.5;x.strokeRect(14,14,W-28,Hh-28);
  A.fimg=c;return c}
{const _mp=mapPanel;mapPanel=function(){const A=INSIDE?AREAS[0]:areaAt(pl.x);if(!A.img)return _mp.apply(this,arguments);const o=A.img;try{A.img=fioraMap(A)}catch(e){console.error(e)}try{return _mp.apply(this,arguments)}finally{A.img=o}}}
