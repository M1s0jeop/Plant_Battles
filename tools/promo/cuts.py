import subprocess,os,sys,json
from concurrent.futures import ThreadPoolExecutor as T
B=1.508
# file, start (seconds in the recording), bars from, bars to, speed, name
C=[('a1',.62,0,2,1.27,'drone'),('a1',4.75,2,3,2.35,'garden'),('p1',8.82,3,4,2.2,'pack'),('h1',4.66,4,5,1.4,'hatch'),('s1',1.16,5,5.5,1.7,'hall'),('x1',13.72,5.5,6,1,'cannon'),
('f2',1.35,6,6.5,1.2,'beam'),('f3',10.9,6.5,7,1,'melon'),('f3',5.5,7,7.5,1,'slam'),('f3',15.62,7.5,8,1,'trap'),('w2',2.3,8,8.5,1,'maul'),('w2',8.6,8.5,9,1,'wand'),
('a1',9.3,9,9.5,1,'meadow'),('a1',11.8,9.5,10,1,'dunes'),('a1',13.9,10,10.5,1,'frost'),('v1',1.1,10.5,11,1.8,'gate'),
('v1',4.75,11,11.5,1.2,'malakor'),('i1',.95,11.5,12,1.6,'colossus'),('v1',7.45,12,12.5,1,'stars'),('i1',11.85,12.5,13,1,'glacier'),('v1',10.7,13,13.5,1,'rifts'),('i1',14.05,13.5,14,1,'swing'),
('v1',16.6,14,14.5,1.2,'hole'),('i1',19.85,14.5,15,1.1,'zero'),('sv',7.85,15,16,2.2,'slayv'),('sv',11.13,16,16.5,1.2,'blastv'),('si',4.9,16.5,17,2.2,'lotus'),('si',11.13,17,18,1.05,'slayi'),('a1',19.68,18,19.85,.78,'logo')]
CROP=dict(pack=(.5,.43,1.25),hatch=(.45,.385,1.35),hall=(.44,.38,1.72))
fr=lambda b:round(b*B*30)
def ext(c):
    f,t,b0,b1,s,n=c; os.makedirs(f'ed/{n}',exist_ok=True); key=json.dumps([c,CROP.get(n)]); k=f'ed/{n}/key'
    if os.path.exists(k) and open(k).read()==key: return
    a=['../ext',f'raw/{f}.mp4',f'ed/{n}/',str(fr(b1)-fr(b0)),f'{t:.4f}',f'{s/30:.6f}']
    if n in CROP:
        subprocess.run(a+['3840','2160'],check=True)
        from lib import rd,rs,wr
        cx,cy,z=CROP[n]
        for i in range(fr(b1)-fr(b0)):
            p=f'ed/{n}/{i:03d}.jpg'; m=rd(p)[...,:3]; h,w=m.shape[:2]; cw,ch=int(w/z),int(h/z); x0=min(max(int(cx*w-cw/2),0),w-cw); y0=min(max(int(cy*h-ch/2),0),h-ch); wr(p,rs(m[y0:y0+ch,x0:x0+cw],1920,1080),95)
    else: subprocess.run(a,check=True)
    open(k,'w').write(key)
if __name__=='__main__':
    with T(5) as p: list(p.map(ext,C))
    from lib import *
    W,H=300,169; cv=np.zeros(((len(C)+1)//2*(H+3),6*(W+3),3),np.float32); i=0
    for c in C:
        n=fr(c[3])-fr(c[2])
        for q in ((.03,.5,.97)): a=rs(rd(f'ed/{c[5]}/{int(q*(n-1)):03d}.jpg')[...,:3],W,H); y,x=divmod(i,6); cv[y*(H+3):y*(H+3)+H,x*(W+3):x*(W+3)+W]=np.clip(a,0,1); i+=1
    wr('cuts.jpg',cv)
