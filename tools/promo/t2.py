from lib import *
W,H=1920,1080
p=plate('fr/n_mead.png',crop=(.5,.5,1.05)); cv=grade(blur(p,3.2),1.25,1.05,1.12)
s=rays(W,H,1380,420,18,(0,0,0),(1,1,.75),soft=.3)*radial(W,H,1380,420,1500,1)[...,None]*.42; cv=np.clip(1-(1-cv)*(1-s),0,1)
def sh(cx,cy,w,h,o=.5):
    k=radial(int(w*2),int(w*2),w,w,w,.8); k=rs(k,w*2,h*2); paste(cv,solid(k,(.02,.08,.02)),cx,cy,o)
sh(230,905,210,45); sh(640,925,270,60); sh(1370,985,520,95)
o=dict(outline=8,oc=(1,1,1),o2=5,o2c=(.03,.13,.03))
paste(cv,sprite('p_sun',560,outline=5,oc=(1,1,1),glow=14,gc=(1,.9,.3),ga=.7,gain=1.05),1795,640)
paste(cv,sprite('p_fly1',250,gain=1.25,**o),225,800)
paste(cv,sprite('p_fly2',500,gain=1.12,**o),625,700)
paste(cv,sprite('p_fly',1150,gain=1.1,glow=30,gc=(1,1,.35),ga=.85,**o),1400,560)
paste(cv,sprite('h_cheer',500,gain=1.5,sat=1.08,outline=8,oc=(1,1,1),o2=5,o2c=(.08,.05,.12)),1005,790)
def arrow(cx,cy,s,deg):
    yy,xx=np.mgrid[0:200,0:260].astype(np.float32); m=((xx>25)&(xx<140)&(abs(yy-100)<32))|((xx>=135)&(xx<235)&(abs(yy-100)<(235-xx)*.78)); m=np.pad(m.astype(np.float32),30); m=np.clip(blur(m,2),0,1)
    im=over(over(solid(dil(m,20),(.12,.05,.02)),solid(dil(m,10),(1,1,1))),solid(m,(1,.80,.05))); paste(cv,np.clip(rot(rs(im,im.shape[1]*s,im.shape[0]*s),deg),0,1),cx,cy)
arrow(425,640,.68,-28); arrow(880,470,.85,-28)
paste(cv,title('GROW!',290,top=(.85,1,.3),bot=(.15,.80,.08),edge=(.02,.12,.03),dc=(.03,.40,.06),arc=5,out=.035),530,200)
wr('th/2.png',cv)
