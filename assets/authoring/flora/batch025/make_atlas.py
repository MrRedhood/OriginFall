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
 ('Wild rice',(83,139,66),(152,176,87),(141,129,66),'needle'),
 ('Pitcher plant',(86,137,65),(153,174,86),(175,80,67),'oval'),
 ('Venus flytrap',(79,148,65),(154,180,80),(185,59,81),'oval'),
 ('Sundew',(103,148,59),(164,179,82),(168,59,78),'oval'),
 ('Orchid epiphyte',(63,125,71),(137,171,96),(218,190,212),'oval'),
 ('Bromeliad',(71,137,71),(154,176,92),(181,56,70),'lance'),
 ('Air plant',(133,159,143),(185,190,165),(163,105,178),'lance'),
 ('Moss cushion',(85,130,50),(145,164,75),(147,118,57),'needle'),
 ('Sphagnum moss',(109,150,73),(167,182,96),(150,116,64),'needle'),
 ('Liverwort',(60,128,65),(136,168,75),(151,158,78),'lobed'),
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
def sphagnum(idx):
 # Real-scale visual of clusters of radiating moss capitula. Individual
 # tiny leaf rosettes remain microscopic at gameplay scale, not giant plants.
 D=S*Q;im=Image.new('RGBA',(D,D),(0,0,0,0));d=ImageDraw.Draw(im);r=random.Random(263025+idx)
 for j in range(39):
  a=j*2.399;rr=D*(.04+.34*math.sqrt(j/38));cx=D*.50+rr*math.cos(a);cy=D*.50+rr*math.sin(a)
  rad=D*r.uniform(.042,.072);color=(149,124,79) if idx==28 else ((118,146,81) if j%6 else (153,151,77))
  if idx==18:color=(95,147,77)
  d.ellipse((cx-rad*.42,cy-rad*.42,cx+rad*.42,cy+rad*.42),fill=(*color,255))
  for k in range(11):
   b=a+k*math.tau/11;L=rad*r.uniform(.82,1.16);qx=cx+math.cos(b)*L*.47;qy=cy+math.sin(b)*L*.47
   col=tuple(max(0,min(255,v+r.randrange(-8,15))) for v in color)
   leaf(im,(qx,qy),L,rad*.33,b,col,'lance',j*47+k)
   if idx!=28 and k%3==0:
    d.line([(cx,cy),(cx+math.cos(b)*L*.90,cy+math.sin(b)*L*.90)],fill=(167,180,108,255),width=Q)
 return im.resize((S,S),Image.Resampling.LANCZOS)
for idx in (8,18,28):atlas.paste(sphagnum(idx),((idx%8)*S,(idx//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque botanical surfaces: carnivorous trap markings, narrow silver
# Tillandsia leaf texture, tiny moss leaf stipples and liverwort thallus pores.
rng=np.random.default_rng(263025);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(85,141,65),(107,144,69),(77,147,66),(149,90,68),(70,132,74),(79,143,72),(132,159,141),(87,130,53),(115,148,72),(64,129,69),(181,62,76),(161,87,151),(139,153,133),(137,127,67),(119,96,65),(222,193,212)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.0,(T,T));ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*1.4+np.cos(X*.046+Y*.18)*1.1
 if i==1:
  # Fine reddish speckled pitcher shell pigmentation, no illustration.
  for yy in range(6,T,15):
   for xx in range(6,T,15):
    x=xx+rng.uniform(-5,5);y=yy+rng.uniform(-5,5);d=(X-x)**2+(Y-y)**2;ridge-=np.exp(-d/rng.uniform(4,12))*15
 elif i==3:
  ridge+=np.sin(X*.17+np.sin(Y*.15))*4
 elif i in (7,8,9):
  for yy in range(0,T,9):
   for xx in range(0,T,9):
    x=xx+rng.uniform(-3,3);y=yy+rng.uniform(-3,3);d=(X-x)**2+(Y-y)**2
    ridge+=np.exp(-d/rng.uniform(5,12))*(22 if i==7 else 12)
    if i==9:ridge-=np.exp(-d/2.0)*12
  if i==7:ridge+=np.sin(X*.11+np.sin(Y*.13)*1.4)*12+np.cos(Y*.12+X*.04)*9
 elif i==14:ridge+=np.sin(X*.30+np.sin(Y*.026)*1.5)*8
 elif i in (10,11,15):
  ridge+=np.exp(-((X-T*.50)/(T*.07))**2)*10+np.sin(Y*.14+X*.017)*3
 elif i==12:ridge+=np.sin(X*.17)*3
 else:
  ridge+=np.exp(-((X-T*.5)/(T*.035))**2)*12
  dx=np.abs(X-T*.5);vein=np.abs(np.sin((Y-dx*.75)*.20));ridge+=np.exp(-(vein/.105)**2)*5*(1-dx/T)
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 if i==1:
  spot=(np.abs(np.sin(X*.26+np.sin(Y*.14)*1.4))*np.abs(np.cos(Y*.29+np.sin(X*.07)))>.90)
  data=np.clip(data.astype(np.int16)+spot[:,:,None]*np.array([35,-22,-10]),0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
