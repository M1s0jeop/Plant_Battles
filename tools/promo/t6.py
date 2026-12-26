from lib import *
W,H=1920,1080
A=grade(blur(plate('fr/n_mead.png',crop=(.5,.5,1.05)),3.2),1.25,1.05,1.1); B=grade(blur(plate('fr/n_snow.png',crop=(.72,.5,1.25)),3),1.1,1.05,.75,(.72,.82,1.15))
y,x=np.mgrid[0:H,0:W].astype(np.float32); z=np.interp(y,[0,170,330,520,700,880,1080],[800,690,770,640,740,620,700]).astype(np.float32); m=np.clip((x-z)/3+.5,0,1)[...,None]
s=rays(W,H,1330,560,18,(0,0,0),(.6,.75,1),soft=.3)*radial(W,H,1330,560,1300,1)[...,None]*.35; B=np.clip(1-(1-B)*(1-s),0,1)
cv=A*(1-m)+B*m; d=np.abs(x-z); cv=np.clip(cv+np.exp(-(d/9)**2)[...,None]+np.exp(-d/50)[...,None]*.45,0,1).astype(np.float32)
o=dict(outline=8,oc=(1,1,1),o2=5,o2c=(.03,.08,.16),sat=1.08)
paste(cv,sprite('p_vine',640,gain=1.45,**o),185,690); paste(cv,sprite('p_palm',700,gain=1.45,**o),500,690)
paste(cv,sprite('p_palmx',980,gain=1.3,glow=26,gc=(1,.95,.6),ga=.8,**o),1545,560); paste(cv,sprite('p_vinex',900,gain=1.3,glow=30,gc=(1,.95,.6),ga=.85,**o),985,640)
paste(cv,sprite('x_cannon',430,gain=1.5,**o),1300,870)
paste(cv,sprite('x_shield',470,gain=1.45,deg=-6,**o),1740,840)
def arrow(cx,cy,s,deg):
    yy,xx=np.mgrid[0:200,0:260].astype(np.float32); m=((xx>25)&(xx<140)&(abs(yy-100)<32))|((xx>=135)&(xx<235)&(abs(yy-100)<(235-xx)*.78)); m=np.pad(m.astype(np.float32),30); m=np.clip(blur(m,2),0,1)
    im=over(over(solid(dil(m,20),(.12,.05,.02)),solid(dil(m,10),(1,1,1))),solid(m,(1,.80,.05))); paste(cv,np.clip(rot(rs(im,im.shape[1]*s,im.shape[0]*s),deg),0,1),cx,cy)
arrow(705,640,1.0,0)
rng=np.random.default_rng(3)
for i in range(130):
    px,py=rng.uniform(720,W),rng.uniform(0,H); r=rng.uniform(4,15); k=radial(50,50,25,25,r,.7)[...,None]; paste(cv,np.dstack([k,k,k,k]).astype(np.float32),px,py,.85)
paste(cv,title('SKINS!',270,top=(1,1,1),bot=(1,.42,.40),edge=(.20,.01,.05),dc=(.70,.03,.10),arc=5,out=.035),520,185)
wr('th/6.png',cv)
