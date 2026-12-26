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
 ('Sandalwood',(68,113,58),(133,154,80),(75,47,68),'oval'),
 ('Common reed',(97,131,61),(154,161,88),(158,132,84),'lance'),
 ('Papyrus',(74,127,55),(143,168,75),(115,91,49),'lance'),
 ('Bulrush',(82,125,58),(142,156,82),(114,89,53),'lance'),
 ('Sedge',(87,133,56),(146,172,84),(146,116,67),'lance'),
 ('Water lily',(68,113,66),(143,160,89),(218,210,165),'oval'),
 ('Lotus',(82,133,77),(151,179,118),(190,128,153),'oval'),
 ('Kelp',(129,115,62),(155,132,63),(104,83,43),'lance'),
 ('Nori',(104,72,74),(141,80,75),(96,52,62),'ruffled'),
 ('Dulse',(134,66,77),(159,93,85),(103,48,63),'lobed'),
]
S=256;Q=3
atlas=Image.new('RGBA',(2048,1024),(0,0,0,0))
def leaf(im,center,length,width,angle,col,shape,seed):
 r=random.Random(seed);d=ImageDraw.Draw(im);cx,cy=center;co,si=math.cos(angle),math.sin(angle)
 def pt(x,y):return (cx+x*co-y*si,cy+x*si+y*co)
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
 name,green,light,fcol,shape=species[i];light=tuple(int(.84*g+.16*l) for g,l in zip(green,light));r=random.Random(1000+i*311);im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));d=ImageDraw.Draw(im)
 if i==1:
  center=(S*Q*.5,S*Q*.86);d.line([center,(S*Q*.55,S*Q*.10)],fill=(130,109,68,255),width=5*Q)
  for j in range(17):
   t=(j+.5)/17;x=center[0]+S*Q*.05*t;y=center[1]-S*Q*.74*t
   for sn in (-1,1):
    end=(x+sn*S*Q*(.30-.17*t),y-S*Q*(.12+.07*r.random()))
    d.line([(x,y),end],fill=(133,115,77,255),width=2*Q)
    for k in range(9):
     f=k/9;xx=x+(end[0]-x)*f;yy=y+(end[1]-y)*f
     leaf(im,(xx,yy),S*Q*.08,S*Q*.024,-.7 if sn>0 else -2.4,(155+j%3*8,135+j%3*6,96+j%3*7),'lance',j*19+k)
  return im.resize((S,S),Image.Resampling.LANCZOS)
 if shape=='frond':
  # One strongly arched pinnate palm frond, neutral leaf color, fine rachis.
  pp=[];base=(S*Q*.07,S*Q*.78)
  for k in range(21):
   t=k/20;pp.append((base[0]+t*S*Q*.84,base[1]-S*Q*(.55*math.sin(t*math.pi*.83))))
  d.line(pp,fill=(132,151,71,255),width=3*Q)
  for k in range(2,20):
   t=k/20;x,y=pp[k];span=S*Q*.27*math.sin(math.pi*t)**.65
   for side in [-1,1]:
    end=(x+S*Q*.11,y+side*span);a=math.atan2(end[1]-y,end[0]-x)
    leaf(im,((x+end[0])/2,(y+end[1])/2),math.hypot(end[0]-x,end[1]-y),S*Q*.044,a,green if k%2 else light,'lance',i*711+k)
  return im.resize((S,S),Image.Resampling.LANCZOS)
 if shape=='needle':
  # Dense, layered short conifer branchlets. Needle profiles distinct between
  # longer Scots pine bundles and shorter spruce single-needle sprays.
  cx,cy=S*Q*.50,S*Q*.86;end=(S*Q*.51,S*Q*.10)
  d.line([(cx,cy),end],fill=(106,79,43,255),width=4*Q)
  for j in range(17):
   t=(j+.5)/17;x=cx+(end[0]-cx)*t;y=cy+(end[1]-cy)*t;side=(-1 if j%2 else 1)
   xx=x+S*Q*side*(.30+.045*math.sin(t*math.pi))*(1-.38*t);yy=y-S*Q*.09
   d.line([(x,y),(xx,yy)],fill=(96,71,43,255),width=2*Q)
   for k in range(19):
    f=(k+.5)/19;lx=x+(xx-x)*f;ly=y+(yy-y)*f
    for sn in (-1,1):
     a=math.atan2(yy-y,xx-x)+sn*r.uniform(.44,1.38);L=S*Q*r.uniform(.074,.125) if i==2 else S*Q*r.uniform(.056,.093)
     d.line([(lx,ly),(lx+math.cos(a)*L,ly+math.sin(a)*L)],fill=(*(green if k%2 else light),255),width=3*Q)
   if with_fruit and j in (4,10):fruit(im,xx,yy+S*Q*.045,S*Q*.035,fcol,0,r)
  return im.resize((S,S),Image.Resampling.LANCZOS)
 # Twigs arch from a central origin into three/five laterals. Species silhouette varied.
 cx,cy=S*Q*.49,S*Q*.77;end=(S*Q*.53,S*Q*.13);bcol=(102,78,43,255)
 d.line([(cx,cy),(S*Q*.46,S*Q*.50),end],fill=bcol,width=4*Q)
 n=8 if i>=4 else 5 if i==3 else 6
 for j in range(n):
  t=(j+.4)/n;x=cx+(end[0]-cx)*t;y=cy+(end[1]-cy)*t
  side=-1 if j%2==0 else 1
  spread=S*Q*(.24+.10*math.sin(t*math.pi));xx=x+side*spread;yy=y-S*Q*(.05+.10*r.random())
  d.line([(x,y),(xx,yy)],fill=bcol,width=2*Q)
  leaves=18 if i in (3,4,5,6,7) else 12 if i>=4 else 10
  for k in range(leaves):
   f=(k+.55)/leaves;lx=x+(xx-x)*f;ly=y+(yy-y)*f
   angle=math.atan2(yy-y,xx-x)+(-1 if k%2 else 1)*r.uniform(.25,1.1)
   L=S*Q*(.125 if i in (3,4,5,6,7) else .14 if i>=4 else .11)*r.uniform(.84,1.17)
   W=L*(.62 if shape in ('lance','pear') else .80)
   leaf(im,(lx+math.cos(angle)*L*.2,ly+math.sin(angle)*L*.2),L,W,angle,green if k%2 else light,shape,i*533+j*27+k)
  if with_fruit and (j%2==0 or i in (3,4,5,6,7,8,9)):
   count=2 if i in (0,1,2,4,7) else 1
   for k in range(count):
    rx=x+(xx-x)*.73+r.uniform(-.045,.045)*S*Q;ry=y+(yy-y)*.73+r.uniform(.005,.07)*S*Q
    rr=S*Q*(.047 if i in (3,4,7,8) else .032 if i in (5,6) else .022)
    fruit(im,rx,ry,rr,fcol,i,r)
 leaf(im,end,S*Q*.11,S*Q*.062,-math.pi/2,light,shape,3000+i)
 return im.resize((S,S),Image.Resampling.LANCZOS)
for i in range(10):
 for index,im in [(i,spray(i,True)),(i+10,spray(i,False))]:
  atlas.paste(im,((index%8)*S,(index//8)*S))
 im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));leaf(im,(S*Q/2,S*Q/2),S*Q*.87,S*Q*.26 if i==9 else S*Q*.60,0,species[i][1],species[i][4],900+i)
 if i==0:im=spray(i,False).resize((S*Q,S*Q),Image.Resampling.LANCZOS)
 atlas.paste(im.resize((S,S),Image.Resampling.LANCZOS),(((i+20)%8)*S,((i+20)//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque material texture atlas: four bark surface grades, ten muted fruit skin colors,
# dry twig and fresh cut wood. Generate tiny pore/ridge variations reproducibly.
rng=np.random.default_rng(20261226);T=128;opaque=np.ones((512,512,3),dtype=np.uint8)
palette=[x[1] for x in species]+[(117,101,78),(132,102,62),(224,218,195),(189,123,148),(105,84,53),(145,148,83)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.2,(T,T))
 ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*2+np.cos(X*.046+Y*.18)*1.2
 if i<10:
  ridge+=np.exp(-((X-T*.5)/(T*.035))**2)*10
  # Fine oblique repeated veins and subtle cellular surface, shared across geometry.
  dx=np.abs(X-T*.5);vein=np.abs(np.sin((Y-dx*.72)*.21))
  ridge+=np.exp(-(vein/.09)**2)*4.2*(1-dx/T)
  ridge+=np.sin(X*.41+Y*.33)*.7
  if i in (1,2,3):ridge+=np.sin(X*.54)*2.5
  if i in (5,6):
   rad=np.sqrt((X-T*.5)**2+(Y-T*.5)**2);ang=np.arctan2(Y-T*.5,X-T*.5)
   ridge+=np.exp(-(np.sin(ang*(11 if i==5 else 14))/.13)**2)*5*(1-np.minimum(1,rad/T))
   ridge+=np.cos(rad*.36+ang*3)*1.2
  if i in (7,8,9):ridge+=np.sin(X*.38+np.sin(Y*.18)*2.6)*3.5+np.sin(Y*.38+X*.27)*1.8
  if i==4:ridge+=np.cos(np.sqrt((X-T*.5)**2+(Y-T*.65)**2)*.26)*2.7
 if i==10:
  ridge+=3.8*np.abs(np.sin((X+Y)*.23)*np.sin((X-Y)*.23))
 if i==10:ridge+=np.sin(Y*.38+np.sin(X*.019)*2)*9+np.cos(Y*.81+X*.07)*4
 if i==11:ridge+=np.sin(X*.48+Y*.037)*8
 if i==14:ridge+=np.sin(X*.55+Y*.12)*8
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=92)
print('Atlas created',atlas.size)
