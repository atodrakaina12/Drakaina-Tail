(()=>{// géométrie fixe : positions float32 + couleur rgb8 + lueur int8, par morceau
const parts=[];let tot=0;for(const c of STATIC){const d=c.m&&c.m.__d;if(!d||!d.length)continue;const nv=d.length/10;let keep=0;for(let i=0;i<nv;i++)if(d[i*10]<INX)keep++;if(!keep)continue;
 const pos=new Float32Array(keep*3),col=new Uint8Array(keep*4);let j=0;for(let i=0;i<nv;i++){const o=i*10;if(d[o]>=INX)continue;pos[j*3]=d[o];pos[j*3+1]=d[o+1];pos[j*3+2]=d[o+2];col[j*4]=Math.max(0,Math.min(255,Math.round(d[o+6]*255)));col[j*4+1]=Math.max(0,Math.min(255,Math.round(d[o+7]*255)));col[j*4+2]=Math.max(0,Math.min(255,Math.round(d[o+8]*255)));col[j*4+3]=Math.max(-127,Math.min(127,Math.round(d[o+9]*50)))&255;j++}
 tot+=keep;parts.push({x:c.x,z:c.z,n:keep,p:pos,c:col})}
// sérialisation binaire : [n chunks] puis pour chacun x,z,n, positions, couleurs
let size=4;for(const p of parts)size+=12+p.n*12+p.n*4;const buf=new ArrayBuffer(size),dv=new DataView(buf);let off=0;dv.setUint32(off,parts.length,true);off+=4;
for(const p of parts){dv.setFloat32(off,p.x,true);dv.setFloat32(off+4,p.z,true);dv.setUint32(off+8,p.n,true);off+=12;new Uint8Array(buf,off,p.n*12).set(new Uint8Array(p.p.buffer));off+=p.n*12;new Uint8Array(buf,off,p.n*4).set(p.c);off+=p.n*4}
let s='';const u=new Uint8Array(buf);for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode.apply(null,u.subarray(i,i+32768));return btoa(s)})()
