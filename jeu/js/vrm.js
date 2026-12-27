/* ===== Personnages VRoid (.vrm pré-converti) : chargement, rendu toon texturé, animation procédurale ===== */
const VRMD={},VRM={},VRMTH={},VRMSC=1.16;let PVR=null,PVRD=null;
const VS_VRM=`attribute vec3 p;attribute vec3 n;attribute vec2 uv;attribute vec4 j;attribute vec4 w;attribute vec3 bk;
uniform mat4 B[28];uniform mat4 VP;uniform mat4 M;uniform mat4 LVP;uniform float Blink;uniform float Ol;
varying vec2 vu;varying vec3 vn;varying vec3 vw;varying vec4 vs;
void main(){mat4 S=B[int(j.x)]*w.x+B[int(j.y)]*w.y+B[int(j.z)]*w.z+B[int(j.w)]*w.w;vec4 wp=M*(S*vec4(p+bk*Blink,1.));vec3 N=normalize((M*(S*vec4(n,0.))).xyz);
 wp.xyz+=N*Ol;vu=uv;vn=N;vw=wp.xyz;vs=LVP*wp;gl_Position=VP*wp;}`;
const FS_VRM=`precision highp float;varying vec2 vu;varying vec3 vn;varying vec3 vw;varying vec4 vs;
uniform sampler2D Tx;uniform sampler2D Sh;uniform vec4 Col;uniform vec3 Shd;uniform float Shf;uniform float Ty;uniform float Cut;uniform float Olp;uniform vec3 Oc;uniform float Bl;
uniform vec3 Sun;uniform vec3 SunC;uniform vec3 Amb;uniform vec3 Gnd;uniform vec3 Fog;uniform vec3 Cam;uniform vec2 FR;uniform float ShOn;uniform float Em;uniform float Stu;
float up(vec4 c){return dot(c,vec4(1.,1./255.,1./65025.,1./16581375.));}
float shadow(vec3 N){vec3 s=vs.xyz/vs.w*.5+.5;if(s.x<.002||s.x>.998||s.y<.002||s.y>.998||s.z>1.)return 1.;
 float b=.0015+.003*(1.-abs(dot(N,Sun)));float r=0.;vec2 t=vec2(1./2048.);
 for(int i=-1;i<=1;i++)for(int k=-1;k<=1;k++){r+=step(s.z-b,up(texture2D(Sh,s.xy+vec2(float(i),float(k))*t*1.3)));}return r/9.;}
void main(){vec4 bc=texture2D(Tx,vu)*Col;if(bc.a<Cut)discard;vec3 N=normalize(vn);if(!gl_FrontFacing)N=-N;
 float nd=dot(N,Sun);float sa=ShOn>.5?mix(1.,shadow(N),.85):1.;float lo=-1.+Ty,hi=1.-Ty;float t=clamp((nd*sa+Shf-lo)/max(hi-lo,.0001),0.,1.);if(sa<.5)t=min(t,.35);
 vec3 hemi=mix(Gnd,Amb,N.y*.5+.5);vec3 li=clamp(SunC*.8+hemi*.5,vec3(.2),vec3(1.12));if(Stu>.5)li=vec3(1.02,1.,.98);
 vec3 c=mix(bc.rgb*Shd*.92,bc.rgb,t)*li;vec3 V=normalize(Cam-vw);c+=bc.rgb*pow(1.-max(dot(N,V),0.),5.)*.18*t+bc.rgb*Em;
 if(Olp>.5)c=mix(Oc,bc.rgb*.32,.5)*li;
 float f=clamp((distance(vw,Cam)-FR.x)/(FR.y-FR.x),0.,1.);f=f*f*(3.-2.*f);c=mix(c,Fog,f);gl_FragColor=vec4(clamp(c,0.,1.),Bl>.5?bc.a:1.);}`;
const VS_VRMD=`attribute vec3 p;attribute vec4 j;attribute vec4 w;uniform mat4 B[28];uniform mat4 LVP;uniform mat4 M;
void main(){mat4 S=B[int(j.x)]*w.x+B[int(j.y)]*w.y+B[int(j.z)]*w.z+B[int(j.w)]*w.w;gl_Position=LVP*M*(S*vec4(p,1.));}`;
function vrmProgs(){if(PVR||!gl)return!!PVR;const hp=gl.getShaderPrecisionFormat(gl.FRAGMENT_SHADER,gl.HIGH_FLOAT),fix=s=>hp&&hp.precision>0?s:s.replace("precision highp float;","precision mediump float;");
  PVR=mkProg(VS_VRM,fix(FS_VRM),{p:0,n:1,uv:2,j:3,w:4,bk:5});if(PD)PVRD=mkProg(VS_VRMD,FS_D,{p:0,j:3,w:4});return!!PVR}
function vrmLoad(nm){if(VRM[nm])return;VRM[nm]={ready:false};if(VRMD[nm]){vrmBuild(nm);return}const s=document.createElement("script");s.src="models/"+nm+".js";s.onerror=()=>{VRM[nm].fail=true};document.head.appendChild(s)}
window.VRMREADY=nm=>{if(VRM[nm]&&!VRM[nm].ready)vrmBuild(nm)};
function vrmBuild(nm){const D=VRMD[nm],R=VRM[nm];if(!gl||!vrmProgs()){R.fail=true;return}const m=D.meta,raw=atob(D.bin),u8=new Uint8Array(raw.length);for(let i=0;i<raw.length;i++)u8[i]=raw.charCodeAt(i);
  R.vb=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,R.vb);gl.bufferData(gl.ARRAY_BUFFER,u8.subarray(0,m.lay.idx),gl.STATIC_DRAW);
  R.ib=gl.createBuffer();gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,R.ib);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint16Array(u8.buffer,m.lay.idx,m.ni),gl.STATIC_DRAW);
  R.m=m;R.bones=m.bones;if(D.thumb)VRMTH[nm]=D.thumb;R.tex=D.tex.map(()=>null);let left=D.tex.length;
  const white=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,white);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,1,1,0,gl.RGBA,gl.UNSIGNED_BYTE,new Uint8Array([255,255,255,255]));R.white=white;
  D.tex.forEach((src,i)=>{const im=new Image();im.onload=()=>{const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,false);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,im);
      const p2=v=>(v&(v-1))===0;if(p2(im.width)&&p2(im.height)){gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.REPEAT);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.REPEAT)}
      else{gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE)}
      gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);R.tex[i]=t;if(--left<=0){R.ready=true;D.tex=null}};im.onerror=()=>{if(--left<=0)R.ready=true};im.src=src});
  D.bin=null;
  const ord=m.prims.map((p,i)=>i);ord.sort((a,b)=>{const A=m.prims[a],B2=m.prims[b],ba=A.am==="BLEND"?1:0,bb=B2.am==="BLEND"?1:0;return ba-bb||A.q-B2.q});R.ord=ord}
/* ---------- pose ---------- */
const VB={};function vbi(R,n){if(!R._bi){R._bi={};R.bones.forEach((b,i)=>R._bi[b.n]=i)}return R._bi[n]}
const lerp=(a,b,t)=>a+(b-a)*t;
/* courbes d'animation (images clés sur un cycle de foulée, interpolation douce) */
function crv(k,p){const n=k.length;p=((p%1)+1)%1;const f=p*n,i=Math.floor(f),u=f-i,a=k[(i-1+n)%n],b=k[i%n],c=k[(i+1)%n],d=k[(i+2)%n],u2=u*u,u3=u2*u;return .5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u2+(-a+3*b-3*c+d)*u3)}
const GAIT={
 /* marche : pas souple, talon puis pointe, bras qui balancent librement, bassin qui ondule */
 walk:{th:[.42,.32,.14,-.06,-.26,-.30,.02,.30],kn:[.04,.24,.12,.06,.30,.72,.70,.22],ft:[.26,.02,-.04,-.12,-.42,-.22,.04,.20],
       arm:[-.42,-.32,-.12,.10,.36,.42,.26,-.02],el:[.20,.18,.22,.30,.44,.48,.36,.24],bob:[-.018,-.03,-.008,.016,.028,.016,-.008,-.03]},
 /* course : penché en avant, genoux hauts, bras pliés qui poussent l'air */
 run:{th:[.78,.40,-.04,-.46,-.70,-.24,.42,.82],kn:[.32,.70,.40,.20,.86,1.75,1.95,1.05],ft:[.14,-.10,-.20,-.56,-.68,-.12,.28,.32],
       arm:[-.78,-.52,-.08,.40,.80,.56,.10,-.40],el:[1.40,1.35,1.48,1.70,1.90,1.80,1.55,1.42],bob:[-.03,-.07,-.04,.025,.065,.075,.04,0]}};
function gaitVal(key,p,v){return lerp(crv(GAIT.walk[key],p),crv(GAIT.run[key],p),v)}
function vrmPose(R,s,g,t){const rot={},bn=R.bones,nb=bn.length,set=(n,M)=>{const i=vbi(R,n);if(i!=null)rot[i]=rot[i]?mul(M,rot[i]):M};
  const by=n=>{const i=vbi(R,n);return i==null?null:bn[i].pos},th=(by("leftUpperLeg")[1]-by("leftLowerLeg")[1]),sh=(by("leftLowerLeg")[1]-by("leftFoot")[1]);
  // lissages (démarrage, arrêt, virages, accélérations)
  const dt=Math.min(.1,Math.max(.001,t-(s._pt2||t)));s._pt2=t;const sm=(k,tg,r)=>{s[k]=(s[k]==null?tg:s[k])+(tg-(s[k]==null?tg:s[k]))*Math.min(1,dt*r);return s[k]};
  const gw=sm("_gw",g.mv?1:0,g.mv?7:5),v=sm("_gvs",g.v,4),ry=g.ry||0;let dy=ry-(s._ryp==null?ry:s._ryp);dy=Math.atan2(Math.sin(dy),Math.cos(dy));s._ryp=ry;
  const turn=sm("_turn",Math.max(-3,Math.min(3,dy/dt)),6)*gw,acc=sm("_acc",(g.mv?1:0)-(s._gwPrev||0),3);s._gwPrev=gw;
  const p=(g.ph||0)/(2*Math.PI),pL=p,pR=p+.5,pa=p-.04,br=Math.sin(t*1.7),idle=1-gw;
  let swL=0,swR=0,kL=0,kR=0,fL=0,fR=0,aL=0,aR=0,eL=.25,eR=.25,down=1.3,lean=0,bob=0,twist=0,headX=0,roll=0,headY=0,headR=0;
  // pose de repos : appui sur une jambe, respiration, petits mouvements
  const ws=Math.sin(t*.35)*.5+.5,shift=sst(clamp((ws-.3)*2.5,0,1))*2-1;
  const iL={sw:.03+.05*Math.max(0,shift),k:.04+.16*Math.max(0,shift)},iR={sw:.03+.05*Math.max(0,-shift),k:.04+.16*Math.max(0,-shift)};
  swL=iL.sw*idle;swR=iR.sw*idle;kL=iL.k*idle;kR=iR.k*idle;fL=-kL*.5+swL*-.3;fR=-kR*.5;roll=-shift*.035*idle;aL=(.06+Math.sin(t*1.1)*.025)*idle;aR=(.06+Math.sin(t*1.1+.7)*.025)*idle;eL=eR=.28;headY=Math.sin(t*.4)*.09*idle;headR=shift*.04*idle;
  bob=(br*.003-(Math.max(kL,kR))*.02)*idle;
  if(gw>.001){const G=(k,ph)=>gaitVal(k,ph,v);
    const tL=G("th",pL),tR=G("th",pR),kl=G("kn",pL),kr=G("kn",pR);swL=lerp(swL,tL,gw);swR=lerp(swR,tR,gw);kL=lerp(kL,kl,gw);kR=lerp(kR,kr,gw);fL=lerp(fL,G("ft",pL),gw);fR=lerp(fR,G("ft",pR),gw);
    const aml=G("arm",pa),amr=G("arm",pa+.5);aL=lerp(aL,aml,gw);aR=lerp(aR,amr,gw);eL=lerp(eL,G("el",pa)+Math.max(0,aml)*.25,gw);eR=lerp(eR,G("el",pa+.5)+Math.max(0,amr)*.25,gw);
    down=lerp(down,lerp(1.3,1.42,v),gw);bob=lerp(bob,G("bob",p*2),gw);twist=(tL-tR)*.5*lerp(.24,.3,v)*gw;lean=lerp(.035,.3,v)*gw+Math.max(0,acc)*.14;roll=lerp(roll,-turn*lerp(.025,.07,v)+Math.sin(p*2*Math.PI)*lerp(.055,.025,v),gw);headX=lean*.7}
  if(g.air){const q=Math.max(-1,Math.min(1,g.vy/8)),up=(q+1)/2,ka=sm("_air",1,10);
    swL=lerp(swL,lerp(.35,.95,up),ka);kL=lerp(kL,lerp(.5,1.45,up),ka);swR=lerp(swR,lerp(-.15,.25,up),ka);kR=lerp(kR,lerp(.35,.8,up),ka);fL=lerp(fL,.15,ka);fR=lerp(fR,-.2,ka);
    down=lerp(down,lerp(.95,.7,up),ka);aL=lerp(aL,lerp(.2,.45,up),ka);aR=lerp(aR,lerp(-.25,.05,up),ka);eL=lerp(eL,.55,ka);eR=lerp(eR,.45,ka);lean=lerp(lean,lerp(.1,.18,up),ka);headX=lerp(headX,-.04,ka)}else s._air=0;
  if(g.land>0&&g.land<1&&!g.air){const c=Math.sin(g.land*Math.PI)*(.35+.25*(1-gw));swL+=c;swR+=c;kL+=c*2;kR+=c*2;fL-=c;fR-=c;lean+=c*.5;down-=c*.25;bob-=(th+sh)*(1-Math.cos(c))}
  // jambes
  set("leftUpperLeg",mul(rotX(swL),rotZ(-.03)));set("rightUpperLeg",mul(rotX(swR),rotZ(.03)));set("leftLowerLeg",rotX(-kL));set("rightLowerLeg",rotX(-kR));set("leftFoot",rotX(fL+kL*.0));set("rightFoot",rotX(fR));
  // bras : léger croisement devant le corps à la course
  const cross=v*gw*.18;set("leftUpperArm",mul(rotY(-Math.max(0,aL)*cross),mul(rotX(aL),rotZ(down+(idle?.02*br:0)))));set("rightUpperArm",mul(rotY(Math.max(0,aR)*cross),mul(rotX(aR),rotZ(-down-(idle?.02*br:0)))));
  set("leftLowerArm",rotY(-eL));set("rightLowerArm",rotY(eR));const hc=lerp(.1,.25,v*gw);set("leftHand",mul(rotZ(.12),rotX(-hc)));set("rightHand",mul(rotZ(-.12),rotX(-hc)));
  set("leftShoulder",rotZ(.05-Math.max(0,aL)*.06*gw));set("rightShoulder",rotZ(-.05+Math.max(0,aR)*.06*gw));
  // tronc : bassin qui tourne, buste qui compense, tête stable
  set("hips",mul(rotY(twist),rotZ(roll+(swL-swR)*.03*gw)));set("spine",mul(rotX(-lean*.5),rotZ(-roll*.4)));set("chest",mul(rotY(-twist*1.6),rotX(-lean*.4+(idle?br*.012:0)+bob*.6)));
  set("upperChest",mul(rotY(-twist*.4),rotX(idle?br*.01:0)));set("neck",mul(rotY(twist*.6),rotX(headX*.4)));set("head",mul(rotY(headY+twist*.5-turn*.08),mul(rotZ(headR-roll*.6),rotX(headX*.45+(idle?Math.sin(t*.6)*.02:0)))));
  // cheveux : ressorts (mouvement secondaire)
  if(vbi(R,"hairB")!=null){const H=s._hs||(s._hs={xb:0,vb:0,zb:0,wb:0,zl:0,wl:0,zr:0,wr:0}),bv=(bob-(s._bobp==null?bob:s._bobp))/dt;s._bobp=bob;
    const spr=(x,vk,tg,K,C)=>{const a=K*(tg-H[x])-C*H[vk];H[vk]+=a*dt;H[x]+=H[vk]*dt;H[x]=Math.max(-.7,Math.min(.7,H[x]))};
    const fw=-(v*gw*.38+lean*.35)+Math.max(-.25,Math.min(.25,bv*.5));for(let i=0;i<2;i++){const h=dt/2;const dd=dt;void dd;}
    spr("xb","vb",fw,70,9);spr("zb","wb",-turn*.05-twist*.25,55,7);spr("zl","wl",-turn*.05+(idle?Math.sin(t*.8)*.02:0)-twist*.2,60,7);spr("zr","wr",-turn*.05-(idle?Math.sin(t*.8+1)*.02:0)-twist*.2,60,7);
    set("hairB",mul(rotZ(H.zb),rotX(H.xb)));set("hairL",mul(rotZ(Math.min(.05,H.zl)),rotX(H.xb*.55)));set("hairR",mul(rotZ(Math.max(-.05,H.zr)),rotX(H.xb*.55)))}
  // poitrine réglable (+ léger rebond)
  if(s.bust!=null&&vbi(R,"bustL")!=null){const a=(s.bust-.5)*2,sxy=1+.2*a,sz=1+.42*a,jb=gw*(.004+.006*v)*Math.sin(p*4*Math.PI-.6)*(.5+s.bust);const S=new Float32Array([sxy,0,0,0,0,sxy,0,0,0,0,sz,0,0,a*.006+jb,0,1]);set("bustL",S);set("bustR",S)}
  const W=new Array(nb),out=R._out||(R._out=new Float32Array(28*16));
  for(let i=0;i<nb;i++){const b=bn[i],pp=b.p>=0?bn[b.p].pos:[0,-bob,0],L=mul(trans(b.pos[0]-pp[0],b.pos[1]-pp[1],b.pos[2]-pp[2]),rot[i]||ID);W[i]=b.p>=0?mul(W[b.p],L):L;
    out.set(mul(W[i],trans(-b.pos[0],-b.pos[1],-b.pos[2])),i*16)}
  return W}
function vrmGait(s,x,z,t,k){const dt=t-(s._pt||t);let d=s._px==null?0:Math.hypot(x-s._px,z-s._pz);s._px=x;s._pz=z;s._pt=t;if(dt<=0)return;
  if(d>12||d/dt>40)d=0;const raw=(typeof heroParts!=="undefined"&&s===heroParts&&!BT&&typeof pl!=="undefined")?(pl.mv&&d>0?(pl.cv||0):0):d/dt;s._v=(s._v||0)+(raw-(s._v||0))*Math.min(1,dt*9);const sc=k/VRMSC,v=Math.max(0,Math.min(1,(s._v/sc-3.2)/4.2));
  s._gv=v;if(d>0)s._ph=(s._ph||0)+d/(lerp(1.2,2.25,v)*sc)*Math.PI}
/* ---------- rendu ---------- */
let VRU={f:-1};function vrmUni(sp){if(sp)return{LVP:RU.LVPs||ID};return RU}
function drawVRM(s,x,y,z,ry,sc,walk,em,sp){const R=VRM[s.vrm];const t=now();if(sp&&!PVRD)return;
  const k=s.th?sc*s.th/R.m.ymax:sc*VRMSC*(s.vh||1),M=mdl(x,y,z,ry,k);if(!sp||!s._W||!R._out){vrmGait(s,x,z,t,k);const hero=s===heroParts&&!BT,air=hero&&pl.air;if(s._air&&!air)s._lt0=t;s._air=air;
    const land=s._lt0?Math.max(0,1-(t-s._lt0)/.3):0,mv=!air&&(s._v||0)>.6&&!(hero&&BOAT.on);if(hero&&BOAT.on){s._v=0;s._gv=0}s._W=vrmPose(R,s,{mv,ry,v:s._gv||0,ph:s._ph||0,air,vy:hero?pl.vy:0,land:land>0?1-land:0},t)}
  // mains (sorts, orbes)
  if(!sp){for(const[nm,key]of[["leftHand","_hL"],["rightHand","_hR"]]){const i=vbi(R,nm);if(i==null)continue;const W=s._W[i],h=mul(M,mul(W,trans(0,0,0)));const off=nm==="leftHand"?-.06:.06,hh=mul(M,mul(W,trans(off,-.02,0)));s[key]=[hh[12],hh[13],hh[14]]}s._M=M;s._MK=M;s._sw=0}
  const pr=sp?PVRD:PVR,u=pr.u,U=vrmUni(sp),prev=sp?PD:PM;gl.useProgram(pr.p);gl.uniformMatrix4fv(u["B[0]"]||u.B,false,R._out);gl.uniformMatrix4fv(u.M,false,M);gl.uniformMatrix4fv(u.LVP,false,U.LVP);
  gl.bindBuffer(gl.ARRAY_BUFFER,R.vb);const L=R.m.lay;for(let i=0;i<6;i++)gl.disableVertexAttribArray(i);
  const at=(i,n,ty,nz,off)=>{gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,n,ty,nz,0,off)};at(0,3,gl.FLOAT,false,L.pos);at(3,4,gl.UNSIGNED_BYTE,false,L.j);at(4,4,gl.UNSIGNED_BYTE,true,L.w);
  gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,R.ib);
  if(sp){for(const i of R.ord){const p=R.m.prims[i];if(p.am==="BLEND")continue;gl.drawElements(gl.TRIANGLES,p.c,gl.UNSIGNED_SHORT,p.s*2)}}
  else{at(1,3,gl.FLOAT,false,L.nrm);at(2,2,gl.FLOAT,false,L.uv);at(5,3,gl.FLOAT,false,L.bk);
    for(const n of["VP","Sun","SunC","Amb","Gnd","Fog","Cam"])if(u[n])(n==="VP"?gl.uniformMatrix4fv(u[n],false,U[n]):gl.uniform3fv(u[n],U[n]));gl.uniform2fv(u.FR,U.FR);gl.uniform1f(u.ShOn,U.ShOn);gl.uniform1f(u.Em,em||0);gl.uniform1f(u.Stu,typeof STUDIO!=="undefined"&&STUDIO?1:0);
    if(!s._bt||t>s._bt+.18){if(!s._bt||t>s._bt+.18)s._bt=t+2.2+Math.random()*3}const bt=t-(s._bt-.18),blink=bt>0&&bt<.18?Math.sin(bt/.18*Math.PI):0;gl.uniform1f(u.Blink,blink);
    gl.uniform1i(u.Sh,0);gl.uniform1i(u.Tx,1);gl.activeTexture(gl.TEXTURE1);
    const pass=ol=>{for(const i of R.ord){const p=R.m.prims[i];if(ol&&!p.ow)continue;const bl=p.am==="BLEND"&&!ol;gl.bindTexture(gl.TEXTURE_2D,R.tex[p.img]||R.white);
        gl.uniform4fv(u.Col,(s._pc&&s._pc[i])||p.col);gl.uniform3fv(u.Shd,p.sh);gl.uniform1f(u.Shf,p.shf);gl.uniform1f(u.Ty,p.ty);gl.uniform1f(u.Cut,p.am==="OPAQUE"?-1:bl?.02:p.cut);gl.uniform1f(u.Bl,bl?1:0);
        gl.uniform1f(u.Ol,ol?Math.max(p.ow,.0009)*k*1.6:0);gl.uniform1f(u.Olp,ol?1:0);gl.uniform3fv(u.Oc,p.oc);
        if(ol){gl.enable(gl.CULL_FACE);gl.cullFace(gl.FRONT)}else if(!p.ds){gl.enable(gl.CULL_FACE);gl.cullFace(gl.BACK)}else gl.disable(gl.CULL_FACE);
        if(bl){gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false)}
        gl.drawElements(gl.TRIANGLES,p.c,gl.UNSIGNED_SHORT,p.s*2);if(bl){gl.disable(gl.BLEND);gl.depthMask(true)}}};
    pass(false);if(OPT.outline!==false)pass(true);gl.disable(gl.CULL_FACE);gl.cullFace(gl.BACK);gl.activeTexture(gl.TEXTURE0)}
  for(let i=0;i<6;i++)gl.disableVertexAttribArray(i);gl.useProgram(prev.p);attribs(!sp)}
/* ---------- intégration ---------- */
{const _hm=heroModel;heroModel=function(Lk){const fb=_hm(Lk);if(Lk)return fb;const L=Object.assign({},LOOKDEF,curLook());if(!L.sex&&P&&P.g)L.sex=P.g;if(L.vrm===false)return fb;
  const nm=L.sex==="homme"?"homme":"fille";vrmLoad(nm);if(VRM[nm].fail)return fb;return Object.assign({},fb,{vrm:nm,fb,vh:L.h||1,bust:L.sex==='homme'?null:(L.chestS>=0?L.chestS:.5)})}}
{const _dc=drawChar;drawChar=function(s,x,y,z,ry,sc,walk,tint,em,sp){if(s&&s.vrm){const R=VRM[s.vrm];if(R&&R.ready&&!R.fail)return drawVRM(s,x,y,z,ry,sc,walk,em,sp);
    const r=_dc(s.fb,x,y,z,ry,sc,walk,tint,em,sp);if(!sp){s._hL=s.fb._hL;s._hR=s.fb._hR;s._M=s.fb._M;s._sw=s.fb._sw}return r}return _dc(s,x,y,z,ry,sc,walk,tint,em,sp)}}
setInterval(()=>{if(typeof heroParts!=="undefined"&&heroParts&&heroParts.vrm&&!heroParts.fb._done){const R=VRM[heroParts.vrm];if(R&&R.fail){heroParts.fb._done=1;rebuildHero()}}},1500);
/* créateur : choix du style (VRoid / personnalisable) */
{const _r=rSty;rSty=function(){_r();const ov=$("styv");if(!ov||!STY||!P||!P.look)return;const L=P.look,vr=L.vrm!==false,pn=ov.querySelector(".epanel");if(!pn)return;
  const sec='<div class="esec"><h5>Style du personnage</h5><div class="echips"><button class="'+(vr?"on":"")+'" data-vrm="1">✨ Héros détaillé</button><button class="'+(!vr?"on":"")+'" data-vrm="0">🎨 Personnalisable</button></div><p class="muted">'+(vr?"Un héros très détaillé, coiffure et tenue incluses. Le genre choisit la version fille ou garçon.":"Le personnage du jeu, à modifier pièce par pièce (cheveux, tenue, visage…).")+"</p></div>";
  const crM=STY.mode==="create";
  if(crM&&STY.step===0){const ss=pn.querySelectorAll(".esec");(ss[1]||pn.firstChild).insertAdjacentHTML("afterend",sec);if(vr&&ss[2])ss[2].style.display="none"}
  else if(!crM&&!vr){pn.insertAdjacentHTML("afterbegin",sec)}
  else if((crM&&STY.step===1&&vr)||(!crM&&vr)){const rl=ov.querySelector(".erail");if(rl)rl.style.display="none";const rd=$("eRand");if(rd)rd.style.display="none";
    const h=L.h||1;pn.innerHTML=sec+'<div class="esec"><h5>Silhouette</h5><div class="eslide"><span>Taille</span><input type="range" min=".9" max="1.1" step=".01" value="'+h+'" data-vh="1"><output>'+Math.round(170*h)+' cm</output></div>'+((L.sex||P.g)!=="homme"?'<div class="eslide"><span>Poitrine</span><input type="range" min="0" max="1" step=".02" value="'+(L.chestS>=0?L.chestS:.5)+'" data-vb="1"><output>'+Math.round((L.chestS>=0?L.chestS:.5)*100)+' %</output></div>':"")+'</div>'+
      '<div class="esec"><p class="muted">'+(STY.mode==="shop"?"Les tenues de la boutique s'appliquent au style personnalisable. ":"")+"Ce héros garde sa coiffure et sa tenue d'origine.</p></div>";
    const ok=$("eOk");if(ok&&STY.mode==="shop")ok.textContent="Valider"}
  pn.querySelectorAll("[data-vrm]").forEach(e=>e.onclick=()=>{L.vrm=e.dataset.vrm==="1";click();rebuildHero();rSty()});
  pn.querySelectorAll("[data-vb]").forEach(e=>e.oninput=()=>{L.chestS=+e.value;e.nextElementSibling.textContent=Math.round(L.chestS*100)+" %";if(heroParts)heroParts.bust=L.chestS});
  pn.querySelectorAll("[data-vh]").forEach(e=>e.oninput=()=>{L.h=+e.value;e.nextElementSibling.textContent=Math.round(170*L.h)+" cm";if(heroParts)heroParts.vh=L.h})}}
{const _c=styleCost;styleCost=function(){return P&&P.look&&P.look.vrm!==false&&STY&&STY.mode==="shop"?0:_c()}}
heroOrbs=function(){};
{const _pt=portrait;portrait=function(id){if(id==="hero"&&heroParts&&heroParts.vrm&&VRMTH[heroParts.vrm])return'<img class="port" src="'+VRMTH[heroParts.vrm]+'" style="border-radius:50%;object-fit:cover;background:#1a1420">';return _pt(id)}}
/* ===== Armes de classe (portées sur le personnage) ===== */
const WPN={mage:["🔮","Bâton élémentaire","Porté dans le dos"],chevalier:["⚔️","Épée runique et bouclier","Épée à la hanche, bouclier dans le dos"],archer:["🏹","Arc céleste et carquois","Portés dans le dos"],
  slayer:["🐉","Gantelets du dragon","Portés aux avant-bras"],invocateur:["🗝️","Clés des esprits et fouet stellaire","Portés à la ceinture"],ombre:["🗡️","Dagues jumelles de l'ombre","Croisées dans le dos"]};
const WGEO={};
function wpnGeo(cls,el){const key=cls+":"+el;if(WGEO[key])return WGEO[key];const g=new Geo(),G=new Geo(),ec=(E[el]&&E[el].a)||"#ffd76a",steel="#d8dde6",gold="#d8b04a",wood="#6a4528",dark="#2a2230",leather="#5a3a24";
  const lim=(o)=>{const a=[],b=[];return{a,b}};void lim;
  if(cls==="mage"){cyl(g,T({y:-.75}),.017,.015,1.45,8,wood);cyl(g,T({y:.62}),.03,.022,.08,8,gold);for(let i=0;i<4;i++){const a=i*1.57;box(g,T({x:Math.cos(a)*.04,y:.68,z:Math.sin(a)*.04,rz:Math.cos(a)*.4,rx:Math.sin(a)*.4}),.012,.1,.012,gold)}sph(G,T({y:.76}),.055,ec,10,7)}
  else if(cls==="chevalier"){box(g,T({y:-.72}),.05,.7,.012,steel);box(g,T({y:-.02}),.22,.035,.045,gold);cyl(g,T({y:.01}),.018,.018,.17,8,dark);sph(g,T({y:.2}),.03,gold,8,5);
    cyl(g,T({x:0,y:0,z:0,rx:Math.PI/2,w:0,sx:1,sy:1,sz:1}),.001,.001,.001,3,dark)}
  else if(cls==="archer"){const R=.62,n=12;for(let i=0;i<n;i++){const a0=-.95+1.9*i/n,a1=-.95+1.9*(i+1)/n,x0=Math.cos(a0)*R-R*.62,y0=Math.sin(a0)*R,x1=Math.cos(a1)*R-R*.62,y1=Math.sin(a1)*R,len=Math.hypot(x1-x0,y1-y0);
      box(g,T({x:x0,y:y0,rz:Math.atan2(x0-x1,y1-y0)}),.03,len+.01,.024,i===n/2||i===n/2-1?leather:"#8a5a2e")}const ex=Math.cos(.95)*R-R*.62;box(g,T({x:ex,y:-Math.sin(.95)*R}),.004,2*Math.sin(.95)*R,.004,"#f0ece0")}
  else if(cls==="slayer"){cyl(g,T({rz:Math.PI/2,x:.09}),.048,.042,.18,10,"#a8282a");cyl(g,T({rz:Math.PI/2,x:.1}),.051,.051,.025,10,gold);cyl(g,T({rz:Math.PI/2,x:-.065}),.05,.05,.025,10,gold);for(let i=0;i<4;i++)box(g,T({x:i*.04-.04,y:.045,z:0,rz:-.4}),.02,.03,.02,"#f0c050")}
  else if(cls==="invocateur"){for(let i=0;i<12;i++){const a=i/12*6.283;box(g,T({x:Math.cos(a)*.045,y:Math.sin(a)*.045,rz:a}),.008,.026,.008,gold)}for(let i=0;i<5;i++){const a=-1.1+i*.55,x=Math.cos(a-1.57)*.05,y=Math.sin(a-1.57)*.05;box(g,T({x,y:y-.07,rz:a*.5}),.012,.08,.006,i%2?"#c0c8d8":gold);box(g,T({x:x+.012,y:y-.1,rz:a*.5}),.018,.012,.006,i%2?"#c0c8d8":gold)}}
  else if(cls==="ombre"){for(const sd of[-1,1]){const t0={rz:sd*.65};box(g,T(Object.assign({y:0},t0)),.035,.34,.008,"#3a3644");box(g,T(Object.assign({y:-.02,x:0},t0)),.1,.02,.03,"#7a3ad8");cyl(g,T(Object.assign({y:-.13,x:0},t0,{rz:sd*.65+Math.PI})),.014,.014,.12,6,dark)}}
  const sh=new Geo();if(cls==="chevalier"){cyl(sh,T({rx:Math.PI/2,z:-.02}),.27,.27,.04,20,"#7a8494");cyl(sh,T({rx:Math.PI/2,z:-.025}),.24,.24,.045,20,"#3a4a8a");cyl(sh,T({rx:Math.PI/2,z:-.03}),.08,.08,.05,12,gold);box(sh,T({y:-.17,z:-.05}),.04,.34,.012,gold);box(sh,T({y:0,z:-.05}),.3,.04,.012,gold)}
  if(cls==="archer"){cyl(sh,T({y:-.25}),.06,.055,.5,10,leather);cyl(sh,T({y:.22}),.065,.065,.03,10,gold);for(let i=0;i<5;i++){const a=i*1.25,x=Math.cos(a)*.03,z=Math.sin(a)*.03;cyl(sh,T({x,z,y:.15}),.005,.005,.22,4,"#d8c8a0");box(sh,T({x,z,y:.33}),.02,.06,.003,i%2?"#e8e8f0":"#c03040")}}
  if(cls==="invocateur"){for(let i=0;i<10;i++){const a=i/10*6.283;cyl(sh,T({x:Math.cos(a)*.07,y:Math.sin(a)*.07,rz:a,z:0}),.007,.007,.05,5,"#e8c8f0")}}
  return WGEO[key]={m:upload(g),gl:upload(G),sh:upload(sh)}}
function drawWeapon(s,sp){if(!P||!P.cls||!WPN[P.cls]||s!==heroParts||INSIDE&&false)return;const w=wpnGeo(P.cls,P.elem),D=sp?drawDepth:(m,M)=>drawMesh(m,M,ONE,0);const c=P.cls;
  let back,hipL,hipR,arms;if(s.vrm&&VRM[s.vrm]&&VRM[s.vrm].ready){if(!s._W||!s._MK)return;}if(s.vrm&&s._W&&s._MK&&VRM[s.vrm]&&VRM[s.vrm].ready){const R=VRM[s.vrm],W=s._W,M=s._MK,B=n=>{const i=vbi(R,n);return mul(M,W[i])};
    back=mul(B("upperChest"),trans(0,-.02,.13));hipL=mul(B("hips"),trans(-.17,-.02,.02));hipR=mul(B("hips"),trans(.17,-.02,.02));arms=[mul(B("leftLowerArm"),trans(-.12,0,0)),mul(B("rightLowerArm"),trans(.12,0,0))]}
  else{if(!s._M)return;const M=s._M;back=mul(M,trans(0,1.38,.24));hipL=mul(M,trans(-.3,.98,0));hipR=mul(M,trans(.3,.98,0));arms=null}
  const old=TOON;if(!sp&&OPT.toon!==false)TOON=1;
  try{if(c==="mage"){const A=mul(back,rotZ(.55));D(w.m,A);if(!sp)drawMesh(w.gl,A,ONE,.9);else drawDepth(w.gl,A)}
  else if(c==="chevalier"){D(w.m,mul(hipL,mul(rotZ(-.25),rotX(-.35))));D(w.sh,mul(back,trans(0,0,.03)))}
  else if(c==="archer"){D(w.m,mul(back,mul(trans(0,0,.07),mul(rotZ(-.75),mul(rotY(-Math.PI/2),mdl(0,0,0,0,.72))))));D(w.sh,mul(back,mul(trans(.11,-.04,.03),mul(rotZ(.4),mdl(0,0,0,0,.85)))))}
  else if(c==="slayer"){if(arms){D(w.m,mul(arms[0],rotZ(Math.PI)));D(w.m,arms[1])}else{D(w.m,mul(s._M,trans(-.45,1.05,0)));D(w.m,mul(s._M,trans(.45,1.05,0)))}}
  else if(c==="invocateur"){D(w.m,mul(hipR,rotY(Math.PI/2)));D(w.sh,mul(hipL,rotY(Math.PI/2)))}
  else if(c==="ombre"){D(w.m,mul(back,trans(0,-.32,.02)))}}finally{TOON=old}}
{const _dc2=drawChar;drawChar=function(s,x,y,z,ry,sc,walk,tint,em,sp){const r=_dc2(s,x,y,z,ry,sc,walk,tint,em,sp);if(s&&s===heroParts)drawWeapon(s,sp);return r}}
/* inventaire : arme de classe */
{const _ih=invHTML;invHTML=function(){const h=_ih(),w=P&&WPN[P.cls];if(!w)return h;return h.replace('<div class="itabs">','<div class="iweap"><i>'+w[0]+'</i><div><small>Arme de classe · '+esc(CLS[P.cls].n)+'</small><b>'+w[1]+'</b><small>'+w[2]+'</small></div></div><div class="itabs">')}}
/* ===== Effets de combat améliorés (pluie de flèches, lames, rugissement…) ===== */
let FXM={};function fxMeshGeo(k){if(FXM[k])return FXM[k];const g=new Geo();
  if(k==="arrow"){cyl(g,T({y:-.55}),.012,.012,1.0,5,"#e8dcc0");cyl(g,T({y:.45}),.035,0,.16,6,"#fff6d0");for(let i=0;i<3;i++)box(g,T({y:-.5,ry:i*2.09}),.004,.16,.07,"#f4f4ff")}
  else if(k==="sword"){box(g,T({y:-.2}),.12,1.5,.03,"#e8f0ff");box(g,T({y:-.3}),.5,.07,.09,"#d8b04a");cyl(g,T({y:-.66}),.04,.04,.36,6,"#2a2230")}
  return FXM[k]=upload(g)}
function oriY(p,d,s){let l=Math.hypot(d[0],d[1],d[2])||1;const y=[d[0]/l,d[1]/l,d[2]/l],a=Math.abs(y[1])<.95?[0,1,0]:[1,0,0];let x=[a[1]*y[2]-a[2]*y[1],a[2]*y[0]-a[0]*y[2],a[0]*y[1]-a[1]*y[0]];l=Math.hypot(...x);x=x.map(v=>v/l);
  const z=[x[1]*y[2]-x[2]*y[1],x[2]*y[0]-x[0]*y[2],x[0]*y[1]-x[1]*y[0]];return new Float32Array([x[0]*s,x[1]*s,x[2]*s,0,y[0]*s,y[1]*s,y[2]*s,0,z[0]*s,z[1]*s,z[2]*s,0,p[0],p[1],p[2],1])}
function fxMesh(f){const m=fxMeshGeo(f.mesh),d=f.dir||[f.vx,f.vy,f.vz];drawMesh(m,oriY([f.x,f.y,f.z],d,f.s*Math.min(1,f.life/f.max*3)),f.tint||ONE,f.em||.35)}
function fxKind(a,s){const n=s.n||"";if(/flèche/i.test(n))return"arrows";if(/lame céleste/i.test(n))return"blades";if(/rugissement/i.test(n))return"roar";if(/fantôme/i.test(n))return"ghost";if(/porte de l'esprit/i.test(n))return"gate";if(/^pluie/i.test(n))return"rain";return null}
async function fxRun(kind,a,targets,col){const ap=upos(a);ap[1]+=1.3;const TP=targets.map(t=>{const p=upos(t);return[p,p[1]+t.h*t.sc*.5]});
  if(kind==="arrows"){for(let i=0;i<10;i++){BT.fx.push({x:ap[0]+rf(-.2,.2),y:ap[1]+.3,z:ap[2]+rf(-.2,.2),vx:rf(-2,2),vy:26,vz:rf(-2,2),life:.4,max:.4,col,s:1.6,g:0,mesh:"arrow",em:1,tint:[1,.95,.75]});if(i%3==0)sfx.hit();await wait(.03)}
    await wait(.35);for(let r=0;r<9;r++){for(const[p]of TP){const ox=rf(-1.3,1.3),oz=rf(-1.3,1.3),h=rf(7,10),dur=h/28;BT.fx.push({x:p[0]+ox+1.2,y:p[1]+h,z:p[2]+oz+.6,vx:-1.2/dur,vy:-28,vz:-.6/dur,life:dur,max:dur,col,s:1.7,g:0,mesh:"arrow",em:1,tint:[1,.95,.75]});
      setTimeout(()=>{if(BT){burst([p[0]+ox,p[1]+.1,p[2]+oz],col,4,3,.06)}},dur*1000)}await wait(.05)}await wait(.4)}
  else if(kind==="blades"){for(const[p,cy]of TP){for(let i=0;i<4;i++){const ox=rf(-.8,.8),oz=rf(-.8,.8),h=8,dur=.32;BT.fx.push({x:p[0]+ox,y:p[1]+h+i*1.5,z:p[2]+oz,vx:0,vy:-h/dur,vz:0,life:dur+i*1.5/(h/dur),max:dur,col,s:1.6,g:0,mesh:"sword",dir:[0,-1,0],em:.6,tint:[1,1,1.1]})}}
    await wait(.55);for(const[p,cy]of TP)flashSphere([p[0],cy,p[2]],ELC.phys,1.4,.3)}
  else if(kind==="roar"){for(let k=0;k<26;k++){for(const[p,cy]of TP){const d=[p[0]-ap[0],cy-ap[1],p[2]-ap[2]],L=Math.hypot(...d),v=16;BT.fx.push({x:ap[0],y:ap[1]+.2,z:ap[2],vx:d[0]/L*v+rf(-1.5,1.5),vy:d[1]/L*v+rf(-1,1),vz:d[2]/L*v+rf(-1.5,1.5),life:L/v,max:L/v,col,s:rf(.18,.36),g:0})}await wait(.03)}await wait(.25)}
  else if(kind==="ghost"){const t=targets[0];for(let i=0;i<8;i++)BT.fx.push({x:ap[0]+rf(-.4,.4),y:ap[1]+rf(-1,.4),z:ap[2]+rf(-.4,.4),vx:0,vy:rf(.5,1.5),vz:0,life:.5,max:.5,col:[.5,.3,.8],s:.18,g:0});
    await lunge(a,t,.18);for(const[p,cy]of TP)for(let i=0;i<18;i++){const an=-1.2+i*.14;BT.fx.push({x:p[0]+Math.cos(an)*.9,y:cy+Math.sin(an*1.3)*.6,z:p[2]+Math.sin(an)*.9,vx:0,vy:0,vz:0,life:.35,max:.35,col:[.85,.7,1],s:.09,g:0})}await wait(.25);back(a,.25)}
  else if(kind==="gate"){for(const[p,cy]of TP)for(let i=0;i<24;i++){const an=i/24*6.283;BT.fx.push({x:p[0]+Math.cos(an)*1.2,y:p[1]+4,z:p[2]+Math.sin(an)*1.2,vx:0,vy:-1,vz:0,life:.9,max:.9,col:[1,.85,.4],s:.13,g:0})}
    await wait(.6);for(const[p,cy]of TP)for(let i=0;i<14;i++)BT.fx.push({x:p[0]+rf(-.3,.3),y:p[1]+3.5,z:p[2]+rf(-.3,.3),vx:0,vy:-14,vz:0,life:.25,max:.25,col:[1,.95,.7],s:.3,g:0});await wait(.3)}
  else if(kind==="rain"){for(let r=0;r<10;r++){for(const[p]of TP){const ox=rf(-1.2,1.2),oz=rf(-1.2,1.2);BT.fx.push({x:p[0]+ox,y:p[1]+8,z:p[2]+oz,vx:0,vy:-24,vz:0,life:8/24,max:8/24,col,s:.2,g:0});setTimeout(()=>{if(BT)burst([p[0]+ox,p[1]+.1,p[2]+oz],col,3,3,.07)},330)}await wait(.05)}await wait(.4)}}
{const _as=actSpell;actSpell=async function(a,s,targets){const kind=fxKind(a,s);if(!kind||s.heal||s.tg==="revive"||s.tg==="buff"||s.tg==="haste")return _as(a,s,targets);
  BT.focus=a;a.mp-=s.mp;rParty();banner(s.n,"spell");sfx.spell();const col=ELC[s.el]||ELC.phys;await fxRun(kind,a,targets,kind==="arrows"||kind==="blades"?[1,.92,.6]:col);
  let weak=false;targets.forEach(t=>{if(t.hp<=0)return;const tp=upos(t);tp[1]+=t.h*t.sc*.5;const wk=isWeak(t,s.el);if(wk)weak=true;const d=Math.max(1,Math.round((a.mag*s.pw*rf(.9,1.1)-t.def*.3)*(wk?1.5:1)));burst(tp,col,14,5,.12);damage(t,d,wk?"weak":"")});
  BT.camShake=.4;sfx.hit();if(weak)banner("Point faible !","gold");await wait(.55);afterAct(a,1.1)}}
/* attaque normale de l'archer : une vraie flèche */
{const _aa=actAttack;actAttack=async function(a,t){if(!(a.id==="hero"&&P.cls==="archer"))return _aa(a,t);BT.focus=a;banner(a.n+" tire une flèche");const ap=upos(a);ap[1]+=1.3;const tp=upos(t);tp[1]+=t.h*t.sc*.5;
  const d=[tp[0]-ap[0],tp[1]-ap[1],tp[2]-ap[2]],L=Math.hypot(...d),dur=L/30;BT.fx.push({x:ap[0],y:ap[1],z:ap[2],vx:d[0]/dur,vy:d[1]/dur,vz:d[2]/dur,life:dur,max:dur,col:ELC.phys,s:1.5,g:0,mesh:"arrow",em:.8});sfx.hit();await wait(dur);
  const crit=Math.random()<.12,dm=Math.round(dmgCalc(a.atk,t.def,1)*(crit?1.6:1));burst(tp,ELC.phys,10,4,.09);damage(t,dm,crit?"crit":"");if(crit)banner("Coup critique !","gold");await wait(.3);afterAct(a,1)}}
