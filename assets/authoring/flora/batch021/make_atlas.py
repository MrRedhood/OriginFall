"""Original procedural botany texture atlas; not downloaded photo assets.
Tight transparent leaf/berry sprays for real Blender geometry, with opaque bark and fruit atlas.
"""
from PIL import Image,ImageDraw,ImageFilter
import math,random
import numpy as np
from pathlib import Path
import sys
p=Path(sys.argv[1]);p.mkdir(parents=True,exist_ok=True)
# natural colors; individual species archetypes, not exact taxonomic varieties
species=[
 ('Sea buckthorn',(126,148,113),(176,186,145),(224,135,43),'lance'),
 ('Vanilla orchid',(64,128,61),(137,171,91),(197,205,132),'oval'),
 ('Black pepper vine',(49,113,59),(126,158,72),(95,127,56),'heart'),
 ('Cinnamon',(72,123,60),(145,162,82),(158,96,59),'oval'),
 ('Clove',(55,113,61),(121,153,76),(161,78,67),'lance'),
 ('Nutmeg',(49,103,54),(113,144,70),(196,161,64),'oval'),
 ('Cardamom',(64,130,66),(146,173,90),(104,147,69),'lance'),
 ('Ginger',(72,140,63),(149,177,83),(151,168,65),'lance'),
 ('Turmeric',(75,126,59),(151,168,77),(197,124,163),'oval'),
 ('Saffron crocus',(58,112,53),(135,167,83),(160,124,193),'lance'),
]
S=256;Q=3
atlas=Image.new('RGBA',(2048,1024),(0,0,0,0))
def leaf(im,center,length,width,angle,col,shape,seed):
 r=random.Random(seed);d=ImageDraw.Draw(im);cx,cy=center;co,si=math.cos(angle),math.sin(angle)
 def pt(x,y):return (cx+x*co-y*si,cy+x*si+y*co)
 # Ginkgo leaf is a notched fan blade, not a generic elliptical leaf.
 if shape=='fan':
  fan=[pt(-length*.47,0)]
  for k in range(17):
   theta=-1.05+2.10*k/16;rad=length*(.67 if k in (7,8,9) else .81)
   fan.append(pt(-length*.47+rad*math.cos(theta),rad*math.sin(theta)*.82))
  base=tuple(max(0,min(255,c+r.randrange(-9,10))) for c in col);d.polygon(fan,fill=(*base,255))
  for k in range(0,17,3):d.line([fan[0],fan[k+1]],fill=(*(min(255,c+32) for c in base),180),width=max(1,int(length*.015)))
  return
 if shape=='round':
  pts=[pt(length*.50*math.cos(k*math.tau/20),width*.56*math.sin(k*math.tau/20)*(.96+.04*(k%2))) for k in range(20)];d.polygon(pts,fill=(*col,255));d.line([pt(-length*.46,0),pt(length*.40,0)],fill=(*(min(255,c+34) for c in col),180),width=max(1,int(length*.02)));return
 if shape=='palmatelobe':
  poly=[];n=40
  for k in range(n):
   th=k*math.tau/n;rr=(.76+.24*math.cos(5*(th-.2)))*length*.53
   poly.append(pt(rr*math.cos(th),rr*math.sin(th)))
  d.polygon(poly,fill=(*col,255))
  for k in range(0,n,8):d.line([pt(-length*.18,0),poly[k]],fill=(*(min(255,c+30) for c in col),180),width=max(1,int(length*.014)))
  return
 # Leaf silhouette on local x axis. Fine edges and natural asymmetry.
 pts=[]
 for side in [-1,1]:
  for i in (range(17) if side<0 else reversed(range(17))):
   t=i/16;shapev=math.sin(math.pi*t)**(.82 if shape in ('lance','pear') else .61)
   if shape=='pear':shapev*=1.24-.45*t
   if shape in ('lobed','hawthorn'):shapev*=.72+.28*abs(math.sin(math.pi*t*(5 if shape=='hawthorn' else 3)))
   elif shape=='serrated':shapev*=.87+.13*((i%2)*2-1)
   elif shape=='oval':shapev*=.94+.06*((i%2)*2-1)
   y=side*width*.50*shapev*(1+r.uniform(-.06,.06));pts.append(pt((t-.5)*length,y))
 base=tuple(max(0,min(255,c+r.randrange(-10,11))) for c in col)
 d.polygon(pts,fill=(*base,255))
 mid=tuple(min(255,int(c*1.25+10)) for c in base)
 d.line([pt(-length*.46,0),pt(length*.41,0)],fill=(*mid,180),width=max(1,int(length*.015)))
 for i in range(1,6):
  t=i/7
  yy=width*.32*math.sin(math.pi*t)
  for side in [-1,1]:d.line([pt((t-.52)*length,0),pt((t-.38)*length,side*yy)],fill=(*mid,100),width=max(1,int(length*.008)))
def fruit(im,x,y,r,col,kind,rng):
 d=ImageDraw.Draw(im)
 if kind==0:
  d.ellipse((x-r*.70,y-r*1.12,x+r*.70,y+r*1.12),fill=(*col,255))
  for j in range(9):
   yy=y-r*.88+j*r*.21;d.arc((x-r*.64,yy-r*.18,x+r*.64,yy+r*.20),0,180,fill=(80,56,30,255),width=max(1,int(r*.07)))
 elif kind==3:
  d.ellipse((x-r*.8,y-r,x+r*.8,y+r),fill=(*col,255))
  for dx in (-.25,.1,.35):d.line([(x+r*dx,y-r*.75),(x+r*dx*.6,y+r*.72)],fill=(99,74,39,255),width=max(1,int(r*.06)))
 elif kind==5:
  d.polygon([(x-r*.28,y-r),(x+r*.25,y-r),(x+r*.77,y+r*.48),(x+r*.30,y+r*.78),(x-r*.32,y+r*.78),(x-r*.75,y+r*.48)],fill=(*col,255));d.ellipse((x-r*.31,y+r*.62,x+r*.33,y+r*1.21),fill=(79,84,54,255))
 elif kind==8:
  d.ellipse((x-r*.76,y-r*1.08,x+r*.76,y+r*1.08),fill=(*col,255));d.line([(x,y-r*.85),(x,y+r*.83)],fill=(115,57,35,255),width=max(1,int(r*.07)))
 else:
  d.ellipse((x-r*.83,y-r*(1.12 if kind in (2,7) else .9),x+r*.83,y+r),fill=(*col,255))
 hi=tuple(min(255,int(c*1.28+18)) for c in col);d.ellipse((x-r*.42,y-r*.52,x-r*.05,y-r*.18),fill=(*hi,180))
def spray(i,with_fruit):
 name,green,light,fcol,shape=species[i];r=random.Random(218021+i*173);im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));d=ImageDraw.Draw(im)
 D=S*Q;cx,cy=D*.5,D*.88;end=(D*.49,D*.08)
 d.line([(cx,cy),end],fill=(112,89,56,255),width=4*Q)
 n=13 if i==0 else 8 if i==3 else 10 if i==4 else 7
 for j in range(n):
  t=(j+.35)/n;x=cx+(end[0]-cx)*t;y=cy+(end[1]-cy)*t;side=-1 if j%2 else 1
  ex=x+side*D*(.32+.055*math.sin(t*math.pi))*(1-.25*t);ey=y-D*(.065+.03*r.random())
  d.line([(x,y),(ex,ey)],fill=(116,90,61,255),width=2*Q)
  leaves=12 if i==0 else 7 if i==3 else 9 if i==4 else 7
  for k in range(leaves):
   f=(k+.5)/leaves;lx=x+(ex-x)*f;ly=y+(ey-y)*f
   ang=math.atan2(ey-y,ex-x)+(-1 if k%2 else 1)*r.uniform(.52,1.10)
   L=D*(.104 if i==0 else .16 if i==3 else .145 if i==4 else .176)*r.uniform(.80,1.17)
   W=L*(.33 if i==0 else .56 if i==4 else .69)
   col=green if k%3 else light
   if i==3 and (j+k)%13==0:col=(145,91,61) # copper-red young cinnamon flush
   if i==4 and (j+k)%11==0:col=(132,77,57) # clove reddish new flush
   leaf(im,(lx+math.cos(ang)*L*.41,ly+math.sin(ang)*L*.41),L,W,ang,col,shape,j*41+k)
   if i==3:
    # Cinnamon's characteristic prominent three longitudinal veins.
    for sn in (-1,1):
     d.line([(lx,ly),(lx+math.cos(ang+sn*.13)*L*.67,ly+math.sin(ang+sn*.13)*L*.67)],fill=(161,164,88,170),width=2*Q)
   if i==0 and with_fruit and k%2==0:
    # Small bright orange berries clustered along the branch axis.
    bx=lx+r.uniform(-.016,.016)*D;by=ly+D*.022;rr=D*.022
    for q in range(2):
     xx=bx+q*rr*.73;yy=by+q*rr*.27
     d.ellipse((xx-rr*.79,yy-rr,xx+rr*.79,yy+rr*.87),fill=(223+r.randrange(-13,14),133+r.randrange(-9,14),40+r.randrange(-8,10),255))
     d.ellipse((xx-rr*.50,yy-rr*.67,xx-rr*.08,yy-rr*.29),fill=(244,173,67,255))
  if not with_fruit:continue
  if i==3 and j%3==0:
   # Small dark ripe cinnamon berries in sprays, not detached spice bark.
   for k in range(3):fruit(im,ex+r.uniform(-.027,.027)*D,ey+r.uniform(-.025,.025)*D,D*.018,(78,68,66),2,r)
  elif i==4 and j%2==0:
   # Terminal clove bud clusters: pink/red rounded calyx heads on slender buds.
   for k in range(6):
    bx=ex+r.uniform(-.07,.07)*D;by=ey+r.uniform(-.06,.06)*D;rr=D*.024
    d.line([(ex,ey),(bx,by+rr*.8)],fill=(119,86,54,255),width=2*Q)
    d.polygon([(bx-rr*.43,by),(bx+rr*.42,by),(bx+rr*.29,by+rr*1.15),(bx-rr*.26,by+rr*1.15)],fill=(144,88,64,255))
    d.ellipse((bx-rr*.56,by-rr*.63,bx+rr*.56,by+rr*.31),fill=(178+r.randrange(-14,14),96+r.randrange(-8,9),79,255))
  elif i==5 and j%2==0:
   # Yellow/orange nutmeg fruit, some split along a dark seam revealing red mace.
   bx=ex+D*.018;by=ey+D*.036;rr=D*.044
   d.ellipse((bx-rr*.88,by-rr*1.12,bx+rr*.88,by+rr*1.08),fill=(195,158,64,255))
   d.ellipse((bx-rr*.55,by-rr*.75,bx-rr*.16,by-rr*.31),fill=(226,189,89,255))
   d.line([(bx,by-rr*.87),(bx-rr*.08,by),(bx+rr*.04,by+rr*.83)],fill=(128,84,45,255),width=3*Q)
   if j%4==0:
    d.polygon([(bx,by-rr*.68),(bx+rr*.32,by-rr*.12),(bx,by+rr*.71),(bx-rr*.30,by)],fill=(175,54,42,255))
    d.ellipse((bx-rr*.20,by-rr*.45,bx+rr*.15,by+rr*.40),fill=(100,55,39,255))
 return im.resize((S,S),Image.Resampling.LANCZOS)
# Only four woody species use masked sprays; live vine/herb geometry is opaque.
for i in (0,3,4,5):
 for index,im in [(i,spray(i,True)),(i+10,spray(i,False))]:atlas.paste(im,((index%8)*S,(index//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque atlas: species-specific leaf colors and veins, bark, pale orchid/ginger
# flowers or turmeric pink bracts (violet crocus), red saffron stigmas and pods.
rng=np.random.default_rng(218021);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(194,125,166),(74,133,65),(56,119,64),(121,88,56),(112,92,68),(123,102,74),(78,137,66),(77,144,64),(83,132,62),(64,117,58),(175,131,188),(198,71,43),(120,98,68),(126,153,65),(115,95,65),(207,213,155)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.0,(T,T));ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*1.5+np.cos(X*.046+Y*.18)*1.2
 if i==0:ridge+=np.sin(X*.12+np.sin(Y*.07))*4
 elif i in (3,4,5,12,14):
  ridge+=np.sin(X*.29+np.sin(Y*.019)*1.6)*8+np.sin(X*.14+np.sin(Y*.07)*1.1)*6
  if i==3:ridge+=np.sin(X*.08+Y*.012)*7
 elif i in (0,1,2,6,7,8,9):
  ridge+=np.exp(-((X-T*.5)/(T*.035))**2)*11
  dx=np.abs(X-T*.5);vein=np.abs(np.sin((Y-dx*.72)*.19));ridge+=np.exp(-(vein/.10)**2)*5*(1-dx/T)
  if i in (6,7,8):ridge+=np.sin(X*.33+Y*.025)*2.7
  if i==9:ridge+=np.exp(-((X-T*.5)/(T*.021))**2)*27
 elif i==10:
  rad=np.sqrt((X-T*.5)**2+(Y-T*.5)**2);ridge+=np.cos(X*.09+np.sin(Y*.074))*4-np.exp(-((X-T*.5)/(T*.046))**2)*9
 elif i==11:ridge+=np.sin(X*.15)*2
 elif i==13:ridge+=np.sin(X*.20)*4+np.cos(Y*.23)*2
 elif i==15:ridge+=np.sin(X*.07+np.sin(Y*.05))*3
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
