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
 ('Asparagus',(88,142,67),(157,182,95),(145,158,82),'needle'),
 ('Artichoke',(112,150,126),(172,185,144),(118,107,74),'lobed'),
 ('Celery',(76,133,63),(147,178,86),(161,187,99),'lobed'),
 ('Rhubarb',(81,139,72),(147,175,90),(164,71,81),'heart'),
 ('Triticale',(121,151,73),(175,189,111),(179,151,80),'needle'),
 ('Fonio',(101,147,65),(165,179,91),(154,145,83),'needle'),
 ('Alfalfa',(77,140,71),(147,172,95),(143,112,181),'oval'),
 ('Red clover',(83,143,65),(154,178,84),(177,91,132),'oval'),
 ('White clover',(86,143,67),(154,178,83),(225,217,189),'oval'),
 ('Timothy grass',(97,146,74),(165,181,101),(142,148,83),'needle'),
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
 # Fine airy asparagus cladodes and celery dissected compound leaf sprays.
 name,green,light,fcol,shape=species[i];r=random.Random(241023+i*733);im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));d=ImageDraw.Draw(im)
 D=S*Q;cx,cy=D*.5,D*.90;end=(D*.49,D*.08);d.line([(cx,cy),end],fill=(118,146,76,255),width=3*Q)
 if i==0:
  for j in range(13):
   t=(j+.4)/13;x=cx+(end[0]-cx)*t;y=cy+(end[1]-cy)*t;side=(-1 if j%2 else 1)
   ex=x+side*D*(.34+.04*math.sin(math.pi*t))*(1-.48*t);ey=y-D*.09
   d.line([(x,y),(ex,ey)],fill=(118,146,75,255),width=2*Q)
   for k in range(11):
    f=(k+.4)/11;lx=x+(ex-x)*f;ly=y+(ey-y)*f
    for side2 in (-1,1):
     a=math.atan2(ey-y,ex-x)+side2*.96;L=D*.075*(1-.49*f);xx=lx+math.cos(a)*L;yy=ly+math.sin(a)*L
     d.line([(lx,ly),(xx,yy)],fill=(*(green if k%2 else light),255),width=Q)
     for q in range(3):
      t2=(q+.4)/3;qx=lx+(xx-lx)*t2;qy=ly+(yy-ly)*t2
      for sn in (-1,1):
       b=a+sn*.90;le=D*.028*(1-.39*t2);d.line([(qx,qy),(qx+math.cos(b)*le,qy+math.sin(b)*le)],fill=(*(green if q%2 else light),255),width=Q)
 else:
  # Celery broad compound leaflets, crenate/lobed margins; visible pale rachis.
  for j in range(8):
   t=(j+.4)/8;x=cx;y=cy+(end[1]-cy)*t;side=-1 if j%2==0 else 1;ex=x+side*D*(.35-.12*t);ey=y-D*.13
   d.line([(x,y),(ex,ey)],fill=(135,163,82,255),width=3*Q)
   for k in range(7):
    f=(k+.5)/7;lx=x+(ex-x)*f;ly=y+(ey-y)*f;ang=math.atan2(ey-y,ex-x)+(-1 if k%2 else 1)*.91;L=D*.16*(1-.21*f)
    for sn in (-1,0,1):
     a=ang+sn*.56;leaf(im,(lx+math.cos(a)*L*.36,ly+math.sin(a)*L*.36),L*.81,L*.58,a,green if k%3 else light,'lobed',j*35+k)
 return im.resize((S,S),Image.Resampling.LANCZOS)
for i in (0,2):
 for idx,im in [(i,spray(i,True)),(i+10,spray(i,False))]:atlas.paste(im,((idx%8)*S,(idx//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Botanical exterior texture tiles, clover light chevrons, petiole scarlet,
# grain/grass head stipple, textured overlapping artichoke leaf/bud scales.
rng=np.random.default_rng(241023);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(90,142,66),(112,147,122),(151,179,92),(162,70,79),(118,151,72),(99,144,68),(76,139,65),(83,142,67),(87,143,64),(96,146,73),(140,107,180),(182,92,134),(69,128,69),(160,153,82),(119,97,66),(220,217,187)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.1,(T,T));ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*1.6+np.cos(X*.046+Y*.18)*1.1
 if i in (10,11,15):
  for yy in range(0,T,12):
   for xx in range(0,T,12):
    x=xx+rng.uniform(-3,3);y=yy+rng.uniform(-3,3);r=rng.uniform(2.2,5.2)
    ridge+=np.exp(-((X-x)**2+(Y-y)**2)/(r*r))*rng.uniform(8,17)
 elif i==13:
  # Dense spikelet scale/seed surface; tiny elongated ridges and pore stipple.
  ridge+=np.cos(X*.29+np.sin(Y*.24)*1.2)*6+np.sin(Y*.41+np.sin(X*.09))*4
  for yy in range(8,T,18):
   for xx in range(8,T,19):ridge+=np.exp(-((X-xx)**2/14+(Y-yy)**2/28))*8
 elif i in (2,3):
  ridge+=np.sin(X*.15)*6+np.sin(X*.37)*2
 elif i==14:ridge+=np.sin(X*.29+np.sin(Y*.021)*1.5)*8
 else:
  ridge+=np.exp(-((X-T*.5)/(T*.038))**2)*12
  dx=np.abs(X-T*.5);vein=np.abs(np.sin((Y-dx*.73)*.20));ridge+=np.exp(-(vein/.105)**2)*5*(1-dx/T)
  if i in (7,8):
   # Clover V-mark follows longitudinal leaf midrib; pale and diffuse.
   desired=T*.56+np.abs(X-T*.50)*.65
   ridge+=np.exp(-((Y-desired)/(T*.045))**2)*34*(1-np.minimum(1,np.abs(X-T*.5)/(T*.42)))
  if i==12:ridge+=np.sin(X*.16+Y*.11)*2.3
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
