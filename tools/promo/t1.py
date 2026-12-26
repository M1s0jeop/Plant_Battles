from lib import *
W,H=1920,1080
L=rays(W,H,960,640,15,(.16,.02,.36),(.36,.06,.70)); R=rays(W,H,960,640,15,(.01,.13,.40),(.03,.30,.66))
y,x=np.mgrid[0:H,0:W].astype(np.float32); z=np.interp(y,[0,170,330,520,700,880,1080],[1085,960,1050,900,1010,890,975]).astype(np.float32)
m=np.clip((x-z)/3+.5,0,1)[...,None]; cv=L*(1-m)+R*m
g=radial(W,H,960,620,900,1.4)[...,None]; cv=1-(1-cv)*(1-g*np.array([.75,.55,.85])*.55)
d=np.abs(x-z); cv=cv+np.exp(-(d/9)**2)[...,None]*1.0+np.exp(-d/55)[...,None]*np.array([.75,.6,1])*.55
v=1-radial(W,H,960,540,1350,.6)[...,None]; cv=np.clip(cv*(1-v*.55),0,1)
rng=np.random.default_rng(4)
for i in range(70):
    px,py,r=rng.uniform(0,W),rng.uniform(0,H),rng.uniform(5,16); s=radial(60,60,30,30,r,1)[...,None]; paste(cv,np.dstack([s*np.array([1,.6,1] if px<960 else [.7,.95,1]),s]).astype(np.float32),px,py,.9,'add')
paste(cv,sprite('mal_event',1090,deg=-4,outline=8,oc=(1,.8,1),glow=30,gc=(.75,.1,1),ga=.95,gain=1.35,sat=1.1,con=1.12),375,660)
paste(cv,sprite('col_slam',1080,flip=True,deg=4,outline=8,oc=(.88,1,1),glow=30,gc=(.05,.7,1),ga=.9,gain=1.0,sat=1.1,con=1.28),1560,665)
g=radial(W,H,960,800,460,1.8)[...,None]; cv[:]=1-(1-cv)*(1-g*np.array([1,.85,.45])*.7)

o=dict(outline=7,oc=(1,1,1),o2=4,o2c=(.03,.13,.03),gain=1.28,sat=1.12)
paste(cv,sprite('x_trap',430,flip=True,deg=6,**o),585,880); paste(cv,sprite('x_trap',430,deg=-6,**o),1385,880)
paste(cv,sprite('h_showmaul2',760,deg=-8,outline=9,oc=(1,1,1),o2=5,o2c=(.08,.05,.12),glow=26,gc=(1,.85,.3),ga=.9,gain=1.5,sat=1.08),880,745)
a=title('PLANT',205,top=(.80,1,.25),bot=(.18,.78,.08),edge=(.02,.12,.03),dc=(.03,.40,.06),arc=5,out=.035); b=title('BATTLES',180,arc=-3,seed=5,out=.035)
paste(cv,a,960,128); paste(cv,b,960,305)
wr('th/1.png',cv)
