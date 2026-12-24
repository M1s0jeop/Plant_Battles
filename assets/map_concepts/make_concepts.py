"""Concept sketches for the map redesign. usage: make_concepts.py <icon svg dir> <out dir>"""
import re,sys,math
IC,OUT=sys.argv[1:3]; INK="#171a26"; n=[0]; o=[]
def hx(c,k): 
    v=[int(c[i:i+2],16) for i in (1,3,5)]; return "#"+"".join(f"{int(max(0,min(255,x*k if k<1 else x+(255-x)*(k-1)))):02x}" for x in v)
def add(s): o.append(s)
def disc(cx,cy,rx,h,c,side=None,r=.5,sw=7):
    ry=rx*r; side=side or hx(c,.62)
    body=f"M{cx-rx},{cy} V{cy+h} A{rx},{ry} 0 0 0 {cx+rx},{cy+h} V{cy} Z"
    add(f'<path d="{body}" fill="{INK}" opacity=".28" transform="translate(10,20)"/><path d="{body}" fill="{side}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    add(f'<path d="M{cx+rx*.35},{cy+ry*.93} V{cy+h+ry*.93} A{rx},{ry} 0 0 0 {cx+rx},{cy+h} V{cy} A{rx},{ry} 0 0 1 {cx+rx*.35},{cy+ry*.93} Z" fill="{INK}" opacity=".2"/>')
    add(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{c}" stroke="{INK}" stroke-width="{sw}"/><ellipse cx="{cx-rx*.12}" cy="{cy-ry*.12}" rx="{rx*.72}" ry="{ry*.68}" fill="{hx(c,1.16)}"/>')
def icon(name,x,y,s,rot=0,flip=1):
    n[0]+=1; g="base" if name.startswith(("plant","coin","seed","pack","shop","leaf","lock","heart")) else "ability"
    t=open(f"{IC}/{g}/{name}.svg").read(); t=re.sub(r"^.*?<svg[^>]*>","",t,flags=re.S).replace("</svg>","")
    t=re.sub(r'id="([^"]+)"',rf'id="i{n[0]}_\1"',t); t=re.sub(r"url\(#([^)]+)\)",rf"url(#i{n[0]}_\1)",t)
    add(f'<g transform="translate({x},{y}) rotate({rot}) scale({flip*s/512},{s/512}) translate(-256,-256)">{t}</g>')
def path(d,w,c): add(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w+14}" stroke-linecap="round" transform="translate(0,5)"/><path d="{d}" fill="none" stroke="{hx(c,.7)}" stroke-width="{w}" stroke-linecap="round" transform="translate(0,5)"/><path d="{d}" fill="none" stroke="{c}" stroke-width="{w*.8}" stroke-linecap="round" transform="translate(0,-2)"/>')
def poly(p,c,sw=6): add(f'<polygon points="{" ".join(f"{x},{y}" for x,y in p)}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
def crystal(x,y,s,c="#bfeaff"): poly([(x-s*.3,y),(x-s*.36,y-s*.7),(x,y-s*1.2),(x+s*.36,y-s*.7),(x+s*.3,y)],c); add(f'<polygon points="{x},{y-s*1.2} {x+s*.36},{y-s*.7} {x+s*.3},{y} {x+s*.02},{y}" fill="{hx(c,.72)}"/>')
def tree(x,y,s,c): 
    add(f'<rect x="{x-s*.1}" y="{y-s*.5}" width="{s*.2}" height="{s*.5}" fill="#8d4e2f" stroke="{INK}" stroke-width="5"/>')
    for dx,dy,r in ((-.28,-.62,.3),(.28,-.62,.3),(0,-.86,.36)): add(f'<circle cx="{x+dx*s}" cy="{y+dy*s}" r="{r*s}" fill="{c}" stroke="{INK}" stroke-width="5"/>')
    for dx,dy,r in ((-.28,-.62,.25),(.28,-.62,.25),(0,-.8,.3)): add(f'<circle cx="{x+dx*s}" cy="{y+dy*s}" r="{r*s}" fill="{c}"/>')
def shroom(x,y,s,c):
    add(f'<path d="M{x-s*.13},{y} L{x-s*.1},{y-s*.7} H{x+s*.1} L{x+s*.13},{y} Z" fill="#f3e6ff" stroke="{INK}" stroke-width="6"/><path d="M{x-s*.55},{y-s*.62} C{x-s*.5},{y-s*1.3} {x+s*.5},{y-s*1.3} {x+s*.55},{y-s*.62} Q{x},{y-s*.45} {x-s*.55},{y-s*.62} Z" fill="{c}" stroke="{INK}" stroke-width="6"/>')
    for dx,dy,r in ((-.24,-.82,.08),(.1,-.95,.1),(.3,-.75,.06)): add(f'<ellipse cx="{x+dx*s}" cy="{y+dy*s}" rx="{r*s}" ry="{r*s*.8}" fill="#fff"/>')
def cactus(x,y,s):
    for w,c in ((s*.3+12,INK),(s*.3,"#43b04b")): add(f'<path d="M{x},{y} V{y-s} M{x},{y-s*.4} H{x-s*.4} V{y-s*.75} M{x},{y-s*.3} H{x+s*.4} V{y-s*.6}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>')
def tag(x,y,t,c="#fff",s=30,sub=None):
    w=len(t)*s*.74+36; h=s+22
    add(f'<rect x="{x-w/2}" y="{y-h/2+6}" width="{w}" height="{h}" rx="15" fill="{INK}"/><rect x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx="15" fill="{INK}" stroke="{c}" stroke-width="4"/><text x="{x}" y="{y+s*.35}" font-family="Arial Rounded MT Bold" font-size="{s}" fill="{c}" text-anchor="middle">{t}</text>')
    if sub: add(f'<text x="{x}" y="{y+h/2+s*.85}" font-family="Arial Rounded MT Bold" font-size="{s*.72}" fill="#fff" stroke="{INK}" stroke-width="7" paint-order="stroke" text-anchor="middle">{sub}</text><text x="{x}" y="{y+h/2+s*.85}" font-family="Arial Rounded MT Bold" font-size="{s*.72}" fill="#fff" text-anchor="middle">{sub}</text>')
def text(x,y,t,s=30,c="#fff",a="start"): add(f'<text x="{x}" y="{y}" font-family="Arial Rounded MT Bold" font-size="{s}" fill="{c}" text-anchor="{a}">{t}</text>')
def save(name,w,h,bg):
    open(f"{OUT}/{name}.svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><rect width="{w}" height="{h}" fill="{bg}"/>'+"".join(o)+"</svg>"); o.clear()

VIO,ICE,EMB,BOG,SAND,GRS="#7a5fe0","#cfeeff","#5b5470","#4faa86","#f3cf83","#6ed158"
# ---------- 1. Giant's Garden ----------
disc(800,690,770,70,"#4f9e4a","#6b4630",.62)
path("M800,640 C760,500 800,430 800,330",46,"#a8683f"); path("M690,650 C560,560 470,520 400,480",42,"#a8683f"); path("M910,650 C1050,560 1130,520 1210,480",42,"#a8683f")
path("M660,720 C520,790 440,800 330,800",40,"#a8683f"); path("M940,720 C1080,790 1170,800 1280,800",40,"#a8683f")
disc(800,300,230,170,EMB,"#3b3450"); disc(800,220,150,70,"#7c4a50","#5a2f3c"); add(f'<ellipse cx="800" cy="214" rx="92" ry="40" fill="#ff7a2c" stroke="{INK}" stroke-width="6"/><ellipse cx="794" cy="208" rx="58" ry="22" fill="#ffd34a"/>')
disc(340,440,235,130,VIO); disc(250,370,130,60,hx(VIO,.85)); shroom(215,372,170,"#ff5fc0"); shroom(330,370,110,"#5fd0ff"); shroom(440,480,150,"#c95cf5"); shroom(170,470,90,"#ff5fc0")
disc(1260,440,235,130,ICE,"#7fb4e6"); disc(1350,370,130,60,"#e6f7ff","#8cc4f0"); crystal(1330,378,120); crystal(1400,392,90,"#8fd6ff"); crystal(1270,360,80); tree(1130,490,90,"#dff4ff"); tree(1210,520,70,"#bfe6ff")
disc(280,800,215,50,BOG); add(f'<ellipse cx="270" cy="806" rx="140" ry="58" fill="#3fb9c9" stroke="{INK}" stroke-width="6"/>'); icon("plant_flytrap",190,745,140); icon("plant_watermelon",370,790,95); tree(120,810,80,"#3d8f63")
disc(1320,800,215,60,SAND); disc(1400,752,105,45,"#e8ab62"); cactus(1395,745,100); cactus(1230,820,70); icon("plant_coconut",1320,800,90)
disc(800,665,200,60,"#c98d55","#7d4a2c"); 
for r in (150,105,60): add(f'<ellipse cx="800" cy="665" rx="{r}" ry="{r*.5}" fill="none" stroke="#a56a3a" stroke-width="7"/>')
icon("plant_sunflower",800,590,190)
disc(800,990,330,110,GRS,"#8a5a38",.42)
for i,(x,y) in enumerate(((620,960),(620,1035),(800,1062),(980,960),(980,1035))): add(f'<rect x="{x-62}" y="{y-26}" width="124" height="52" rx="10" fill="#8a5234" stroke="{INK}" stroke-width="6"/>'); icon(["plant_tomato","plant_rose","plant_banana","plant_kiwi","plant_pomegranate"][i],x,y-22,72)
icon("shop",800,935,100)
tag(800,95,"EMBER POT",'#ff9a4a',30,"Boss: Malakor"); tag(330,130,"MUSHROOM HOLLOW","#d6a6ff",28,"Wolves + a new boss?"); tag(1270,175,"FROZEN GREENHOUSE","#bfeaff",28,"Boss: Colossus")
tag(255,930,"FLOODED POND","#7ff0c4",28,"Toads, bog camps"); tag(1345,935,"SPILLED SAND POT","#ffe08a",28,"Raptors, canyon"); tag(800,775,"THE STUMP: PvP","#ff8a80",32); tag(800,1165,"SAFE GARDEN TERRACE","#a6f58e",32)
save("1_giants_garden",1600,1230,"#6fc6f2")
# ---------- 2. World Tree ----------
disc(800,960,560,80,GRS,"#7a4c30",.34)
add(f'<path d="M640,980 C700,800 690,500 700,150 H900 C910,500 900,800 960,980 Q800,1050 640,980 Z" fill="#a8683f" stroke="{INK}" stroke-width="9"/><path d="M850,150 H900 C910,500 900,800 960,980 Q900,1015 850,1020 C850,700 860,400 850,150 Z" fill="#7d4a2c"/>')
for x,y,rx,c,l,col in ((430,780,210,BOG,"POND BRANCH","#7ff0c4"),(1170,680,210,SAND,"DESERT BRANCH","#ffe08a"),(430,540,210,VIO,"MUSHROOM BRANCH","#d6a6ff"),(1170,430,210,ICE,"FROST BRANCH","#bfeaff")):
    d=1 if x<800 else -1; path(f"M{800-d*70},{y+60} Q{x+d*200},{y+70} {x+d*60},{y+40}",50,"#a8683f"); disc(x,y,rx,46,c); tag(x,y+120,l,col,26)
shroom(400,540,130,"#ff5fc0"); shroom(520,550,80,"#5fd0ff"); crystal(1130,430,90); crystal(1230,440,70); cactus(1180,680,90); icon("plant_flytrap",420,730,120)
for x,y,r in ((560,200,150),(1040,200,150),(700,175,130),(900,175,130),(800,230,170)): add(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#58c24c" stroke="{INK}" stroke-width="9"/>')
for x,y,r in ((560,200,140),(1040,200,140),(700,180,122),(900,180,122),(800,235,164)): add(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#58c24c"/>')
disc(800,235,220,40,"#ffcf4a","#c9762a"); icon("plant_sunflower",800,185,150); tag(800,335,"CROWN: BOSS + PvP","#ffb0a8",28)
for i,x in enumerate((420,560,1040,1180)): add(f'<rect x="{x-55}" y="945" width="110" height="46" rx="10" fill="#8a5234" stroke="{INK}" stroke-width="6"/>'); icon(["plant_tomato","plant_rose","plant_banana","plant_kiwi"][i],x,930,70)
tag(800,1090,"SAFE GARDENS AROUND THE ROOTS","#a6f58e",30); save("2_world_tree",1600,1180,"#7fcdf5")
# ---------- 3. Sky islands ----------
def isl(cx,cy,rx,c):
    add(f'<path d="M{cx-rx},{cy} Q{cx-rx*.5},{cy+rx*.8} {cx},{cy+rx*1.05} Q{cx+rx*.5},{cy+rx*.8} {cx+rx},{cy} Z" fill="#8a5a3c" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/><path d="M{cx},{cy+rx*1.05} Q{cx+rx*.5},{cy+rx*.8} {cx+rx},{cy} H{cx+rx*.3} Z" fill="#5f3a28"/>'); disc(cx,cy,rx,22,c)
for x,y,r in ((150,160,60),(1400,130,70),(1500,900,60),(90,820,60),(620,120,45)): add(f'<g fill="#fff" opacity=".85"><circle cx="{x}" cy="{y}" r="{r}"/><circle cx="{x+r}" cy="{y+10}" r="{r*.75}"/><circle cx="{x-r}" cy="{y+12}" r="{r*.7}"/></g>')
for d in ("M800,560 L800,300","M800,560 L340,420","M800,560 L1260,420","M800,560 L360,790","M800,560 L1240,790","M800,560 L800,900"): path(d,24,"#c98d55")
isl(800,250,170,EMB); isl(330,390,190,VIO); isl(1270,390,190,ICE); isl(800,560,200,"#c98d55"); isl(340,770,170,BOG); isl(1260,770,170,SAND); isl(800,900,240,GRS)
shroom(300,390,140,"#ff5fc0"); crystal(1250,390,100); crystal(1330,400,70); cactus(1260,775,90); icon("plant_flytrap",340,720,120); icon("plant_sunflower",800,500,150); add(f'<ellipse cx="800" cy="246" rx="80" ry="34" fill="#ff7a2c" stroke="{INK}" stroke-width="6"/>')
for i,x in enumerate((680,920)): add(f'<rect x="{x-55}" y="880" width="110" height="46" rx="10" fill="#8a5234" stroke="{INK}" stroke-width="6"/>'); icon(["plant_tomato","plant_rose"][i],x,865,70)
icon("shop",800,870,90)
tag(800,110,"BOSS ISLAND","#ff9a4a",28); tag(800,668,"PvP ISLAND","#ff8a80",28); tag(800,1010,"SAFE GARDENS","#a6f58e",28); save("3_sky_islands",1600,1180,"#7fcdf5")
# ---------- 4. side view: now vs new ----------
text(40,60,"NOW (walkable ground, side view)",34,INK); add(f'<path d="M40,330 V230 L110,110 L170,262 L300,256 L420,262 L560,250 L700,262 L800,268 L900,260 L1040,250 L1180,262 L1300,254 L1430,262 L1490,110 L1560,230 V330 Z" fill="#7cc46a" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>')
text(800,230,"most of the ground sits at about the same height",28,INK,"middle")
text(40,430,"NEW (same journey, with height)",34,INK)
add(f'<path d="M40,1000 V640 H330 L360,700 L430,760 L520,880 L660,900 L700,840 H900 L940,900 L1040,860 L1080,780 H1180 L1210,690 H1300 L1330,570 L1390,500 H1560 V1000 Z" fill="#7cc46a" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>')
for i,x in enumerate((100,190,280)): icon(["plant_tomato","plant_rose","plant_banana"][i],x,605,80)
icon("plant_sunflower",800,770,150); shroom(1130,784,110,"#ff5fc0"); shroom(1255,694,90,"#5fd0ff"); add(f'<ellipse cx="1475" cy="498" rx="62" ry="22" fill="#ff7a2c" stroke="{INK}" stroke-width="6"/>')
add(f'<path d="M1440,420 C1200,480 1000,600 820,660 C640,700 480,620 340,560" fill="none" stroke="#ff4638" stroke-width="10" stroke-dasharray="26 18"/>'); icon("seed_drop",1450,400,100)
text(760,500,"carry the Wild Seed home past everyone",28,INK,"middle")
for x,y,t in ((185,960,"Safe garden, high up"),(800,960,"PvP bowl"),(1160,960,"Biome terraces"),(1460,960,"Boss summit")): text(x,y,t,26,"#fff","middle")
save("4_height_side_view",1600,1030,"#e4f4ff")
