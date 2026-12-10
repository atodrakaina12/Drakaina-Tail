/* =====================================================================
   terres.js : V1.0.0, relief, couleurs et régions des Terres Lointaines
   (ancien espace ; chargé avant monde.js qui agrandit tout le monde)
   ===================================================================== */
/* bruit doux */
function nlHash(i,j){let h=(i*374761393+j*668265263)|0;h=Math.imul(h^(h>>>13),1274126177);return((h^(h>>>16))>>>0)/4294967295}
function nlN(x,z){const i=Math.floor(x),j=Math.floor(z),fx=x-i,fz=z-j,u=fx*fx*(3-2*fx),v=fz*fz*(3-2*fz),a=nlHash(i,j),b=nlHash(i+1,j),c=nlHash(i,j+1),d=nlHash(i+1,j+1);return a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v}
function nlF(x,z){return(nlN(x,z)*.5+nlN(x*2.03+17,z*2.03+5)*.25+nlN(x*4.1+3,z*4.1+9)*.125)/.875}
const nlCl=(v,a,b)=>v<a?a:v>b?b:v,nlMix=(a,b,t)=>a+(b-a)*t;

/* le monde s'étend : nord, sud et ouest */
AREAS[0].x0=NLB.x0;AREAS[0].z0=NLB.z0;AREAS[0].z1=NLB.z1;
const NLCOR=ISL.find(s=>s[0]==="Île de Corail");

/* --- relief du nord (Terres de Givre) --- */
function nlNorth(x,z){const d=-1985-z;
  let h=6+6*nlF(x*.004,z*.004)+2*nlN(x*.02,z*.02);
  const mt=sst(nlCl((d-1450)/900,0,1)),rg=1-Math.abs(2*nlN(x*.0035+50,z*.0035+80)-1);
  let vf=1;if(mt>0){for(const t of NLTOWNS){if(t.nl!=="neige")continue;const dd=Math.hypot(x-t.x,z-t.z);if(dd<t.r+460)vf=Math.min(vf,sst(nlCl((dd-t.r-40)/400,0,1)))}
    const dc0=Math.hypot(x-NLCAVE.x,z-NLCAVE.z);if(dc0<500)vf=Math.min(vf,.25+.75*sst(nlCl((dc0-60)/420,0,1)));const rdd=roadD(x,z);if(rdd<170)vf=Math.min(vf,sst(nlCl((rdd-12)/155,0,1)))}
  h+=mt*vf*(22+95*Math.pow(rg,2.5)+26*nlF(x*.01,z*.01));
  const e=((x-NLLAKE.x)/NLLAKE.rx)**2+((z-NLLAKE.z)/NLLAKE.rz)**2;if(e<1.3)h=.75+(h-.75)*sst(nlCl((e-1)/.3,0,1));
  const dc=Math.hypot(x-NLCAVE.x,z-NLCAVE.z);if(dc<70)h=nlMix(34,h,sst(nlCl((dc-34)/36,0,1)));
  const c=Math.min(x-NLcoastN(z),z-NLseaN(x),2180-x);
  if(c<0)return-2-Math.min(12,-c*.12);
  return nlMix(.35,h,sst(nlCl(c/80,0,1)))}
/* --- relief du sud (Désert d'Ardéa) --- */
function nlSouth(x,z){const d=z-1985;
  let h=3+2.5*nlF(x*.003,z*.003);
  h+=5*Math.pow(Math.abs(Math.sin(x*.02+z*.007+3*nlN(x*.003,z*.003))),1.6)*(.45+.55*nlN(x*.006,z*.006))*sst(nlCl((d-120)/300,0,1));
  const dc=Math.hypot(x-NLCANYON.x,z-NLCANYON.z);
  if(dc<NLCANYON.r+220){const kz=TOWN.kharzem,dk=Math.hypot(x-kz.x,z-kz.z),m=sst(nlCl((NLCANYON.r+220-dc)/260,0,1))*sst(nlCl((dk-kz.r-30)/170,0,1))*sst(nlCl((roadD(x,z)-10)/90,0,1)),ch=Math.abs(nlN(x*.006+7,z*.006+3)-.5),carve=sst(nlCl((ch-.05)/.05,0,1)),ms=24+3*nlN(x*.02,z*.02);h=nlMix(h,ms*carve+3.2*(1-carve),m)}
  const sab=TOWN.sablor,dp=Math.hypot(x-sab.x,z-(sab.z-118));if(dp<70)h=nlMix(-2.6,h,sst(nlCl((dp-38)/32,0,1)));
  const dy=Math.hypot(x-NLPYR.x,z-NLPYR.z);if(dy<90)h=nlMix(4,h,sst(nlCl((dy-58)/32,0,1)));
  const c=Math.min(x-NLcoastS(z),NLseaS(x)-z,2180-x);
  if(c<0)return-2-Math.min(12,-c*.12);
  return nlMix(.4,h,sst(nlCl(c/80,0,1)))}
/* hauteur des nouvelles terres (null = laisser l'ancien relief) */
function nlLand(x,z){if(z<-1985)return nlNorth(x,z);if(z>1985)return nlSouth(x,z);return null}
const nlBand=z=>z<-1985?-1985-z:z>1985?z-1985:-1;

{const _hm=Hm;Hm=function(x,z){const o=_hm(x,z),d=nlBand(z);if(d<0)return o;const n=nlLand(x,z);return d>=220?n:nlMix(o,n,sst(d/220))}}
{const _ho=Ho;Ho=function(x,z){let o=_ho(x,z);
  const dv=Math.hypot(x-NLVOLC.x,z-NLVOLC.z),R=NLVOLC.R;
  if(dv<R*1.6){let hc=dv<R?3+80*Math.pow(1-dv/R,1.3):3-(dv-R)*.09;if(dv<R*.17)hc=Math.min(hc,58+(dv/(R*.17))*16);o=Math.max(o,hc)}
  const d=nlBand(z);if(d<0)return o;const n=nlLand(x,z);return d>=220?Math.max(o,n):nlMix(o,Math.max(o,n),sst(d/220))}}

/* hauteurs des nouvelles villes, une fois le relief installé */
for(const t of NLTOWNS){let s=0;for(let a=0;a<8;a++)s+=Hbase(t.x+Math.cos(a)*t.r*.6,t.z+Math.sin(a)*t.r*.6);t.h=Math.max(1.4,s/8)}

/* --- régions --- */
function nlRegion(x,z){
  const dv=Math.hypot(x-NLVOLC.x,z-NLVOLC.z);if(dv<NLVOLC.R*1.3)return"brasier";
  if(NLCOR&&Math.hypot(x-NLCOR[1],z-NLCOR[2])<NLCOR[3]*1.25)return"archipel";
  if(z<-1985){const c=Math.min(x-NLcoastN(z),z-NLseaN(x),2180-x);if(c<0)return"ocean";
    if(((x-NLLAKE.x)/NLLAKE.rx)**2+((z-NLLAKE.z)/NLLAKE.rz)**2<1.08)return"lacgele";if(c<140)return"banquise";if(-1985-z>1400)return"givremonts";return"givre"}
  if(z>1985){const c=Math.min(x-NLcoastS(z),NLseaS(x)-z,2180-x);if(c<0)return"ocean";
    if(Math.hypot(x-NLCANYON.x,z-NLCANYON.z)<NLCANYON.r)return"canyon";if(c<150)return"cotesable";return"desert"}
  return null}
{const _rg=region;region=function(x,z){const r=_rg(x,z);if(TOWN[r]||x>INX||x>2600)return r;const n=nlRegion(x,z);return n||r}}

/* --- couleurs du sol --- */
const NLC={};const nlHex=c=>NLC[c]||(NLC[c]=hex(c));
function nlCol(x,z,h,slope){const rd=roadD(x,z);
  for(const t of NLTOWNS)if(Math.abs(x-t.x)<t.r&&Math.hypot(x-t.x,z-t.z)<t.r){const ck=(Math.floor(x/2)+Math.floor(z/2))&1;
    return nlHex(t.nl==="neige"?(ck?"#dfe3e8":"#d2d7de"):t.nl==="sable"?(ck?"#e4cc9c":"#d8bf8c"):(ck?"#e8dcc0":"#dccfb0"))}
  const dv=Math.hypot(x-NLVOLC.x,z-NLVOLC.z);
  if(dv<NLVOLC.R*1.6&&h>.8){if(dv<NLVOLC.R*.17&&h<66)return nlHex("#ff6a20");const n=nlN(x*.05,z*.05);return nlHex(h<2.6?"#3a3434":slope>.6?"#2e2828":n>.55?"#5a4a44":"#443a38")}
  if(z<-1985){if(rd<2.6)return nlHex("#bcc4cc");if(h<-.3)return nlHex("#9aa8b4");if(h<1.1&&!(((x-NLLAKE.x)/NLLAKE.rx)**2+((z-NLLAKE.z)/NLLAKE.rz)**2<1))return nlHex("#d6dade");
    if(((x-NLLAKE.x)/NLLAKE.rx)**2+((z-NLLAKE.z)/NLLAKE.rz)**2<1.02){const n=nlN(x*.08,z*.08);return nlHex(n>.72?"#e8f6fc":n<.25?"#a8d4ea":"#bfe4f2")}
    if(slope>.7)return nlHex(h>40?"#9aa4ae":"#7f8a94");const n=nlN(x*.03,z*.03),d=-1985-z;
    if(d<260&&h<20){return nlHex(n>.5?"#c8d8c8":"#d8e4dc")}
    return nlHex(n>.66?"#ffffff":n<.3?"#e2eaf2":"#eef3f8")}
  if(z>1985){if(rd<2.6)return nlHex("#c8a070");if(h<-.3)return nlHex("#c8b480");
    const sab=TOWN.sablor;if(Math.hypot(x-sab.x,z-(sab.z-118))<95&&h<6)return nlHex(h<.9?"#e8d8a8":"#5aa848");
    if(Math.hypot(x-NLCANYON.x,z-NLCANYON.z)<NLCANYON.r+260&&(h>6||slope>.5)){const b=["#b8583a","#c8703a","#a84a30","#d0884a","#bc6040"][Math.floor(h/3.2)%5];return nlHex(slope>.7?b:"#c87850")}
    if(h<1.2)return nlHex("#f0dca8");const n=nlN(x*.04,z*.04),d=z-1985;if(d<240)return nlHex(n>.5?"#b8b868":"#d0c080");
    return nlHex(n>.68?"#f2dca4":n<.3?"#d8bc84":"#e6cc94")}
  return null}
{const _tc=tcol;tcol=function(x,z,h,slope){if(x>INX||x>2600)return _tc(x,z,h,slope);
  const d=nlBand(z),dv=Math.hypot(x-NLVOLC.x,z-NLVOLC.z);if(d<0&&dv>NLVOLC.R*1.6)return _tc(x,z,h,slope);
  const n=nlCol(x,z,h,slope);if(!n)return _tc(x,z,h,slope);if(d<0||d>=220)return n;const o=_tc(x,z,h,slope),w=sst(d/220);return[nlMix(o[0],n[0],w),nlMix(o[1],n[1],w),nlMix(o[2],n[2],w)]}}

/* --- styles de maisons : neige, sable, corail --- */
const NLHS=HS.length;HS.push(["#f4efe6","#e8eef4","#6a4a2a","#3f6f9a","#9aa4ae"],["#e8cfa0","#c8703a","#a07040","#3a8a8a","#c8a878"],["#f2ece0","#3a8ac0","#6a4a2a","#ff8a6a","#d8c8a8"]);
const NLSTY=t=>NLHS+(t.nl==="neige"?0:t.nl==="sable"?1:2);
