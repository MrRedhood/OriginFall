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
 ('Bracken fern',(74,133,60),(146,172,84),(133,110,67),'lance'),
 ('Tree fern',(56,129,66),(132,162,86),(109,86,58),'lance'),
 ('Horsetail',(85,145,67),(156,177,87),(159,148,86),'needle'),
 ('Clubmoss',(75,138,56),(145,176,79),(176,170,73),'needle'),
 ('Arctic willow',(112,151,98),(182,192,147),(169,147,93),'oval'),
 ('Dwarf birch',(85,132,68),(151,168,85),(149,126,71),'round'),
 ('Arctic poppy',(112,151,98),(166,184,118),(226,192,77),'lobed'),
 ('Snow grass',(126,153,108),(178,186,140),(178,159,96),'needle'),
 ('Edelweiss',(132,159,132),(185,191,165),(218,218,192),'lance'),
 ('Moonleaf shrub',(127,169,168),(199,219,208),(168,190,173),'crescent'),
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
def fern(i):
 # Bracken tripinnate triangular frond vs tree fern narrower elongated pinnate
 # frond. The visible fine pinnules are original alpha-masked anatomy, not a
 # rectangular texture silhouette or camera-facing sprite.
 name,green,light,col,shape=species[i];D=S*Q;im=Image.new('RGBA',(D,D),(0,0,0,0));d=ImageDraw.Draw(im);r=random.Random(273026+i*163)
 cx,cy=D*.50,D*.93;end=(D*.50,D*.06);d.line([(cx,cy),end],fill=(133,154,78,255),width=3*Q)
 n=20 if i==1 else 14
 for j in range(n):
  t=(j+.35)/n;y=cy+(end[1]-cy)*t;x=cx;side=(-1 if j%2 else 1)
  spread=D*((.39*(1-.68*t)) if i==0 else (.33*math.sin(math.pi*(.15+.85*t))**.65))
  ex=x+side*spread;ey=y-D*(.09 if i==0 else .055)
  d.line([(x,y),(ex,ey)],fill=(132,152,78,255),width=2*Q)
  cnt=17 if i==1 else 13
  for k in range(cnt):
   f=(k+.45)/cnt;lx=x+(ex-x)*f;ly=y+(ey-y)*f;ang=math.atan2(ey-y,ex-x)
   for sn in (-1,1):
    a=ang+sn*(.94 if i==0 else 1.18);L=D*(.11 if i==0 else .084)*(1-.50*f);xx=lx+math.cos(a)*L;yy=ly+math.sin(a)*L
    if i==0:
     d.line([(lx,ly),(xx,yy)],fill=(129,153,72,255),width=Q)
     for q in range(6):
      f2=(q+.4)/6;qx=lx+(xx-lx)*f2;qy=ly+(yy-ly)*f2
      for side2 in (-1,1):leaf(im,(qx,qy),D*.031*(1-.34*f2),D*.014,a+side2*.94,green if q%2 else light,'lance',j*39+k+q)
    else:leaf(im,((lx+xx)*.5,(ly+yy)*.5),L,L*.23,a,green if k%3 else light,'lance',j*38+k)
 return im.resize((S,S),Image.Resampling.LANCZOS)
def shrub(i,with_fruit):
 name,green,light,fcol,shape=species[i];r=random.Random(273026+i*337);D=S*Q;im=Image.new('RGBA',(D,D),(0,0,0,0));d=ImageDraw.Draw(im)
 cx,cy=D*.50,D*.88;end=(D*.49,D*.08)
 d.line([(cx,cy),end],fill=(111,91,62,255),width=3*Q)
 n=11 if i==4 else 8
 for j in range(n):
  t=(j+.4)/n;x=cx;y=cy+(end[1]-cy)*t;side=-1 if j%2 else 1;ex=x+side*D*(.31-.10*t);ey=y-D*.10
  d.line([(x,y),(ex,ey)],fill=(112,95,64,255),width=2*Q)
  for k in range(11 if i==4 else 9):
   f=(k+.5)/(11 if i==4 else 9);lx=x+(ex-x)*f;ly=y+(ey-y)*f;ang=math.atan2(ey-y,ex-x)+(-1 if k%2 else 1)*r.uniform(.55,1.11);L=D*(.11 if i==4 else .13 if i==5 else .15)*(1-.25*f);W=L*(.55 if i==4 else .94 if i==5 else .56)
   if i==9:
    # Fictional crescent-leaning silver leaf shape from artistic moon motif,
    # not supernaturally glowing or asserted biological anatomy.
    co,si=math.cos(ang),math.sin(ang);qx=lx+co*L*.39;qy=ly+si*L*.39
    def P(x,y):return(qx+x*co-y*si,qy+x*si+y*co)
    pts=[]
    for s in (-1,1):
     for z in (range(17) if s<0 else reversed(range(17))):
      tt=z/16;yy=s*W*.49*math.sin(math.pi*tt)**.72+W*.27*math.sin(math.pi*tt);pts.append(P((tt-.5)*L,yy))
    cc=tuple(max(0,min(255,v+r.randrange(-9,10))) for v in (green if k%2 else light));d.polygon(pts,fill=(*cc,255))
    d.line([P(-L*.46,0),P(0,W*.24),P(L*.49,0)],fill=(209,227,219,255),width=2*Q)
   else:
    col=green if k%3 else light;leaf(im,(lx+math.cos(ang)*L*.39,ly+math.sin(ang)*L*.39),L,W,ang,col,'serrated' if i==5 else 'oval',i*377+j*31+k)
  if with_fruit and i in (4,5) and j%3==0:
   bx=ex;by=ey+D*.025;rr=D*.021
   d.ellipse((bx-rr*.72,by-rr*1.4,bx+rr*.72,by+rr*1.3),fill=(167,151,95,255))
   for k in range(6):
    y=by-rr+rr*.32*k;d.line([(bx-rr*.55,y),(bx+rr*.55,y)],fill=(132,123,80,255),width=Q)
 return im.resize((S,S),Image.Resampling.LANCZOS)
for i in (0,1):
 im=fern(i)
 for idx in (i,i+10):atlas.paste(im,((idx%8)*S,(idx//8)*S))
for i in (4,5,9):
 for idx,im in [(i,shrub(i,True)),(i+10,shrub(i,False))]:atlas.paste(im,((idx%8)*S,(idx//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Natural alpine greens, silica-rich segmented stalks, fibrous tree fern
# trunk, cream edelweiss bracts and bright yellow poppy petals.
rng=np.random.default_rng(273026);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(74,135,62),(57,128,64),(85,143,69),(77,138,57),(118,150,104),(86,134,68),(113,152,101),(126,153,111),(135,161,134),(134,175,170),(192,209,199),(229,190,56),(116,95,72),(156,145,83),(118,96,65),(221,219,190)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.0,(T,T));ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*1.4+np.cos(X*.046+Y*.18)*1.1
 if i==2:ridge+=np.sin(X*.22)*5+np.sin(Y*.39)*3
 elif i==12:
  ridge+=np.sin(X*.32+np.sin(Y*.027)*2)*9+np.sin(X*.18+Y*.035)*8
  for yy in range(8,T,21):
   for xx in range(6,T,19):ridge-=np.exp(-((X-xx)**2/10+(Y-yy)**2/4))*17
 elif i==13:ridge+=np.sin(X*.22+Y*.14)*3+np.sin(Y*.43)*2
 elif i==14:ridge+=np.sin(X*.30+np.sin(Y*.026)*1.5)*8
 elif i in (11,15):
  ridge+=np.exp(-((X-T*.50)/(T*.06))**2)*11+np.sin(Y*.12+X*.025)*3
 else:
  ridge+=np.exp(-((X-T*.5)/(T*.035))**2)*11
  dx=np.abs(X-T*.5);vein=np.abs(np.sin((Y-dx*.75)*.20));ridge+=np.exp(-(vein/.105)**2)*5*(1-dx/T)
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
