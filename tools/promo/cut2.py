import subprocess, numpy as np, OpenImageIO as oiio, os, sys
from concurrent.futures import ThreadPoolExecutor as T
def rd(p): return oiio.ImageBuf(p).get_pixels(oiio.FLOAT)[:,:,:3]
def job(V,L):
    k=os.path.basename(V)[:-4]
    ts=[i/30 for i in range(0,40)]; a=[]
    for i,t in enumerate(ts): a+=[f'{t:.4f}',f'fr/{k}_s{i}.png']
    subprocess.run(['../frame1',V]+a,check=True); mag=[]
    for i,t in enumerate(ts):
        if os.path.exists(f'fr/{k}_s{i}.png'):
            m=rd(f'fr/{k}_s{i}.png')[::40,::40].mean((0,1))
            if m[0]>.6 and m[2]>.6 and m[1]<.35: mag.append(t)
    z=mag[-1]+1/30; print(k,'flash end',z)
    def one(l):
        n,t=l.split(); t=float(t)+z
        subprocess.run(['../frame1',V,f'{t-.09:.4f}',f'fr/b_{n}.png',f'{t+.2:.4f}',f'fr/w_{n}.png'],check=True)
        b,w=rd(f'fr/b_{n}.png'),rd(f'fr/w_{n}.png'); ref=np.median(w[:30].reshape(-1,3),0); bb=np.median(b[:30].reshape(-1,3),0)
        al=1-np.clip(((w-b)/(ref-bb)).min(2),0,1); al=np.where(al<.045,0,al); al=np.clip((al-.045)/.93,0,1); a3=np.maximum(al,1e-3)[...,None]
        rgb=np.where(al[...,None]>0,np.clip(b/a3,0,1),0); ys,xs=np.where(al>.1); y0,y1,x0,x1=max(ys.min()-20,0),ys.max()+20,max(xs.min()-20,0),xs.max()+20
        out=np.dstack([rgb,al])[y0:y1,x0:x1].astype(np.float32); out=np.ascontiguousarray(out)
        o=oiio.ImageBuf(oiio.ImageSpec(out.shape[1],out.shape[0],4,oiio.UINT8)); o.set_pixels(oiio.ROI(),out); o.write(f'cut/{n}.png'); print(n,out.shape,ref.round(2),bb.round(2))
        os.remove(f'fr/b_{n}.png'); os.remove(f'fr/w_{n}.png')
    with T(4) as p: list(p.map(one,L))
    for i in range(40):
        if os.path.exists(f'fr/{k}_s{i}.png'): os.remove(f'fr/{k}_s{i}.png')
job('raw/'+sys.argv[1]+'.mp4',[l for l in open(sys.argv[2]).read().split('\n') if l.strip()])
