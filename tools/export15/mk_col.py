import sys
X0,Z0,STEP,W,H=-12400,-8800,4,4100,4450
rows=int(sys.argv[1]);lim=int(sys.argv[2]) if len(sys.argv)>2 else H
parts=(min(H,lim)+rows-1)//rows
for k in range(parts):
    j0=k*rows;j1=min(H,lim,j0+rows)
    open(f"/tmp/h/c/c{k:02d}.js","w").write("""(()=>{const X0=%d,Z0=%d,S=%d,W=%d,j0=%d,j1=%d;const R=j1-j0+2,Hh=new Float32Array(W*R);
for(let r=0;r<R;r++){const z=Z0+(j0-1+r)*S;for(let i=0;i<W;i++){let h=ground0(X0+i*S,z);if(!(h>-60))h=-60;if(h>1600)h=1600;Hh[r*W+i]=h}}
const n=W*(j1-j0),out=new Uint8Array(n*5);let o=0;INOLD++;try{
for(let j=j0;j<j1;j++){const r=j-j0+1,z=Z0+j*S;for(let i=0;i<W;i++){const x=X0+i*S,h=Hh[r*W+i];
const a=Hh[r*W+(i>0?i-1:i)],b=Hh[r*W+(i<W-1?i+1:i)],c=Hh[(r-1)*W+i],d=Hh[(r+1)*W+i];const nx=a-b,nz=c-d,ny0=2*S,l=Math.hypot(nx,ny0,nz),ny=ny0/l;
let col;try{const p=WI(x,z);col=tcol(p[0],p[1],h,1-ny*ny>.25?1:(1-ny)*4)}catch(e){col=[1,0,1]}
const q=Math.round(h*20)+1200;out[o++]=q&255;out[o++]=(q>>8)&255;out[o++]=Math.round(col[0]*255);out[o++]=Math.round(col[1]*255);out[o++]=Math.round(col[2]*255)}}}finally{INOLD--}
let s='';for(let i=0;i<out.length;i+=32768)s+=String.fromCharCode.apply(null,out.subarray(i,i+32768));return btoa(s)})()"""%(X0,Z0,STEP,W,j0,j1))
print(parts)
