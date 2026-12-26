import sys,os,json
from cuts import C,B,fr
from lib import *
import multiprocessing as mp
W,H=1920,1080; N=round(29.9*30)
G=dict(top=(.80,1,.25),bot=(.18,.78,.08),edge=(.02,.12,.03),dc=(.03,.40,.06)); O=dict(top=(1,.95,.3),bot=(1,.50,.05),edge=(.16,.05,.02),dc=(.62,.2,.02)); RD=dict(top=(1,1,1),bot=(1,.42,.40),edge=(.20,.01,.05),dc=(.70,.03,.10)); PU=dict(top=(1,1,1),bot=(1,.5,1),edge=(.13,.01,.25),dc=(.5,.08,.75)); IC=dict(top=(1,1,1),bot=(.35,.85,1),edge=(.01,.08,.25),dc=(.03,.3,.65))
# caption: text, bar in, bar out, style, size, y
T=[('GROW YOUR GARDEN',2.12,3,G,150,890),('OPEN SEED PACKS',3.1,4,O,150,950),('HATCH WEAPONS',4.1,5,O,160,950),('UNLOCK SKINS',5.1,6,RD,165,930),('FIGHT WITH PLANTS',6.12,8,G,150,930),('PICK YOUR WEAPON',8.1,9,O,145,940),('EXPLORE EVERY BIOME',9.1,10.5,O,125,950),('FACE THE BOSSES',10.56,11,O,160,860),('MALAKOR',11.08,11.5,PU,175,880),('FROSTBITE COLOSSUS',11.58,12,IC,140,880)]
def assets():
    j=[(f'txt/{i}.npy',t[0],t[4],t[3],dict(arc=2.5,seed=i+3,jig=2)) for i,t in enumerate(T)]+[('txt/plant.npy','PLANT',290,G,dict(arc=4,seed=1,out=.03)),('txt/battles.npy','BATTLES',255,O,dict(arc=-3,seed=5,out=.03))]
    for p,t,s,c,k in j:
        if not os.path.exists(p): np.save(p,title(t,s,**c,**k))
    S=dict(mal=('mal_event',940,dict(outline=6,oc=(1,.8,1),glow=26,gc=(.75,.1,1),ga=.9,gain=1.35,con=1.12)),col=('col_slam',930,dict(flip=True,outline=6,oc=(.88,1,1),glow=26,gc=(.05,.7,1),ga=.9,sat=1.1,con=1.28)),hero=('h_showmaul2',590,dict(deg=-8,outline=8,oc=(1,1,1),o2=4,o2c=(.08,.05,.12),glow=20,gc=(1,.85,.3),ga=.8,gain=1.5,sat=1.08)),fl=('x_trap',400,dict(flip=True,gain=1.45,outline=6,oc=(1,1,1),o2=4,o2c=(.03,.13,.03))),fr=('x_trap',400,dict(gain=1.45,outline=6,oc=(1,1,1),o2=4,o2c=(.03,.13,.03))))
    for k,(n,h,d) in S.items():
        if not os.path.exists(f'txt/{k}.npy'): np.save(f'txt/{k}.npy',sprite(n,h,**d))
GR=dict(glacier=(1.15,1.12,1.1),swing=(1.12,1.1,1.05),zero=(1.12,1.1,1.05),colossus=(1.2,1.12,1.25),malakor=(1.12,1.1,1.35),stars=(1.1,1.08,1.25),rifts=(1.1,1.08,1.3),hole=(1.12,1.08,1.2),slayv=(1.15,1.05,1.35),blastv=(1.12,1.05,1.1),lotus=(1.12,1.05,1.15),slayi=(1.12,1.05,1.1),gate=(1.2,1.12,1.25),beam=(1.2,1.1,1.25),pack=(1.1,1.05,1.12),hatch=(1.08,1.04,1.0),hall=(1.08,1.04,1.0))
# impact frames: bar -> (flash, shake px, zoom)
HIT={2:(.35,6,.05),3:(.15,0,.04),3.5:(.45,16,.10),4:(.15,0,.04),4.5:(.5,16,.10),5:(.15,0,.04),5.25:(.0,6,.05),5.5:(.25,12,.08),6:(.8,22,.12),9:(.35,6,.06),9.5:(.12,0,.05),10:(.12,0,.05),10.5:(.0,8,.05),11:(.7,26,.12),11.5:(.6,26,.12),12:(.35,14,.08),14:(.55,26,.12),14.5:(.4,22,.1),15:(.3,0,.0),16:(.6,30,.10),16.5:(.3,0,.0),17:(.6,30,.10),18:(1,20,.0)}
for b in [6.5,7,7.5,8,8.5,12.5,13,13.5]: HIT[b]=(.22,12,.08)
VG=None
def zoom(a,z,dx=0,dy=0,deg=0):
    if abs(z-1)<1e-3 and not dx and not dy and not deg: return a
    c,s=np.cos(np.radians(deg))*z,np.sin(np.radians(deg))*z; cx,cy=W/2,H/2
    M=(c,s,0,-s,c,0,cx-c*cx+s*cy+dx,cy-s*cx-c*cy+dy,1)
    return arr(IB.warp(buf(a),M,filtername='triangle',wrap='mirror',roi=oiio.ROI(0,W,0,H,0,1,0,3)))
def sc(im,s): return np.clip(rs(im,max(2,im.shape[1]*s),max(2,im.shape[0]*s)),0,1)
def back(u): u=min(max(u,0),1); return 1+2.4*(u-1)**3+1.4*(u-1)**2
def put(cv,im,cx,cy,s=1,op=1):
    if s<=.02 or op<=0: return
    paste(cv,sc(im,s) if abs(s-1)>.004 else im,cx,cy,op)
A={}
def L(n):
    if n not in A: A[n]=np.load(f'txt/{n}.npy')
    return A[n]
def frame(i):
    global VG
    if VG is None:
        VG=(1-.42*(1-radial(W,H,960,540,1500,.55)))[...,None]
    t=i/30; bar=t/B; rng=np.random.default_rng(i)
    c=[c for c in C if fr(c[2])<=i][-1]; j=i-fr(c[2]); a=rd(f'edx/{c[5]}/{j:03d}.jpg' if os.path.exists(f'edx/{c[5]}/{j:03d}.jpg') else f'ed/{c[5]}/{j:03d}.jpg')[...,:3]
    n=fr(c[3])-fr(c[2]); u=j/max(n-1,1)
    h=max((b for b in HIT if fr(b)<=i),default=None); k=0; z=1; dx=dy=rr=0
    if h is not None:
        f,s,zz=HIT[h]; q=(i-fr(h))/30; k=f*np.exp(-q*11); z+=zz*np.exp(-q*8); e=s*np.exp(-q*7)*np.sin(q*48+1); g=s*np.exp(-q*7)*np.cos(q*41)
        dx,dy,rr=e,g,e*.03
    if c[5] not in('drone','garden','logo','slayv','blastv','lotus','slayi'): z+=.03*u
    if c[5]=='malakor' or c[5]=='gate': z+=.05*u
    if abs(dx)+abs(dy)>.5: z+=.02
    a=np.clip(zoom(a,z,dx,dy,rr),0,1)
    a=grade(a,*GR.get(c[5],(1.14,1.07,1.0)))
    if c[5]=='logo':
        q=j/30; w=min(q/.25,1); a=a*(1-w)+blur(a,7)*w if w<1 else blur(a,7)
        s=rays(W,H,960,470,16,(0,0,0),(1,.95,.7),twist=0,soft=.3); s=np.clip(rot(np.dstack([s,s[...,:1]]),0),0,1)[...,:3] if False else s
        a=grade(a,1.5,1.05,.78); r=radial(W,H,960,430,1150,1)[...,None]
        y,x=np.mgrid[0:H,0:W].astype(np.float32); an=np.arctan2(y-430,x-960)+q*.16; ry=np.clip(np.sin(an*15)/.3*.5+.5,0,1)[...,None]
        a=1-(1-a)*(1-ry*r*np.array([1,.93,.6])*.34)*(1-r**2*np.array([1,.8,.4])*.35)
        a=a.astype(np.float32); p=lambda t0,d: back((q-t0)/d)
        bob=np.sin(q*2.6)*7; hit=q-1.508+0; pu=1+.055*np.exp(-hit*7)*(hit>=0); sh=0 if hit<0 else 20*np.exp(-hit*6)*np.sin(hit*50)
        for t0,f0 in((.30,.3),(.577,.3),(1.508,.8)):
            if q>=t0: k+=f0*np.exp(-(q-t0)*10)
        a=a+(1-a)*min(k,1); k=0
        m=1-(1-min(q/.32,1))**3; put(a,L('mal'),330-900*(1-m)+sh*.4,650+bob); put(a,L('col'),1600+900*(1-m)+sh*.4,650-bob)
        put(a,L('fl'),560,890,p(.62,.3)); put(a,L('fr'),1385,890,p(.70,.3)); put(a,L('hero'),890,815+bob*.4,p(.754,.32))
        for nm,t0,cy in(('plant',.10,172),('battles',.377,402)):
            v=min(max((q-t0)/.2,0),1)
            if v>0: put(a,L(nm),960+sh,cy+sh*.6,(.93+1.3*(1-v)**2)*pu,min(v*2.5,1))
        if j<8: k=(1-j/8)*.9
    a=a*VG
    if k>.01: a=a+(1-a)*min(k,1)
    # cinema bars in the opening and the boss entrance
    lb=max(1-max(bar-1.8,0)/.2 if bar<2 else 0,min((bar-10.45)/.15,1) if 10.45<bar<12 else 0); lb=min(max(lb,0),1)*112
    if lb>=1: L0=int(lb); a[:L0]=0; a[H-L0:]=0
    for m,(tx,b0,b1,_,_,cy) in enumerate(T):
        if b0<=bar<b1:
            q=(bar-b0)*B; e=(b1-bar)*B; v=min(q/.16,1); s=1+.9*(1-v)**2+.03*q; op=min(v*2,1)
            if e<.1 and b1 not in(11,11.5,12): s*=.6+4*e; op*=e/.1
            put(a,L(str(m)),960,cy,s,op)
    if t<.5: a=a*(t/.5)
    wr(f'out/{i:04d}.jpg',a.astype(np.float32),95)
if __name__=='__main__':
    assets(); r=range(N) if len(sys.argv)<2 else [int(x) for x in sys.argv[1].split(',')]
    oiio.attribute('threads',1)
    with mp.get_context('spawn').Pool(8,initializer=oiio.attribute,initargs=('threads',1)) as p: list(p.imap_unordered(frame,r,chunksize=6))
