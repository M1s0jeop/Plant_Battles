# square game icons, 1024x1024: icon.py a|b|c
from lib import *; import sys
W=H=1024
def at(cv,name,h,fx,fy,x,y,deg=0,flip=False,**d):  # the point (fx,fy) of the cut-out lands on x,y
    s=rd(f'cut/{name}.png').shape; w=s[1]*h/s[0]; dx,dy=((.5-fx) if not flip else (fx-.5))*w,(.5-fy)*h
    im=sprite(name,h,deg=deg,flip=flip,**d); r=np.radians(deg)
    paste(cv,im,x+dx*np.cos(r)-dy*np.sin(r),y+dx*np.sin(r)+dy*np.cos(r))
def bg(c1,c2,cx,cy,g,gr=700,n=11,vc=(.5,.5,.5)):
    cv=rays(W,H,cx,cy,n,c1,c2); cv=1-(1-cv)*(1-radial(W,H,cx,cy,gr,1.2)[...,None]*np.array(g))
    return np.clip(cv*(1-(1-radial(W,H,512,512,860,.7)[...,None])*np.array(vc)),0,1).astype(np.float32)
def dots(cv,c,n=36,seed=3):
    r=np.random.default_rng(seed)
    for _ in range(n):
        s=radial(60,60,30,30,r.uniform(8,24),1)[...,None]; paste(cv,np.dstack([s*np.array(c),s]).astype(np.float32),r.uniform(0,W),r.uniform(0,H),.9,'add')
HERO=dict(outline=13,oc=(1,1,1),o2=8,o2c=(.06,.04,.10),gain=1.5,sat=1.1)
PL=dict(outline=11,oc=(1,1,1),o2=8,o2c=(.02,.12,.03))
k=sys.argv[1]
if k=='a':    # about to be eaten
    cv=bg((.02,.40,.88),(.12,.62,1),470,560,(.8,1,1),vc=(.65,.5,.25)); dots(cv,(.9,1,1))
    at(cv,'p_flyhead',1980,.30,.16,560,325,deg=-9,gain=1.05,sat=1.08,glow=30,gc=(.9,1,.4),ga=.9,**PL)
    at(cv,'h_scream',930,.51,.16,468,690,deg=-5,glow=22,gc=(1,1,.7),ga=.75,**HERO)
if k=='b':    # hero with the pumpkin maul in front of Malakor
    cv=bg((.20,.02,.44),(.40,.07,.78),560,430,(.95,.45,1),vc=(.6,.7,.45)); dots(cv,(1,.6,1))
    at(cv,'mal_stand',1500,.51,.26,690,330,deg=5,outline=9,oc=(1,.8,1),glow=34,gc=(.8,.1,1),ga=.95,gain=1.35,sat=1.1,con=1.12)
    at(cv,'w_maul',640,.5,.93,205,600,deg=-3,gain=1.45,sat=1.1,glow=24,gc=(1,.8,.3),ga=.8,**{x:HERO[x] for x in('outline','oc','o2','o2c')})
    at(cv,'h_jump',1060,.45,.19,545,720,deg=0,glow=20,gc=(1,.85,.4),ga=.8,**HERO)
if k=='c':    # hero and flytrap buddy
    cv=bg((.02,.42,.85),(.10,.62,1),512,480,(.75,1,1),vc=(.6,.5,.3)); dots(cv,(.9,1,.8))
    at(cv,'x_trap',1230,.44,.32,540,400,deg=5,gain=1.35,sat=1.12,glow=30,gc=(.8,1,.3),ga=.9,**PL)
    at(cv,'h_cheer',960,.5,.15,512,770,glow=0,**HERO)
def name(cv,y1,y2,w1=800,w2=960):
    a=title('PLANT',250,top=(.80,1,.25),bot=(.18,.78,.08),edge=(.02,.12,.03),dc=(.03,.40,.06),arc=5,out=.04); b=title('BATTLES',220,arc=-3,seed=5,out=.04)
    a=rs(a,w1,a.shape[0]*w1/a.shape[1]); b=rs(b,w2,b.shape[0]*w2/b.shape[1]); paste(cv,np.clip(a,0,1),512,y1); paste(cv,np.clip(b,0,1),512,y2)
MAL=dict(outline=9,oc=(1,.8,1),glow=36,gc=(.8,.1,1),ga=.95,gain=1.35,sat=1.1,con=1.12)
if k in 'defg':
    cv=bg((.20,.02,.44),(.42,.07,.80),512,330,(.95,.45,1),vc=(.6,.7,.45)); dots(cv,(1,.6,1))
if k=='d':    # Malakor looms over the hero, name below
    at(cv,'mal_stand',1560,.51,.26,512,265,**MAL)
    at(cv,'h_scream',800,.51,.16,500,590,deg=-4,glow=22,gc=(1,.85,.5),ga=.8,**HERO)
    name(cv,775,918,640,900)
if k=='e':    # Malakor alone, arms up
    at(cv,'mal_event',1290,.5,.24,520,300,**MAL)
    sh=np.clip((np.mgrid[0:H,0:W][0]-540)/330,0,1)[...,None]*.5; cv[:]=cv*(1-sh)+np.array([.07,0,.17])*sh
    name(cv,715,895,760,960)
if k=='g':    # Malakor close up
    at(cv,'mal_stand',1640,.51,.26,520,330,**{**MAL,'gain':1.25,'glow':28,'ga':.8})
    sh=np.clip((np.mgrid[0:H,0:W][0]-520)/330,0,1)[...,None]/.55; sh=np.clip(sh,0,1); cv[:]=cv*(1-sh)+cv.mean(2,keepdims=True)*np.array([.30,.05,.62])*sh
    name(cv,715,895,760,960)
if k=='f':    # Malakor, hero with the maul and a flytrap in the corners
    at(cv,'mal_stand',1620,.51,.26,560,285,deg=4,**MAL)
    at(cv,'h_showmaul2',800,.685,.40,300,590,deg=-4,flip=True,glow=20,gc=(1,.85,.4),ga=.8,**HERO)
    name(cv,775,918,640,900)
wr(f'th/icon_{k}.png',cv)
