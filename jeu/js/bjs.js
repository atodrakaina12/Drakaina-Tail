/* =====================================================================
   bjs.js : rendu du monde avec Babylon.js
   - Babylon dessine le monde : terrain, villes, maisons, arbres, eau, ciel,
     avec ombres en cascade, matériaux PBR, brouillard, occlusion ambiante,
     lueur (bloom), anticrénelage et traitement d'image (tone mapping).
   - Les personnages, monstres et effets gardent leur rendu actuel (modèles VRoid
     compris) : ils sont dessinés à l'intérieur de l'image Babylon, avant les
     effets de post-traitement, avec le même tampon de profondeur.
   - Réglages › Graphismes › Moteur graphique permet de revenir au moteur classique.
   ===================================================================== */
const BJ={on:false,E:null,S:null,gl:null,cam:null,sun:null,hemi:null,csm:null,pipe:null,ssao:null,mat:null,wat:null,sky:null,skyMat:null,
  stat:new Map(),statRef:null,statQ:[],banks:new Map(),vegRef:null,dyn:new Map(),dirty:new Set(),water:null,waterRef:null,proto:{},prox:[],
  Vm:null,Pm:null,frame:null,t:0,night:0,dpr:0,err:null};
const bjsWanted=()=>{try{return typeof BABYLON!=="undefined"&&OPT.engine!=="classic"&&!/[?&]classic\b/.test(location.search)}catch(e){return false}};
const bjLin=c=>c<=.04045?c/12.92:Math.pow((c+.055)/1.055,2.4);
const bjL3=a=>new BABYLON.Color3(bjLin(a[0]),bjLin(a[1]),bjLin(a[2]));

/* ---------- 1. démarrage : Babylon crée le contexte WebGL2, notre moteur le partage ---------- */
function bjsInit(cv){
  const E=new BABYLON.Engine(cv,true,{stencil:true,preserveDrawingBuffer:false,powerPreference:"high-performance",doNotHandleContextLost:true,adaptToDeviceRatio:false},false);
  BJ.E=E;BJ.gl=E._gl;if(E.webGLVersion<2)return false;
  const S=new BABYLON.Scene(E);BJ.S=S;S.useRightHandedSystem=true;S.skipPointerMovePicking=true;S.skipFrustumClipping=false;S.autoClear=true;
  S.setRenderingAutoClearDepthStencil(1,false,false,false);
  const cam=new BABYLON.FreeCamera("dtCam",new BABYLON.Vector3(0,10,0),S);cam.minZ=.3;cam.maxZ=600;cam.fov=1;BJ.cam=cam;S.activeCamera=cam;
  BJ.Vm=BABYLON.Matrix.Identity();BJ.Pm=BABYLON.Matrix.Identity();
  cam.getViewMatrix=function(){return BJ.Vm};cam.getProjectionMatrix=function(){return BJ.Pm};
  const sun=new BABYLON.DirectionalLight("dtSun",new BABYLON.Vector3(-.3,-1,-.2),S);sun.position=new BABYLON.Vector3(0,200,0);BJ.sun=sun;
  const hemi=new BABYLON.HemisphericLight("dtSky",new BABYLON.Vector3(0,1,0),S);hemi.specular=BABYLON.Color3.Black();BJ.hemi=hemi;
  S.fogMode=BABYLON.Scene.FOGMODE_LINEAR;
  bjMaterials();bjSky();
  try{bjShadows()}catch(e){console.warn("ombres Babylon",e)}
  try{bjPipeline()}catch(e){console.warn("post-traitement Babylon",e)}
  // personnages et effets : dessinés par notre moteur au milieu de l'image Babylon
  S.onAfterRenderingGroupObservable.add(info=>{if(info.renderingGroupId===1)bjActors()});
  BJ.on=true;return true}

/* ---------- 2. matériaux : PBR + vent dans les feuilles + détails procéduraux (pavés, pierre, tuiles…) ---------- */
const BJ_FN=`
float dtH2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
vec2 dtH22(vec2 p){return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);}
float dtVnz(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(dtH2(i),dtH2(i+vec2(1.,0.)),f.x),mix(dtH2(i+vec2(0.,1.)),dtH2(i+vec2(1.,1.)),f.x),f.y);}
vec2 dtCell(vec2 p){vec2 i=floor(p),f=fract(p);float d1=8.,d2=8.,id=0.;
 for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 g=vec2(float(x),float(y)),r=g+dtH22(i+g)*.76+.12-f;float d=dot(r,r);if(d<d1){d2=d1;d1=d;id=dtH2(i+g);}else if(d<d2)d2=d;}
 return vec2(sqrt(d2)-sqrt(d1),id);}`;
const BJ_ALBEDO=`
#ifdef DTPLUG
{vec3 vw=vPositionW;vec3 N=normalize(vNormalW);if(dot(N,vEyePosition.xyz-vw)<0.)N=-N;float dc=distance(vw,vEyePosition.xyz);vec3 base=pow(max(surfaceAlbedo,vec3(0.)),vec3(1./2.2));
 float mx=max(base.r,max(base.g,base.b)),sat=mx-min(base.r,min(base.g,base.b)),lum=dot(base,vec3(.3,.59,.11));
 bool leaf=vDtSway>.18&&vDtSway<.95&&base.g>=base.r;
 if(leaf&&dc<160.){vec3 lp=vw*2.2;float n1=dtVnz(lp.xz+lp.y*1.3),n2=dtVnz(lp.xy*2.1+lp.z*.7),n3=dtVnz(lp.zy*4.3+lp.x);float lv=n1*.5+n2*.3+n3*.2;base*=.72+.5*lv;base*=mix(1.,.7,smoothstep(.62,.4,n2*.6+n3*.4)*.6);base=mix(base,base*vec3(1.14,1.1,.76),smoothstep(.62,.85,n1)*.4);}
 if(!leaf&&dc<150.){float fade=1.-smoothstep(90.,150.,dc);vec3 b0=base;
  if(N.y>.86&&sat<.13&&lum>.28){vec2 c=dtCell(vw.xz*2.7);float m=smoothstep(.0,.16,c.x),dm=smoothstep(.0,.32,c.x);base*=.86*mix(.68,1.,m)*(.8+.32*c.y)*mix(.88,1.06,dm);base*=mix(vec3(.94,.96,1.02),vec3(1.08,.99,.86),dtH2(vec2(c.y*91.,3.)));base*=.9+.16*dtVnz(vw.xz*9.);base*=mix(1.,.86,smoothstep(.55,.85,dtVnz(vw.xz*.35)));}
  else if(N.y>.86&&base.r>=base.g&&base.g>=base.b&&sat>=.13&&sat<.4&&lum>.32){float n1=dtVnz(vw.xz*.6),n2=dtVnz(vw.xz*3.2),n3=dtVnz(vw.xz*14.);vec2 c=dtCell(vw.xz*5.);base*=.82+.16*n1+.1*n2;base*=mix(1.,.78+.3*c.y,smoothstep(.12,.03,c.x)*.6);base*=.94+.08*n3;base=mix(base,base*vec3(.9,.92,.95),smoothstep(.55,.8,n1)*.4);}
  else if(abs(N.y)<.3){vec2 tg=normalize(vec2(-N.z,N.x)+vec2(1e-4));float u=dot(vw.xz,tg);
   if(sat<.16&&lum>.16&&lum<.56){float row=vw.y*2.4,ri=floor(row);vec2 c=dtCell(vec2(u*1.45+ri*.37,row*1.05));float m=smoothstep(.02,.1,c.x);base*=mix(.6,1.,m)*(.84+.3*c.y)*(.93+.1*dtVnz(vec2(u,vw.y)*6.));}
   else if(lum>=.56&&sat<.3){base*=.94+.08*dtVnz(vec2(u,vw.y)*3.)+.05*dtVnz(vec2(u*11.,vw.y*11.));base*=mix(1.,.9,smoothstep(.6,.95,dtVnz(vec2(u*.6,vw.y*3.5))));}
   else if(base.r>base.g&&base.g>=base.b&&sat>.15&&lum<.5){float pl=fract(u*1.6);base*=(.85+.15*dtVnz(vec2(u*1.4,vw.y*13.)))*mix(.78,1.,smoothstep(0.,.06,pl)*smoothstep(1.,.94,pl))*(.92+.14*dtH2(vec2(floor(u*1.6),3.)));}}
  else if(N.y>.28&&N.y<=.86){vec2 hd=normalize(N.xz+vec2(1e-4));float al=dot(vw.xz,vec2(-hd.y,hd.x)),rr=vw.y*4.4,ro=floor(rr),fx=fract(al*2.4+ro*.5),fy=fract(rr);
   float ed=smoothstep(0.,.1,fx)*smoothstep(1.,.9,fx);base*=mix(.7,1.06,smoothstep(.02,.8,fy))*mix(.8,1.,ed)*(.88+.2*dtH2(vec2(floor(al*2.4+ro*.5),ro)));base*=.95+.1*dtVnz(vw.xz*.8);}
  base=mix(b0,base,fade);}
 if(N.y>.45&&!leaf){float tn=dtVnz(vw.xz*.22)*.42+dtVnz(vw.xz*1.3)*.24+dtVnz(vw.xz*5.)*.16+dtVnz(vec2(vw.x*19.,vw.z*7.))*.18;float k=smoothstep(.45,.8,N.y)*(1.-smoothstep(100.,170.,dc));float gr=step(base.r,base.g)*step(base.b,base.g);
  base*=mix(1.,.74+.5*tn,k*gr+k*.35*(1.-gr));base=mix(base,base*vec3(.72,.86,.62),gr*.8);base=mix(base,vec3(dot(base,vec3(.3,.59,.11)))*vec3(.92,1.08,.74),gr*.34);base=mix(base,base*vec3(1.1,1.04,.72),gr*k*smoothstep(.6,.85,tn)*.55);base=mix(base,base*vec3(.78,.92,.82),gr*smoothstep(.55,.2,dtVnz(vw.xz*.045))*.7);}
 surfaceAlbedo=pow(max(base,vec3(0.)),vec3(2.2));}
#endif`;
function bjMaterials(){const S=BJ.S;
  class DTPlug extends BABYLON.MaterialPluginBase{
    constructor(m){super(m,"DTPlug",200,{DTPLUG:false});this._enable(true)}
    prepareDefines(d){d.DTPLUG=true}
    getClassName(){return"DTPlug"}
    getAttributes(a){a.push("dtSway")}
    getUniforms(){return{ubo:[{name:"dtTm",size:1,type:"float"},{name:"dtHole",size:3,type:"vec3"},{name:"dtNight",size:1,type:"float"}],
      vertex:"#ifdef DTPLUG\nuniform float dtTm;uniform vec3 dtHole;uniform float dtNight;\n#endif",fragment:"#ifdef DTPLUG\nuniform float dtTm;uniform vec3 dtHole;uniform float dtNight;\n#endif"}}
    bindForSubMesh(u){u.updateFloat("dtTm",BJ.t);u.updateFloat3("dtHole",HOLE[0],HOLE[1],HOLE[2]);u.updateFloat("dtNight",BJ.night)}
    getCustomCode(type){
      if(type==="vertex")return{CUSTOM_VERTEX_DEFINITIONS:"#ifdef DTPLUG\nattribute float dtSway;varying float vDtSway;\n#endif",
        CUSTOM_VERTEX_UPDATE_WORLDPOS:`#ifdef DTPLUG
vDtSway=dtSway;{float sw=max(dtSway,0.);if(sw>0.){vec3 wp=worldPos.xyz;float gu=.55+.45*sin(dtTm*.31+wp.x*.012+wp.z*.009);float s2=sw*gu;
 worldPos.x+=(sin(dtTm*1.05+wp.x*.13+wp.z*.09)*.13+sin(dtTm*3.7+wp.x*1.9+wp.y*1.3)*.022)*s2;worldPos.z+=(cos(dtTm*.83+wp.z*.11+wp.x*.05)*.08+cos(dtTm*4.3+wp.z*2.1+wp.y*1.7)*.02)*s2;worldPos.y+=sin(dtTm*3.1+wp.x*2.3+wp.z*1.7)*.012*s2;}}
#ifdef THIN_INSTANCES
if(dtHole.z>0.){vec3 io=finalWorld[3].xyz;if(distance(io.xz,dtHole.xy)<dtHole.z)worldPos.y-=800.;}
#endif
#endif`};
      return{CUSTOM_FRAGMENT_DEFINITIONS:"#ifdef DTPLUG\nvarying float vDtSway;"+BJ_FN+"\n#endif",CUSTOM_FRAGMENT_UPDATE_ALBEDO:BJ_ALBEDO,CUSTOM_FRAGMENT_BEFORE_LIGHTS:"#ifdef DTPLUG\nif(dot(normalW,viewDirectionW)<0.)normalW=-normalW;\n#endif",
        CUSTOM_FRAGMENT_BEFORE_FINALCOLORCOMPOSITION:"#ifdef DTPLUG\nif(vDtSway<0.)finalEmissive+=surfaceAlbedo*(-vDtSway)*dtNight*2.2;\n#endif"}}}
  BJ.Plug=DTPlug;
  const mk=(nm,r)=>{const m=new BABYLON.PBRMaterial(nm,S);m.metallic=0;m.roughness=r;m.albedoColor=BABYLON.Color3.White();m.backFaceCulling=false;m.twoSidedLighting=false;m.environmentIntensity=0;m.directIntensity=1;m.specularIntensity=.6;new DTPlug(m);return m};
  BJ.mat=mk("dtMonde",.9);
  // eau : notre shader (rides, turquoise, reflets du ciel, écume) adapté à Babylon
  BJ.wat=new BABYLON.ShaderMaterial("dtEau",S,{vertexSource:`precision highp float;attribute vec3 position;attribute vec4 color;uniform mat4 world;uniform mat4 viewProjection;uniform float tm;varying vec3 vW;varying vec3 vC;
void main(){vec4 wp=world*vec4(position,1.);float a=tm*1.1;wp.y+=sin(wp.x*.16+a)*.14+cos(wp.z*.13+a*1.3)*.12;vW=wp.xyz;vC=color.rgb;gl_Position=viewProjection*wp;}`,
    fragmentSource:`precision highp float;varying vec3 vW;varying vec3 vC;uniform float tm;uniform vec3 cam;uniform vec3 sun;uniform vec3 sunC;uniform vec3 amb;uniform vec3 fogC;uniform vec2 fogR;`+BJ_FN+`
void main(){vec3 V=normalize(cam-vW);vec2 q=vW.xz*.32;float t=tm;float n1=dtVnz(q+vec2(t*.33,t*.19)),n2=dtVnz(q*2.4-vec2(t*.27,t*.41)),n3=dtVnz(q*6.1+vec2(t*.6,-t*.45));
 vec3 Nw=normalize(vec3((n1-.5)*.3+(n2-.5)*.22+(n3-.5)*.1,1.,(n2-.5)*.3+(dtVnz(q.yx*1.7+t*.29)-.5)*.24));float nv=max(dot(Nw,V),0.);float fr=.06+.94*pow(1.-nv,5.);
 vec3 wc=mix(vC,vec3(.05,.42,.46),.55);vec3 deep=wc*vec3(.45,.75,.85),sh=wc*vec3(1.25,1.18,1.05);vec3 body=mix(deep,sh,smoothstep(.2,.8,n1*.6+n2*.4))*(amb*.85+sunC*.45);
 vec3 H=normalize(V+sun);float sp=pow(max(dot(Nw,H),0.),160.)*2.2+pow(max(dot(Nw,H),0.),24.)*.12;float fo=smoothstep(.74,.86,dtVnz(vec2(q.x*5.,q.y*1.3)+vec2(t*.8,0.))*n3)*.25;
 vec3 col=mix(body,fogC*1.12,fr*.75)+sunC*sp+vec3(fo);float d=distance(vW,cam);float f=clamp((d-fogR.x)/(fogR.y-fogR.x),0.,1.);f=f*f*(3.-2.*f);col=mix(col,fogC,f*.96);
 gl_FragColor=vec4(pow(clamp(col,0.,4.),vec3(2.2)),1.);}`},
    {attributes:["position","color"],uniforms:["world","viewProjection","tm","cam","sun","sunC","amb","fogC","fogR"]});
  BJ.wat.backFaceCulling=false}

/* ---------- 3. ciel : notre ciel (nuages, soleil, étoiles) en fond de l'image ---------- */
function bjSky(){const S=BJ.S,src=FS_S.replace(/void\s+main\s*\(\s*\)/,"vec4 dtFC;void dtMain()").replace(/gl_FragColor/g,"dtFC")+"\nvoid main(){dtMain();gl_FragColor=vec4(pow(max(dtFC.rgb,vec3(0.)),vec3(2.2)),1.);}";
  const m=new BABYLON.ShaderMaterial("dtCiel",S,{vertexSource:"precision highp float;attribute vec3 position;varying vec2 v;void main(){v=position.xy;gl_Position=vec4(position.xy,.99999,1.);}",fragmentSource:src},
    {attributes:["position"],uniforms:["IVP","Cam","Top","Hor","SunD","SunC","Night","Tm","Sty"]});m.backFaceCulling=false;m.disableDepthWrite=true;BJ.skyMat=m;
  const sk=new BABYLON.Mesh("dtCielM",S),vd=new BABYLON.VertexData();vd.positions=[-1,-1,0,3,-1,0,-1,3,0];vd.indices=[0,1,2];vd.applyToMesh(sk);sk.material=m;sk.renderingGroupId=0;sk.alwaysSelectAsActiveMesh=true;sk.isPickable=false;BJ.sky=sk}

/* ---------- 4. ombres en cascade (douces, nettes près du joueur, jusqu'à 180 m) ---------- */
function bjShadows(){const q=OPT.shq===2?4096:2048,sg=new BABYLON.ShadowGenerator(q,BJ.sun);sg.usePercentageCloserFiltering=true;sg.filteringQuality=BABYLON.ShadowGenerator.QUALITY_HIGH;
  sg.bias=.0012;sg.normalBias=.025;sg.darkness=0;sg.transparencyShadow=false;const L=BJ.sun;L.autoUpdateExtends=false;L.autoCalcShadowZBounds=false;L.shadowMinZ=1;L.shadowMaxZ=460;
  L.orthoLeft=-80;L.orthoRight=80;L.orthoTop=80;L.orthoBottom=-80;BJ.csm=sg}

/* ---------- 5. post-traitement : HDR, anticrénelage, lueur, tone mapping, vignette, occlusion ambiante ---------- */
function bjPipeline(){const S=BJ.S,cam=BJ.cam;
  if(OPT.ssao!==false&&!OPT.low)try{const s=new BABYLON.SSAO2RenderingPipeline("dtAO",S,{ssaoRatio:.5,blurRatio:.5,forceGeometryBuffer:true},[cam]);s.radius=1.6;s.totalStrength=.9;s.base=.12;s.samples=12;s.maxZ=120;s.minZAspect=.4;s.expensiveBlur=false;BJ.ssao=s;BJ.aoOn=true}catch(e){console.warn("AO",e)}
  const p=new BABYLON.DefaultRenderingPipeline("dtPP",true,S,[cam]);p.samples=OPT.low?1:4;p.fxaaEnabled=!!OPT.low;
  p.bloomEnabled=OPT.bloom!==false;p.bloomThreshold=.82;p.bloomWeight=.22;p.bloomKernel=48;p.bloomScale=.5;
  p.imageProcessingEnabled=true;const ip=p.imageProcessing;ip.toneMappingEnabled=true;ip.toneMappingType=BABYLON.ImageProcessingConfiguration.TONEMAPPING_KHR_PBR_NEUTRAL;
  ip.exposure=1.08;ip.contrast=1.14;ip.vignetteEnabled=true;ip.vignetteWeight=1.4;ip.vignetteStretch=.35;ip.vignetteColor=new BABYLON.Color4(.05,.03,.02,0);ip.vignetteBlendMode=BABYLON.ImageProcessingConfiguration.VIGNETTEMODE_MULTIPLY;
  p.sharpenEnabled=true;p.sharpen.edgeAmount=.18;p.chromaticAberrationEnabled=false;BJ.pipe=p}

/* ---------- 6. géométrie : nos maillages convertis en maillages Babylon ---------- */
function bjMesh(d,name,opt){opt=opt||{};const n=d.length/10|0;if(!n)return null;const pos=new Float32Array(n*3),nor=new Float32Array(n*3),col=new Float32Array(n*4),sw=new Float32Array(n);
  const L=opt.raw?(c=>c):bjLin;
  for(let i=0,o=0;i<n;i++,o+=10){const i3=i*3,i4=i*4;pos[i3]=d[o];pos[i3+1]=d[o+1];pos[i3+2]=d[o+2];nor[i3]=d[o+3];nor[i3+1]=d[o+4];nor[i3+2]=d[o+5];col[i4]=L(d[o+6]);col[i4+1]=L(d[o+7]);col[i4+2]=L(d[o+8]);col[i4+3]=1;sw[i]=d[o+9]}
  const m=new BABYLON.Mesh(name,BJ.S);m.setVerticesData("position",pos,false);if(!opt.water){m.setVerticesData("normal",nor,false);m.setVerticesData("dtSway",sw,false,1)}m.setVerticesData("color",col,false,4);
  const idx=n>65535?new Uint32Array(n):new Uint16Array(n);for(let i=0;i<n;i++)idx[i]=i;m.setIndices(idx);
  m.material=opt.water?BJ.wat:BJ.mat;m.renderingGroupId=1;m.isPickable=false;m.alwaysSelectAsActiveMesh=true;m.receiveShadows=!opt.water;m.freezeWorldMatrix();
  if(opt.cast&&BJ.csm)BJ.csm.addShadowCaster(m,false);return m}
function bjFree(m){if(m&&m.d)m.d=null}
// gabarit d'un type d'objet (arbre, maison…) pour les instances
function bjProto(t,m){if(BJ.proto[t]!==undefined)return BJ.proto[t];if(!m||!m.d){return null}const p=bjMesh(m.d,"gab_"+t);if(p){p.setEnabled(false);p.unfreezeWorldMatrix()}BJ.proto[t]=p;return p}
const BJ_BLK=480;
function bjMats(arrs){let n=0;for(const a of arrs)n+=a.length/5|0;const M=new Float32Array(n*16);let k=0;
  for(const a of arrs)for(let i=0;i+4<a.length;i+=5){const x=a[i],y=a[i+1],z=a[i+2],s=a[i+3],r=a[i+4],c=Math.cos(r),sn=Math.sin(r),o=k*16;
    M[o]=c*s;M[o+1]=0;M[o+2]=-sn*s;M[o+3]=0;M[o+4]=0;M[o+5]=s;M[o+6]=0;M[o+7]=0;M[o+8]=sn*s;M[o+9]=0;M[o+10]=c*s;M[o+11]=0;M[o+12]=x;M[o+13]=y;M[o+14]=z;M[o+15]=1;k++}
  return{M,n:k}}
// un type d'objet (arbre, maison, lanterne…) = 1 maillage avec toutes ses instances proches (instances fines)
// + 1 copie invisible avec les instances à moins de 90 m qui projette les ombres
const bjKind=t=>t[0]==="H"?"house":t[0]==="P"?"prop":SMALL(t)?"small":t.startsWith("rock")?"rock":t.startsWith("bush")?"bush":"tree";
function bjType(t,m){let T=BJ.banks.get(t);if(T)return T;const d=m&&m.d;if(!d){BJ.banks.set(t,null);return null}const kind=bjKind(t);
  const main=bjMesh(d,"type_"+t);main.unfreezeWorldMatrix();main.alwaysSelectAsActiveMesh=true;main.thinInstanceCount=0;
  let cast=null;if(BJ.csm&&kind!=="small"&&kind!=="bush"){cast=bjMesh(d,"ombre_"+t);cast.unfreezeWorldMatrix();cast.material=BJ.proxMatW||(BJ.proxMatW=(()=>{const q=new BABYLON.StandardMaterial("dtOmbreObj",BJ.S);q.disableColorWrite=true;q.disableDepthWrite=true;q.backFaceCulling=false;return q})());cast.receiveShadows=false;cast.alwaysSelectAsActiveMesh=true;BJ.csm.addShadowCaster(cast,false)}
  T={t,m,kind,main,cast,n:0};BJ.banks.set(t,T);return T}
function bjSet(mesh,M,n){if(!mesh)return;if(!n){mesh.thinInstanceCount=0;if(mesh.isEnabled())mesh.setEnabled(false);return}if(!mesh.isEnabled())mesh.setEnabled(true);
  if(mesh._dtCap&&mesh._dtCap>=n){mesh._dtBuf.set(M.subarray(0,n*16));mesh.thinInstanceBufferUpdated("matrix");mesh.thinInstanceCount=n}
  else{const cap=Math.ceil(n*1.3)+4,B=new Float32Array(cap*16);B.set(M.subarray(0,n*16));mesh._dtBuf=B;mesh._dtCap=cap;mesh.thinInstanceSetBuffer("matrix",B,16,false);mesh.thinInstanceCount=n}
  mesh.thinInstanceRefreshBoundingInfo(false)}
const BJ_TMP={M:new Float32Array(16*4096),C:new Float32Array(16*1024)};
function bjRefreshInst(px,pz,far){const lim={small:OPT.low?70:130,prop:Math.min(far,240),house:far+120,tree:far+80,rock:far+60,bush:far*.8+40};
  // rassemble les instances par type : végétation fixe (VEG) + végétation des morceaux de terrain chargés
  const src=new Map(),add=(t,m,ch,arr)=>{let e=src.get(t);if(!e){e={m,list:[]};src.set(t,e)}e.list.push([ch,arr])};
  for(const v of VEG)for(const ch of v.chunks)if(ch.arr)add(v.t,v.m,ch,ch.arr);
  for(const ch of TCH.values())for(const v of ch.veg)if(v.arr)add(v.t,v.m,ch,v.arr);
  const seen=new Set();
  for(const[t,e]of src){const T=bjType(t,e.m);if(!T)continue;seen.add(t);const L=lim[T.kind],L2=L*L,C2=90*90;let n=0,c=0,M=BJ_TMP.M,Cm=BJ_TMP.C;
    for(const[ch,a]of e.list){const cx=ch.x-px,cz=ch.z-pz;if(Math.hypot(cx,cz)>L+130)continue;
      for(let i=0;i+4<a.length;i+=5){const x=a[i],z=a[i+2],dx=x-px,dz=z-pz,d2=dx*dx+dz*dz;if(d2>L2)continue;const y=a[i+1],s=a[i+3],r=a[i+4],co=Math.cos(r)*s,sn=Math.sin(r)*s;
        if((n+1)*16>M.length){const N=new Float32Array(M.length*2);N.set(M);M=BJ_TMP.M=N}let o=n*16;M[o]=co;M[o+1]=0;M[o+2]=-sn;M[o+3]=0;M[o+4]=0;M[o+5]=s;M[o+6]=0;M[o+7]=0;M[o+8]=sn;M[o+9]=0;M[o+10]=co;M[o+11]=0;M[o+12]=x;M[o+13]=y;M[o+14]=z;M[o+15]=1;n++;
        if(T.cast&&d2<C2){if((c+1)*16>Cm.length){const N=new Float32Array(Cm.length*2);N.set(Cm);Cm=BJ_TMP.C=N}Cm.set(M.subarray(o,o+16),c*16);c++}}}
    bjSet(T.main,M,n);bjSet(T.cast,Cm,c);T.n=n}
  for(const[t,T]of BJ.banks)if(T&&!seen.has(t)){bjSet(T.main,null,0);bjSet(T.cast,null,0)}}
function bjDynAdd(ch){BJ.instDirty=true}
function bjDynDel(ch){BJ.instDirty=true}

/* ---------- 7. synchronisation du monde à chaque image ---------- */
function bjSyncWorld(eye,far){const S=BJ.S,tg=BJ.frame.tg,vx=tg[0]-eye[0],vz=tg[2]-eye[2],vl=Math.hypot(vx,vz)||1,ux=vx/vl,uz=vz/vl;
  // tri maison : distance + cône de vue (comme le moteur classique)
  const see=(x,z,r,lim)=>{const dx=x-eye[0],dz=z-eye[2],d=Math.hypot(dx,dz);if(d-r>lim)return false;if(d<r+70)return true;return (dx*ux+dz*uz)/d>Math.max(-.2,.42-r/d)};
  // villes et décors fixes (morceaux statiques), convertis progressivement du plus proche au plus loin
  if(BJ.statRef!==STATIC){for(const[m,bm]of BJ.stat)if(!STATIC.some(s=>s.m===m)){if(BJ.csm)BJ.csm.removeShadowCaster(bm,false);bm.dispose(false,false);BJ.stat.delete(m)}BJ.statRef=STATIC;BJ.statQ=STATIC.filter(s=>!BJ.stat.has(s.m))}
  if(BJ.statQ.length){BJ.statQ.sort((a,b)=>Math.hypot(a.x-eye[0],a.z-eye[2])-Math.hypot(b.x-eye[0],b.z-eye[2]));const t0=performance.now();
    while(BJ.statQ.length&&(performance.now()-t0<(BJ.warmN>40?10:600))){const s=BJ.statQ.shift();if(!s.m.d)continue;const bm=bjMesh(s.m.d,"st",{cast:true});bjFree(s.m);if(bm){const bb=bm.getBoundingInfo().boundingBox;bm._dx=(bb.minimumWorld.x+bb.maximumWorld.x)/2;bm._dz=(bb.minimumWorld.z+bb.maximumWorld.z)/2;bm._r=Math.hypot(bb.maximumWorld.x-bb.minimumWorld.x,bb.maximumWorld.z-bb.minimumWorld.z)/2;BJ.stat.set(s.m,bm)}}}
  for(const bm of BJ.stat.values()){const on=see(bm._dx,bm._dz,bm._r||60,far+20);if(bm._on!==on){bm._on=on;bm.setEnabled(on)}}
  // terrain
  for(const ch of TCH.values()){if(!ch.bm&&ch.m&&ch.m.d){ch.bm=bjMesh(ch.m.d,"ter");bjFree(ch.m)}if(!ch.bw&&ch.w&&ch.w.d){ch.bw=bjMesh(ch.w.d,"terEau",{water:1,raw:1});bjFree(ch.w)}
    const on=see(ch.x,ch.z,60,far+20);if(ch._on!==on){ch._on=on;if(ch.bm)ch.bm.setEnabled(on);if(ch.bw)ch.bw.setEnabled(on)}}
  // mer
  if(BJ.waterRef!==WATER){if(BJ.water)BJ.water.dispose(false,false);BJ.water=WATER&&WATER.d?bjMesh(WATER.d,"mer",{water:1,raw:1}):null;if(BJ.water)bjFree(WATER);BJ.waterRef=WATER}
  // arbres, maisons, objets : instances proches recalculées quand on bouge de 20 m (ou quand le monde change)
  const R=BJ.inst||{};if(BJ.instDirty||BJ.vegRef!==VEG||R.far!==far||Math.hypot(pl.x-(R.x||1e9),pl.z-(R.z||1e9))>20||(BT&&!R.bt)||(!BT&&R.bt)){const px=BT?BT.C[0]:pl.x,pz=BT?BT.C[1]:pl.z;
    bjRefreshInst(px,pz,far);BJ.inst={x:pl.x,z:pl.z,far,bt:!!BT};BJ.vegRef=VEG;BJ.instDirty=false}}

/* ---------- 8. ombres des personnages : silhouettes invisibles qui projettent une ombre ---------- */
function bjProxies(){if(!BJ.csm)return;const S=BJ.S;if(!BJ.proxMat){const m=new BABYLON.StandardMaterial("dtOmbrePerso",S);m.disableColorWrite=true;m.disableDepthWrite=true;m.backFaceCulling=true;BJ.proxMat=m}
  const want=[];if(typeof pl!=="undefined"&&!INSIDE){if(!BT)want.push([pl.x,pl.y+pl.jy,pl.z,1]);if(!BT&&typeof followers!=="undefined")for(const f of followers)want.push([f.x,ground(f.x,f.z),f.z,1]);
    for(const n of NPCS){if(n.portal||n.hidden||!n.parts)continue;const d=Math.hypot(n.x-pl.x,n.z-pl.z);if(d<34&&npcVisible(n))want.push([n.x,ground(n.x,n.z),n.z,n.small?.72:1])}
    if(typeof mons!=="undefined")for(const m of mons)if(m.alive&&Math.hypot(m.x-pl.x,m.z-pl.z)<34){const s=K[m.k];want.push([m.x,ground(m.x,m.z),m.z,((s&&s.sz)||1)*1.1])}}
  want.length=Math.min(want.length,28);
  while(BJ.prox.length<want.length){const c=BABYLON.MeshBuilder.CreateCapsule("dtOmbre",{radius:.3,height:1.75,tessellation:8,subdivisions:1},S);c.material=BJ.proxMat;c.renderingGroupId=1;c.isPickable=false;c.receiveShadows=false;BJ.csm.addShadowCaster(c,false);BJ.prox.push(c)}
  BJ.prox.forEach((c,i)=>{const w=want[i];if(!w){if(c.isEnabled())c.setEnabled(false);return}if(!c.isEnabled())c.setEnabled(true);c.position.set(w[0],w[1]+.87*w[3],w[2]);c.scaling.setAll(w[3])})}

/* ---------- 9. personnages et effets dessinés par notre moteur, dans l'image Babylon ---------- */
function bjActors(){const F=BJ.frame;if(!F)return;const g=gl;
  try{g.bindVertexArray(null);g.disable(g.CULL_FACE);g.frontFace(g.CCW);g.enable(g.DEPTH_TEST);g.depthFunc(g.LEQUAL);g.depthMask(true);g.disable(g.BLEND);g.disable(g.STENCIL_TEST);g.colorMask(true,true,true,true);g.disable(g.POLYGON_OFFSET_FILL);
    g.useProgram(PM.p);attribs(true);const u=PM.u,LT=F.LT;g.uniformMatrix4fv(u.VP,false,F.VP);g.uniformMatrix4fv(u.LVP,false,ID);g.uniform3fv(u.Sun,LT.L);g.uniform3fv(u.SunC,LT.sunC);g.uniform3fv(u.Amb,LT.amb);g.uniform3fv(u.Gnd,LT.gnd);
    g.uniform3fv(u.Fog,LT.hor);g.uniform3fv(u.Cam,F.eye);g.uniform2f(u.FR,F.far*.3*wxFog(),F.far*wxFog());g.uniform1f(u.Tm,F.t);g.uniform1f(u.Night,LT.night);g.uniform1f(u.ShOn,0);if(u.Sty)g.uniform1f(u.Sty,OPT.style!==false&&!INSIDE&&!(typeof STUDIO!=="undefined"&&STUDIO)?1:0);
    if(u.uLin)g.uniform1f(u.uLin,1);g.activeTexture(g.TEXTURE0);g.bindTexture(g.TEXTURE_2D,null);g.uniform1i(u.Sh,0);
    drawActors(false,F.t)}
  catch(e){if(!BJ.err){BJ.err=e;console.error("personnages",e)}}
  finally{for(let i=0;i<8;i++)g.disableVertexAttribArray(i);g.bindBuffer(g.ARRAY_BUFFER,null);BJ.E.wipeCaches(true)}}

/* ---------- 10. une image : caméra, lumière, monde, rendu Babylon, étiquettes ---------- */
function bjsRender(){if(typeof NPCB!=="undefined")NPCB=0;HOLE=BT?[BT.C[0],BT.C[1],BT.big?26:20]:[0,0,0];const cv=cvs,w=cv.clientWidth,h=cv.clientHeight;if(!w)return;
  const dpr=Math.min(OPT.low?1:1.6,window.devicePixelRatio||1)*(OPT.rs||1);if(Math.abs(BJ.dpr-dpr)>.01){BJ.dpr=dpr;BJ.E.setHardwareScalingLevel(1/dpr)}
  if(cv.width!==Math.round(w*dpr)||cv.height!==Math.round(h*dpr))BJ.E.resize();
  const t=now(),LT=lighting(),cp=Math.cos(cam.pitch),fx=Math.sin(cam.yaw),fz=-Math.cos(cam.yaw);let tg=[pl.x,pl.y+pl.jy*.6+1.9,pl.z];
  let e=[tg[0]-fx*cp*cam.dist,tg[1]+Math.sin(cam.pitch)*cam.dist,tg[2]-fz*cp*cam.dist];if(BT){const bc=bCamera(t);tg=bc.tg;e=bc.e}for(let k=.3;k<=1;k+=.1){const x=tg[0]+(e[0]-tg[0])*k,z=tg[2]+(e[2]-tg[2])*k,gh=ground(x,z)+.6;const y=tg[1]+(e[1]-tg[1])*k;if(y<gh){e[1]+=gh-y}}
  if(!BT)for(let k=.12;k<=1.001;k+=.04){const x=tg[0]+(e[0]-tg[0])*k,z=tg[2]+(e[2]-tg[2])*k;let hit=false;for(const b of bxAt(x,z))if(x>b[0]-.35&&x<b[2]+.35&&z>b[1]-.35&&z<b[3]+.35){hit=true;break}if(hit){const kk=Math.max(.08,k-.06);e=[tg[0]+(e[0]-tg[0])*kk,tg[1]+(e[1]-tg[1])*kk+.4,tg[2]+(e[2]-tg[2])*kk];break}}
  e=camHook(e,tg);if(!eye)eye=e;eye=mixv(eye,e,1-Math.exp(-FDT*(BT?3.5:(OPT.smooth||14))));
  const far=OPT.dist||(OPT.low?230:340),fov=(OPT.fov||57)*Math.PI/180,V=look(eye,tg),PR=persp(fov,w/h,.3,far+220),VP=mul(PR,V);
  RU={VP,LVP:ID,Sun:LT.L,SunC:LT.sunC,Amb:LT.amb,Gnd:LT.gnd,Fog:LT.hor,Cam:eye,FR:[far*.3*wxFog(),far*wxFog()],ShOn:0};BJ.frame={VP,eye,tg,LT,t,far,w,h};BJ.t=t;BJ.night=LT.night;
  // caméra Babylon = notre caméra
  BABYLON.Matrix.FromArrayToRef(V,0,BJ.Vm);BABYLON.Matrix.FromArrayToRef(PR,0,BJ.Pm);const C=BJ.cam;C.position.set(eye[0],eye[1],eye[2]);if(C._globalPosition)C._globalPosition.set(eye[0],eye[1],eye[2]);C.fov=fov;C.minZ=.3;C.maxZ=far+220;
  // lumière
  const S=BJ.S,sc=LT.sunC,sl=Math.max(sc[0],sc[1],sc[2],.001);BJ.sun.direction.set(-LT.L[0],-LT.L[1],-LT.L[2]);BJ.sun.diffuse=bjL3([sc[0]/sl,sc[1]/sl,sc[2]/sl]);BJ.sun.intensity=sl*3.4;BJ.sun.specular=BJ.sun.diffuse;
  {const c=BT?[BT.C[0],ground(BT.C[0],BT.C[1]),BT.C[1]]:[pl.x,pl.y,pl.z],f=[tg[0]-eye[0],tg[2]-eye[2]],fl=Math.hypot(f[0],f[1])||1,k=BT?0:22,cx=Math.round((c[0]+f[0]/fl*k)/2)*2,cz=Math.round((c[2]+f[1]/fl*k)/2)*2,cy=Math.round(c[1]);
   BJ.sun.position.set(cx+LT.L[0]*230,cy+LT.L[1]*230,cz+LT.L[2]*230)}
  BJ.hemi.diffuse=bjL3(LT.amb);BJ.hemi.groundColor=bjL3(LT.gnd);BJ.hemi.intensity=1.9;
  const fc=bjL3(LT.hor);S.fogColor=fc;S.clearColor.set(fc.r,fc.g,fc.b,1);S.fogStart=far*.3*wxFog();S.fogEnd=far*wxFog();S.fogEnabled=true;
  if(BJ.csm){const on=OPT.shadows!==false&&!OPT.low&&LT.L[1]>.06;if(BJ.sun.shadowEnabled!==on)BJ.sun.shadowEnabled=on;const R=INSIDE?30:80,L=BJ.sun;if(L.orthoRight!==R){L.orthoLeft=-R;L.orthoRight=R;L.orthoTop=R;L.orthoBottom=-R}}
  // ciel
  const m=BJ.skyMat;m.setMatrix("IVP",BABYLON.Matrix.FromArray(inv(VP)));m.setVector3("Cam",new BABYLON.Vector3(eye[0],eye[1],eye[2]));const v3=a=>new BABYLON.Vector3(a[0],a[1],a[2]);
  m.setVector3("Top",v3(LT.top));m.setVector3("Hor",v3(LT.hor));m.setVector3("SunD",v3(LT.moon?LT.L:LT.sunD));m.setVector3("SunC",v3(LT.moon?[.5,.55,.7]:LT.sunC));m.setFloat("Night",LT.night);m.setFloat("Tm",t);m.setFloat("Sty",OPT.style!==false?1:0);
  const W=BJ.wat;W.setFloat("tm",t);W.setVector3("cam",v3(eye));W.setVector3("sun",v3(LT.L));W.setVector3("sunC",v3(LT.sunC));W.setVector3("amb",v3(LT.amb));W.setVector3("fogC",v3(LT.hor));W.setVector2("fogR",new BABYLON.Vector2(far*.3*wxFog(),far*wxFog()));
  bjSyncWorld(eye,far);bjProxies();BJ.warmN=(BJ.warmN||0)+1;BJ.warm=BJ.warmN>40;
  BJ.E.beginFrame();try{S.render(false)}catch(err){if(!BJ.err){BJ.err=err;console.error("Babylon",err)}}BJ.E.endFrame();
  if(BT)bLabels(VP,w,h);
  labelEls.forEach(Lb=>{const o=Lb.n||Lb.s;if(Lb.n&&!npcVisible(Lb.n)){Lb.el.style.display="none";return}const x=o.x,z=o.z,y=Lb.n?ground(x,z)+(Lb.n.portal?6.4:2.5):o.y,d=Math.hypot(x-pl.x,z-pl.z),mk=Lb.n?mark(Lb.n):"",max=Lb.n?(mk?60:16):Lb.s.small?22:130;
    if(d>max||busy()){Lb.el.style.display="none";return}const c=[VP[0]*x+VP[4]*y+VP[8]*z+VP[12],VP[1]*x+VP[5]*y+VP[9]*z+VP[13],VP[3]*x+VP[7]*y+VP[11]*z+VP[15]];
    if(c[2]<=.1){Lb.el.style.display="none";return}Lb.el.style.display="block";Lb.el.style.left=((c[0]/c[2])*.5+.5)*w+"px";Lb.el.style.top=(1-((c[1]/c[2])*.5+.5))*h+"px";
    if(Lb.n){const nm=d<16&&OPT.names!==false,key=mk+nm;if(Lb.k!==key){Lb.k=key;Lb.el.innerHTML=(mk?'<i class="'+(mk==="?"?"q":mk==="i"?"s":"")+'">'+(mk==="i"?"!":mk)+"</i>":"")+(nm?esc(Lb.n.n):"")}}});
  titleLabel(VP,w,h);wxDraw();{const nm=performance.now();if(nm-(drawMinimap.t||0)>110){drawMinimap.t=nm;drawMinimap()}}const TT=OPT.tod==="cycle"?P.time:(+OPT.tod)/24,hh=Math.floor(TT*24),mm=Math.floor((TT*24-hh)*60);$("clock").textContent=(hh<10?"0":"")+hh+":"+(mm<10?"0":"")+mm}

/* ---------- 11. branchements dans notre moteur ---------- */
{const _ig=initGL;initGL=function(cv){if(bjsWanted()){let ok=false;try{ok=bjsInit(cv)}catch(e){console.error("Babylon indisponible",e);BJ.on=false}
    if(BJ.gl){const gc=cv.getContext;cv.getContext=function(){return BJ.gl};let r=false;try{r=_ig(cv)}finally{cv.getContext=gc}
      if(r&&BJ.gl instanceof WebGL2RenderingContext&&!INST){const g=BJ.gl;INST={drawArraysInstancedANGLE:(a,b,c,d)=>g.drawArraysInstanced(a,b,c,d),vertexAttribDivisorANGLE:(i,d)=>g.vertexAttribDivisor(i,d)}}
      if(!ok)BJ.on=false;return r}}
  return _ig(cv)}}
// nos shaders sortent des couleurs « écran » : en mode Babylon on les repasse en linéaire pour le post-traitement
{const _mk=mkProg;mkProg=function(vs,fs,at){if(BJ.on&&!/16581375/.test(fs)&&/void\s+main\s*\(\s*\)/.test(fs)){fs=fs.replace(/void\s+main\s*\(\s*\)/,"void dtMain()")+"\nuniform float uLin;void main(){dtMain();if(uLin>.5)gl_FragColor.rgb=pow(max(gl_FragColor.rgb,vec3(0.)),vec3(2.2));}"}
  const p=_mk(vs,fs,at);if(p&&BJ.on){const l=gl.getUniformLocation(p.p,"uLin");if(l){gl.useProgram(p.p);gl.uniform1f(l,1);p.u=p.u||{};p.u.uLin=l}}return p}}
// les maillages gardent leurs données ; le tampon WebGL n'est créé que s'ils sont dessinés par notre moteur
{const _up=upload;upload=function(g){if(!BJ.on)return _up(g);if(!g.d.length)return null;const m={b:null,n:g.d.length/10,d:new Float32Array(g.d)};g.d=null;return m}}
{const _bm=bindMesh;bindMesh=function(m,full){if(!m.b&&BJ.on){m.b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,m.b);gl.bufferData(gl.ARRAY_BUFFER,m.d||new Float32Array(0),gl.STATIC_DRAW)}return _bm(m,full)}}
{const _gc=genChunk;genChunk=function(i,j){const ch=_gc(i,j);if(BJ.on&&ch)try{bjDynAdd(ch)}catch(e){console.warn(e)}return ch}}
{const _dc=dropChunk;dropChunk=function(ch){if(BJ.on&&ch){try{if(ch.bm)ch.bm.dispose(false,false);if(ch.bw)ch.bw.dispose(false,false);bjDynDel(ch)}catch(e){}}return _dc(ch)}}
{const _rd=render;render=function(){if(BJ.on)return bjsRender();return _rd()}}
// réglages : changer de moteur redémarre le jeu, lueur et occlusion ambiante s'appliquent tout de suite
document.addEventListener("change",e=>{const t=e.target;if(!t||!t.dataset)return;if(t.id==="sEng"){try{OPT.engine=t.value;saveOpt();save()}catch(x){}toast("Le jeu redémarre avec le nouveau moteur…","gold");setTimeout(()=>location.reload(),900)}},true);
setInterval(()=>{if(!BJ.on)return;if(BJ.pipe){const b=OPT.bloom!==false;if(BJ.pipe.bloomEnabled!==b)BJ.pipe.bloomEnabled=b}
  if(BJ.ssao){const a=OPT.ssao!==false&&!OPT.low,M=BJ.S.postProcessRenderPipelineManager;if(BJ.aoOn!==a){BJ.aoOn=a;if(a)M.attachCamerasToRenderPipeline("dtAO",BJ.cam);else M.detachCamerasFromRenderPipeline("dtAO",BJ.cam)}}},800);
