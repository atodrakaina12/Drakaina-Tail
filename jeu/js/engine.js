/* ===== Moteur 3D WebGL (fait maison, sans dépendance) ===== */
let seed=7;const srand=()=>{seed=(seed*16807)%2147483647;return(seed-1)/2147483646};
const jit=(c,a)=>{const k=1+((srand()-.5)*(a||.1));return[c[0]*k,c[1]*k,c[2]*k]};
const T=o=>Object.assign({x:0,y:0,z:0,ry:0,rx:0,rz:0,sx:1,sy:1,sz:1,w:0},o||{});
function ap(t,p){let x=p[0]*t.sx,y=p[1]*t.sy,z=p[2]*t.sz,c,s;
  if(t.rz){c=Math.cos(t.rz);s=Math.sin(t.rz);[x,y]=[x*c-y*s,x*s+y*c]}
  if(t.rx){c=Math.cos(t.rx);s=Math.sin(t.rx);[y,z]=[y*c-z*s,y*s+z*c]}
  if(t.ry){c=Math.cos(t.ry);s=Math.sin(t.ry);[x,z]=[x*c+z*s,-x*s+z*c]}
  return[x+t.x,y+t.y,z+t.z]}
class Geo{constructor(){this.d=[]}
  tri(a,b,c,col,w){w=w||0;const u0=b[0]-a[0],u1=b[1]-a[1],u2=b[2]-a[2],v0=c[0]-a[0],v1=c[1]-a[1],v2=c[2]-a[2];let n0=u1*v2-u2*v1,n1=u2*v0-u0*v2,n2=u0*v1-u1*v0;const l=Math.hypot(n0,n1,n2)||1;n0/=l;n1/=l;n2/=l;
    const d=this.d;d.push(a[0],a[1],a[2],n0,n1,n2,col[0],col[1],col[2],w,b[0],b[1],b[2],n0,n1,n2,col[0],col[1],col[2],w,c[0],c[1],c[2],n0,n1,n2,col[0],col[1],col[2],w)}
  quad(a,b,c,d,col,w){this.tri(a,b,c,col,w);this.tri(a,c,d,col,w)}
  vtx(p,n,c,w){this.d.push(p[0],p[1],p[2],n[0],n[1],n[2],c[0],c[1],c[2],w||0)}}
const C=c=>typeof c==="string"?hex(c):c;
function box(g,t,w,h,d,col){const X=w/2,Z=d/2,P=(x,y,z)=>ap(t,[x,y,z]),c=C(col);
  const v=[P(-X,0,-Z),P(X,0,-Z),P(X,0,Z),P(-X,0,Z),P(-X,h,-Z),P(X,h,-Z),P(X,h,Z),P(-X,h,Z)];
  [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]].forEach((q,i)=>g.quad(v[q[0]],v[q[1]],v[q[2]],v[q[3]],i===1?c:jit(c,.1),t.w))}
function cyl(g,t,rb,rt,h,seg,col,cap){const P=(x,y,z)=>ap(t,[x,y,z]),c=C(col);
  for(let i=0;i<seg;i++){const a0=i/seg*6.2832,a1=(i+1)/seg*6.2832,b0=P(Math.cos(a0)*rb,0,Math.sin(a0)*rb),b1=P(Math.cos(a1)*rb,0,Math.sin(a1)*rb),cc=jit(c,.12);
    if(rt>0){const t0=P(Math.cos(a0)*rt,h,Math.sin(a0)*rt),t1=P(Math.cos(a1)*rt,h,Math.sin(a1)*rt);g.quad(b0,b1,t1,t0,cc,t.w);if(cap!==0)g.tri(t0,t1,P(0,h,0),cc,t.w)}else g.tri(b0,b1,P(0,h,0),cc,t.w)}}
function sph(g,t,r,col,seg,rg){seg=seg||8;rg=rg||5;const c=C(col),P=(a,b)=>{const rr=Math.sin(b)*r;return ap(t,[Math.cos(a)*rr,Math.cos(b)*r,Math.sin(a)*rr])};
  for(let j=0;j<rg;j++)for(let i=0;i<seg;i++){const a0=i/seg*6.2832,a1=(i+1)/seg*6.2832,b0=j/rg*Math.PI,b1=(j+1)/rg*Math.PI,cc=jit(c,.12);
    const p00=P(a0,b0),p10=P(a1,b0),p01=P(a0,b1),p11=P(a1,b1);if(j===0)g.tri(p00,p11,p01,cc,t.w);else if(j===rg-1)g.tri(p00,p10,p01,cc,t.w);else g.quad(p00,p10,p11,p01,cc,t.w)}}
function roof(g,t,w,d,h,col){const X=w/2,Z=d/2,P=(x,y,z)=>ap(t,[x,y,z]),c=C(col),A=P(-X,0,-Z),B=P(X,0,-Z),Cc=P(X,0,Z),D=P(-X,0,Z),R1=P(-X,h,0),R2=P(X,h,0);
  g.quad(A,B,R2,R1,jit(c,.04));g.quad(D,Cc,R2,R1,jit(c,.14));g.tri(A,D,R1,jit(c,.2));g.tri(B,Cc,R2,jit(c,.2))}

/* matrices (ordre colonne) */
function mul(a,b){const r=new Float32Array(16);for(let i=0;i<4;i++)for(let j=0;j<4;j++){let s=0;for(let k=0;k<4;k++)s+=a[k*4+j]*b[i*4+k];r[i*4+j]=s}return r}
const ID=new Float32Array([1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1]);
const mdl=(x,y,z,ry,s)=>{const c=Math.cos(ry)*s,n=Math.sin(ry)*s;return new Float32Array([c,0,-n,0,0,s,0,0,n,0,c,0,x,y,z,1])};
const trans=(x,y,z)=>new Float32Array([1,0,0,0,0,1,0,0,0,0,1,0,x,y,z,1]);
const rotX=a=>{const c=Math.cos(a),s=Math.sin(a);return new Float32Array([1,0,0,0,0,c,s,0,0,-s,c,0,0,0,0,1])};
function persp(f,a,n,fa){const t=1/Math.tan(f/2),r=new Float32Array(16);r[0]=t/a;r[5]=t;r[10]=(fa+n)/(n-fa);r[11]=-1;r[14]=2*fa*n/(n-fa);return r}
function ortho(l,r,b,t,n,f){const o=new Float32Array(16);o[0]=2/(r-l);o[5]=2/(t-b);o[10]=-2/(f-n);o[12]=-(r+l)/(r-l);o[13]=-(t+b)/(t-b);o[14]=-(f+n)/(f-n);o[15]=1;return o}
function look(e,c){let z=[e[0]-c[0],e[1]-c[1],e[2]-c[2]];let l=Math.hypot(...z);z=z.map(v=>v/l);let x=[z[2],0,-z[0]];l=Math.hypot(...x);if(l<1e-6){x=[1,0,0];l=1}x=x.map(v=>v/l);const y=[z[1]*x[2]-z[2]*x[1],z[2]*x[0]-z[0]*x[2],z[0]*x[1]-z[1]*x[0]];
  return new Float32Array([x[0],y[0],z[0],0,x[1],y[1],z[1],0,x[2],y[2],z[2],0,-(x[0]*e[0]+x[1]*e[1]+x[2]*e[2]),-(y[0]*e[0]+y[1]*e[1]+y[2]*e[2]),-(z[0]*e[0]+z[1]*e[1]+z[2]*e[2]),1])}
function inv(m){const a=m,o=new Float32Array(16);
  const b00=a[0]*a[5]-a[1]*a[4],b01=a[0]*a[6]-a[2]*a[4],b02=a[0]*a[7]-a[3]*a[4],b03=a[1]*a[6]-a[2]*a[5],b04=a[1]*a[7]-a[3]*a[5],b05=a[2]*a[7]-a[3]*a[6],b06=a[8]*a[13]-a[9]*a[12],b07=a[8]*a[14]-a[10]*a[12],b08=a[8]*a[15]-a[11]*a[12],b09=a[9]*a[14]-a[10]*a[13],b10=a[9]*a[15]-a[11]*a[13],b11=a[10]*a[15]-a[11]*a[14];
  let d=b00*b11-b01*b10+b02*b09+b03*b08-b04*b07+b05*b06;if(!d)return ID;d=1/d;
  o[0]=(a[5]*b11-a[6]*b10+a[7]*b09)*d;o[1]=(a[2]*b10-a[1]*b11-a[3]*b09)*d;o[2]=(a[13]*b05-a[14]*b04+a[15]*b03)*d;o[3]=(a[10]*b04-a[9]*b05-a[11]*b03)*d;
  o[4]=(a[6]*b08-a[4]*b11-a[7]*b07)*d;o[5]=(a[0]*b11-a[2]*b08+a[3]*b07)*d;o[6]=(a[14]*b02-a[12]*b05-a[15]*b01)*d;o[7]=(a[8]*b05-a[10]*b02+a[11]*b01)*d;
  o[8]=(a[4]*b10-a[5]*b08+a[7]*b06)*d;o[9]=(a[1]*b08-a[0]*b10-a[3]*b06)*d;o[10]=(a[12]*b04-a[13]*b02+a[15]*b00)*d;o[11]=(a[9]*b02-a[8]*b04-a[11]*b00)*d;
  o[12]=(a[5]*b07-a[4]*b09-a[6]*b06)*d;o[13]=(a[0]*b09-a[1]*b07+a[2]*b06)*d;o[14]=(a[13]*b01-a[12]*b03-a[14]*b00)*d;o[15]=(a[8]*b03-a[9]*b01+a[10]*b00)*d;return o}

/* WebGL */
let HOLE=[0,0,0],INST=null,gl=null,PM=null,PD=null,PS=null,skyBuf=null,SH={on:false,size:2048,fb:null,tex:null};
const VS_MAIN=`attribute vec3 p;attribute vec3 n;attribute vec3 c;attribute float w;attribute vec4 ip;attribute float ir;
uniform mat4 VP;uniform mat4 M;uniform mat4 LVP;uniform float Tm;uniform float Wtr;uniform float Inst;uniform vec3 Hole;
varying vec3 vc;varying vec3 vn;varying vec3 vw;varying vec4 vs;varying float vg;
void main(){vec3 lp=p,ln=n;if(Inst>.5){float cs=cos(ir),sn=sin(ir);lp=vec3(cs*p.x+sn*p.z,p.y,-sn*p.x+cs*p.z)*ip.w+ip.xyz;ln=vec3(cs*n.x+sn*n.z,n.y,-sn*n.x+cs*n.z);if(Hole.z>0.&&distance(ip.xz,Hole.xy)<Hole.z)lp=vec3(ip.x,-500.,ip.z);}
 vec4 wp=M*vec4(lp,1.);float sw=max(w,0.);
 if(sw>0.){wp.x+=sin(Tm*1.7+wp.x*.31+wp.z*.23)*sw*.22;wp.z+=cos(Tm*1.3+wp.z*.27+wp.x*.11)*sw*.14;}
 vec3 N=normalize((M*vec4(ln,0.)).xyz);
 if(Wtr>.5){float a=Tm*1.1;wp.y+=sin(wp.x*.16+a)*.14+cos(wp.z*.13+a*1.3)*.12;N=normalize(vec3(-cos(wp.x*.16+a)*.03,1.,sin(wp.z*.13+a*1.3)*.022));}
 vn=N;vc=c;vw=wp.xyz;vs=LVP*wp;vg=-min(w,0.);gl_Position=VP*wp;}`;
const FS_MAIN=`precision highp float;
varying vec3 vc;varying vec3 vn;varying vec3 vw;varying vec4 vs;varying float vg;
uniform vec3 Sun;uniform vec3 SunC;uniform vec3 Amb;uniform vec3 Gnd;uniform vec3 Fog;uniform vec3 Cam;uniform vec3 Tint;uniform vec2 FR;
uniform float Em;uniform float Wtr;uniform float Toon;uniform float Sty;uniform float ShOn;uniform float Night;uniform float Tm;uniform sampler2D Sh;
float up(vec4 c){return dot(c,vec4(1.,1./255.,1./65025.,1./16581375.));}
float h2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float vnz(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1.,0.)),f.x),mix(h2(i+vec2(0.,1.)),h2(i+vec2(1.,1.)),f.x),f.y);}
float shadow(vec3 N){vec3 s=vs.xyz/vs.w*.5+.5;if(s.x<.002||s.x>.998||s.y<.002||s.y>.998||s.z>1.)return 1.;
 float b=.0012+.0025*(1.-abs(dot(N,Sun)));float r=0.;vec2 t=vec2(1./2048.);
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){r+=step(s.z-b,up(texture2D(Sh,s.xy+vec2(float(i),float(j))*t*1.3)));}
 float e=max(max(abs(s.x-.5),abs(s.y-.5))*2.-.8,0.)*5.;return mix(r/9.,1.,clamp(e,0.,1.));}
void main(){vec3 N=normalize(vn);if(!gl_FrontFacing)N=-N;
 float d=max(dot(N,Sun),0.);float sh=ShOn>.5?shadow(N):1.;
 vec3 hemi=mix(Gnd,Amb,N.y*.5+.5);vec3 col=vc*Tint*(hemi+SunC*d*sh);
 if(Sty>.5&&Toon<.5&&Wtr<.5){vec3 base=vc;float dc=distance(vw,Cam);
  if(N.y>.45&&dc<170.){float tn=vnz(vw.xz*.22)*.42+vnz(vw.xz*1.3)*.24+vnz(vw.xz*5.)*.16+vnz(vec2(vw.x*19.,vw.z*7.))*.18;float k=smoothstep(.45,.8,N.y)*(1.-smoothstep(100.,170.,dc));float gr=step(base.r,base.g)*step(base.b,base.g);
   base*=mix(1.,.78+.44*tn,k);base=mix(base,base*vec3(1.12,1.06,.7),gr*k*smoothstep(.5,.8,tn)*.7);}
  float dl=smoothstep(.02,.32,d*sh);col=base*Tint*(hemi*mix(vec3(.98,1.02,1.22)*1.18,vec3(1.05),dl)+SunC*dl*.9);}
 vec3 V=normalize(Cam-vw);
 if(Toon>.5){float t=smoothstep(.0,.1,d*sh);float lvl=clamp(dot(hemi*.75+SunC*.55,vec3(.333)),.3,1.25);col=vc*Tint*lvl*mix(vec3(.78,.76,.9),vec3(1.04),t);
  float nv=max(dot(N,V),0.);col+=vc*Tint*pow(1.-nv,3.)*.35*t;vec3 H2=normalize(V+Sun);col+=SunC*smoothstep(.93,.96,max(dot(N,H2),0.))*.12*sh;
  col*=mix(.35,1.,smoothstep(.05,.14,nv));col+=vc*Tint*Em+vc*vg*Night*1.6;col=vec3(1.)-exp(-col*1.45);gl_FragColor=vec4(clamp(col,0.,1.),1.);return;}
 if(Wtr>.5){vec3 H=normalize(V+Sun);float sp=pow(max(dot(N,H),0.),90.)*sh;float fr=pow(1.-max(dot(N,V),0.),4.);col=mix(col,Fog*1.08,fr*.6)+SunC*sp*1.4;}
 else{vec3 H=normalize(V+Sun);col+=SunC*pow(max(dot(N,H),0.),24.)*.06*sh;}
 col+=vc*Tint*Em+vc*vg*Night*1.6;
 float dist=distance(vw,Cam);float f=clamp((dist-FR.x)/(FR.y-FR.x),0.,1.);f=f*f*(3.-2.*f);col=mix(col,Fog,f);
 col=vec3(1.)-exp(-col*1.5);float lu=dot(col,vec3(.299,.587,.114));col=clamp(mix(vec3(lu),col,Sty>.5?1.4:1.28),0.,1.);gl_FragColor=vec4(col,1.);}`;
const VS_D=`attribute vec3 p;attribute vec4 ip;attribute float ir;uniform mat4 LVP;uniform mat4 M;uniform float Inst;uniform vec3 Hole;void main(){vec3 lp=p;if(Inst>.5){float cs=cos(ir),sn=sin(ir);lp=vec3(cs*p.x+sn*p.z,p.y,-sn*p.x+cs*p.z)*ip.w+ip.xyz;if(Hole.z>0.&&distance(ip.xz,Hole.xy)<Hole.z)lp=vec3(ip.x,-500.,ip.z);}gl_Position=LVP*M*vec4(lp,1.);}`;
const FS_D=`precision highp float;void main(){vec4 e=fract(vec4(1.,255.,65025.,16581375.)*gl_FragCoord.z);e-=e.yzww*vec4(1./255.,1./255.,1./255.,0.);gl_FragColor=e;}`;
const VS_S=`attribute vec2 p;varying vec2 v;void main(){v=p;gl_Position=vec4(p,.9999,1.);}`;
const FS_S=`precision highp float;varying vec2 v;uniform mat4 IVP;uniform vec3 Cam;uniform vec3 Top;uniform vec3 Hor;uniform vec3 SunD;uniform vec3 SunC;uniform float Night;uniform float Tm;uniform float Sty;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float nz(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+vec2(1.,1.)),f.x),f.y);}
float fbm(vec2 p){float s=0.,a=.5;for(int i=0;i<5;i++){s+=a*nz(p);p*=2.03;a*=.5;}return s;}
float rdg(vec2 p){float s=0.,a=.55;for(int i=0;i<5;i++){s+=a*(1.-abs(nz(p)*2.-1.));p*=2.1;a*=.48;}return s;}
float mtn(float az,float k){vec2 q=vec2(cos(az),sin(az));return k==0.?.03+.115*pow(rdg(q*2.6+vec2(4.,1.)),1.8):.02+.07*pow(rdg(q*4.2+vec2(13.,7.)),1.7);}
void main(){vec4 a=IVP*vec4(v,1.,1.);vec3 d=normalize(a.xyz/a.w-Cam);float y=max(d.y,0.);
 vec3 c=mix(Hor,Top,pow(y,Sty>.5?.42:.55));if(d.y<0.)c=mix(Hor,Hor*.82,min(-d.y*4.,1.));
 float s=max(dot(d,SunD),0.);c+=SunC*(pow(s,900.)*5.+pow(s,10.)*.22);
 if(Sty>.5&&d.y>-.06&&d.y<.2){float az=atan(d.z,d.x),saz=atan(SunD.z,SunD.x);
  for(int L=1;L>=0;L--){float k=float(L),m=mtn(az,k);if(d.y<m){float hh=clamp(d.y/m,0.,1.),ds=mtn(az+.004,k)-mtn(az-.004,k);
    float fac=nz(vec2(az*55.,d.y*90.)),lit=.74+.26*clamp(ds*260.*sin(saz-az),-1.,1.);float sn=smoothstep(.5,.66,hh+(fac-.5)*.3-k*.15);
    vec3 rk=mix(vec3(.36,.42,.62),vec3(.5,.56,.76),fac),mc=mix(rk,vec3(.94,.96,1.),sn)*lit;mc*=1.-Night*.78;
    mc=mix(mc,Hor,(k>.5?.42:.16)+.3*(1.-hh));c=mc;}}}
 if(d.y>0.){vec2 uv=d.xz/(d.y+.12)*(Sty>.5?.5:.9)+vec2(Tm*.006,Tm*.003);float n=fbm(uv);float cl=Sty>.5?smoothstep(.41,.66,n):smoothstep(.48,.82,n);
  vec3 cc;if(Sty>.5){float n2=fbm(uv+SunD.xz*.05+vec2(.03,.02));float lt=clamp((n-n2)*4.+.75,.5,1.15);cc=mix(vec3(.6,.67,.84),vec3(1.,1.,1.),lt);cc=cc*(1.-Night*.85)+SunC*.08;}
  else cc=mix(vec3(1.,.98,.96),Hor,.2)*(1.-Night*.82)+SunC*.15;
  c=mix(c,cc,cl*smoothstep(0.,Sty>.5?.1:.2,d.y)*.95);
  if(Night>.2){float st=step(.9975,h(floor(d.xz/(d.y+.35)*260.)));c+=st*Night*(1.-cl)*vec3(.95);}}
 gl_FragColor=vec4(c,1.);}`;
function mkProg(vs,fs,attrs){const sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS)){console.error(gl.getShaderInfoLog(o));return null}return o};
  const p=gl.createProgram(),a=sh(gl.VERTEX_SHADER,vs),b=sh(gl.FRAGMENT_SHADER,fs);if(!a||!b)return null;gl.attachShader(p,a);gl.attachShader(p,b);Object.entries(attrs).forEach(([n,i])=>gl.bindAttribLocation(p,i,n));gl.linkProgram(p);
  if(!gl.getProgramParameter(p,gl.LINK_STATUS)){console.error(gl.getProgramInfoLog(p));return null}const u={};const n=gl.getProgramParameter(p,gl.ACTIVE_UNIFORMS);for(let i=0;i<n;i++){const k=gl.getActiveUniform(p,i).name;u[k]=gl.getUniformLocation(p,k)}return{p,u}}
function initGL(cv){gl=cv.getContext("webgl",{antialias:true,powerPreference:"high-performance"})||cv.getContext("experimental-webgl");if(!gl)return false;
  const hp=gl.getShaderPrecisionFormat(gl.FRAGMENT_SHADER,gl.HIGH_FLOAT);const high=hp&&hp.precision>0;
  const fix=s=>high?s:s.replace("precision highp float;","precision mediump float;");
  PM=mkProg(VS_MAIN,fix(FS_MAIN),{p:0,n:1,c:2,w:3,ip:4,ir:5});PS=mkProg(VS_S,fix(FS_S),{p:0});INST=gl.getExtension("ANGLE_instanced_arrays");if(!PM||!PS)return false;
  if(high){PD=mkProg(VS_D,FS_D,{p:0,ip:4,ir:5});if(PD){SH.tex=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,SH.tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,SH.size,SH.size,0,gl.RGBA,gl.UNSIGNED_BYTE,null);
    [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.NEAREST));[gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE));
    const rb=gl.createRenderbuffer();gl.bindRenderbuffer(gl.RENDERBUFFER,rb);gl.renderbufferStorage(gl.RENDERBUFFER,gl.DEPTH_COMPONENT16,SH.size,SH.size);
    SH.fb=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,SH.fb);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,SH.tex,0);gl.framebufferRenderbuffer(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.RENDERBUFFER,rb);
    SH.ok=gl.checkFramebufferStatus(gl.FRAMEBUFFER)===gl.FRAMEBUFFER_COMPLETE;gl.bindFramebuffer(gl.FRAMEBUFFER,null)}}
  skyBuf=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,skyBuf);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);
  gl.enable(gl.DEPTH_TEST);return true}
function upload(g){if(!g.d.length)return null;const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(g.d),gl.STATIC_DRAW);const m={b,n:g.d.length/10};g.d=null;return m}
function attribs(full){gl.enableVertexAttribArray(0);for(let i=1;i<4;i++)full?gl.enableVertexAttribArray(i):gl.disableVertexAttribArray(i)}
function bindMesh(m,full){gl.bindBuffer(gl.ARRAY_BUFFER,m.b);gl.vertexAttribPointer(0,3,gl.FLOAT,false,40,0);if(full){gl.vertexAttribPointer(1,3,gl.FLOAT,false,40,12);gl.vertexAttribPointer(2,3,gl.FLOAT,false,40,24);gl.vertexAttribPointer(3,1,gl.FLOAT,false,40,36)}}
const ONE=[1,1,1];
let TOON=0;function drawMesh(m,M,tint,em,water){if(!m)return;bindMesh(m,true);const u=PM.u;if(u.Toon)gl.uniform1f(u.Toon,TOON);gl.uniformMatrix4fv(u.M,false,M);gl.uniform3fv(u.Tint,tint||ONE);gl.uniform1f(u.Em,em||0);gl.uniform1f(u.Wtr,water?1:0);gl.drawArrays(gl.TRIANGLES,0,m.n)}
function drawDepth(m,M){if(!m)return;bindMesh(m,false);gl.uniformMatrix4fv(PD.u.M,false,M);gl.drawArrays(gl.TRIANGLES,0,m.n)}

function drawInst(m,buf,count,depth){if(!m||!count)return;const pr=depth?PD:PM;bindMesh(m,!depth);gl.bindBuffer(gl.ARRAY_BUFFER,buf);gl.enableVertexAttribArray(4);gl.enableVertexAttribArray(5);
  gl.vertexAttribPointer(4,4,gl.FLOAT,false,20,0);gl.vertexAttribPointer(5,1,gl.FLOAT,false,20,16);INST.vertexAttribDivisorANGLE(4,1);INST.vertexAttribDivisorANGLE(5,1);
  if(!depth&&pr.u.Toon)gl.uniform1f(pr.u.Toon,0);gl.uniform1f(pr.u.Inst,1);if(pr.u.Hole)gl.uniform3fv(pr.u.Hole,HOLE);gl.uniformMatrix4fv(pr.u.M,false,ID);if(!depth){gl.uniform3fv(pr.u.Tint,ONE);gl.uniform1f(pr.u.Em,0);gl.uniform1f(pr.u.Wtr,0)}
  INST.drawArraysInstancedANGLE(gl.TRIANGLES,0,m.n,count);INST.vertexAttribDivisorANGLE(4,0);INST.vertexAttribDivisorANGLE(5,0);gl.disableVertexAttribArray(4);gl.disableVertexAttribArray(5);gl.uniform1f(pr.u.Inst,0)}
let FXSPH=null;function fxSphere(){if(!FXSPH){const g=new Geo();sph(g,T(),1,"#ffffff",8,5);FXSPH=upload(g)}return FXSPH}
