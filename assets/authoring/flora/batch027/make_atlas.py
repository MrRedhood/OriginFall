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
 ('Ironroot tree',(53,105,61),(120,146,82),(131,104,65),'oval'),
 ('Mistcap reed',(111,154,113),(178,191,154),(172,164,127),'needle'),
 ('Starglass cactus',(95,158,145),(169,192,164),(190,145,84),'lance'),
 ('Glowfern',(67,149,120),(148,200,156),(111,170,133),'lance'),
 ('Stormbark cedar',(49,100,67),(110,146,96),(114,88,63),'needle'),
 ('Deepwater ribbonweed',(46,128,119),(119,169,156),(96,146,114),'lance'),
 ('Amberfruit vine',(73,124,61),(142,170,81),(211,147,55),'oval'),
 ('Ashflower bush',(111,140,112),(176,182,144),(210,141,85),'oval'),
 ('Frostsilk grass',(134,165,155),(196,205,188),(202,211,192),'needle'),
 ('Skyvine',(70,133,96),(143,179,130),(101,128,176),'lance'),
 ('Duskberry shrub',(55,110,81),(125,155,103),(87,77,139),'oval'),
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
def glowfern():
 # Faint green-blue fern leaf tissue and pale central veins. Canon specifies
 # subtle bioluminescent foliage; actual isolated emissive map built below.
 D=S*Q;im=Image.new('RGBA',(D,D),(0,0,0,0));d=ImageDraw.Draw(im);r=random.Random(283027);cx,cy=D*.5,D*.91;tip=(D*.50,D*.07)
 d.line([(cx,cy),tip],fill=(137,195,153,255),width=3*Q)
 for j in range(20):
  t=(j+.4)/20;x=cx;y=cy+(tip[1]-cy)*t;side=(-1 if j%2 else 1)
  spread=D*.34*(math.sin(math.pi*(.13+.87*t))**.65);ex=x+side*spread;ey=y-D*.075
  d.line([(x,y),(ex,ey)],fill=(140,195,151,255),width=2*Q)
  for k in range(12):
   f=(k+.40)/12;lx=x+(ex-x)*f;ly=y+(ey-y)*f;ang=math.atan2(ey-y,ex-x)
   for sn in (-1,1):
    a=ang+sn*.91;L=D*.102*(1-.46*f)
    leaf(im,(lx+math.cos(a)*L*.45,ly+math.sin(a)*L*.45),L,L*.37,a,(67,149,120) if k%3 else (154,202,153),'lance',j*37+k)
 return im.resize((S,S),Image.Resampling.LANCZOS)
def frostplume():
 D=S*Q;im=Image.new('RGBA',(D,D),(0,0,0,0));d=ImageDraw.Draw(im);r=random.Random(291027);cx,cy=D*.5,D*.91;tip=(D*.49,D*.08);d.line([(cx,cy),tip],fill=(175,190,173,255),width=3*Q)
 for j in range(22):
  t=(j+.4)/22;y=cy+(tip[1]-cy)*t;x=cx;side=-1 if j%2 else 1;ex=x+side*D*(.31*(1-.61*t));ey=y-D*.11
  d.line([(x,y),(ex,ey)],fill=(154,182,167,255),width=Q)
  for k in range(14):
   f=(k+.4)/14;lx=x+(ex-x)*f;ly=y+(ey-y)*f
   for sn in (-1,1):
    a=math.atan2(ey-y,ex-x)+sn*.78;L=D*r.uniform(.042,.074)*(1-.37*f);xx=lx+math.cos(a)*L;yy=ly+math.sin(a)*L;c=(r.randrange(179,218),r.randrange(194,226),r.randrange(180,211),255);d.line([(lx,ly),(xx,yy)],fill=c,width=Q)
 return im.resize((S,S),Image.Resampling.LANCZOS)
def shrub(i,with_fruit):
 name,green,light,fcol,shape=species[i];r=random.Random(283027+i*331);D=S*Q;im=Image.new('RGBA',(D,D),(0,0,0,0));d=ImageDraw.Draw(im)
 cx,cy=D*.50,D*.90;end=(D*.49,D*.08);d.line([(cx,cy),end],fill=(110,88,62,255),width=4*Q)
 n=15 if i==4 else 9
 for j in range(n):
  t=(j+.35)/n;x=cx;y=cy+(end[1]-cy)*t;side=-1 if j%2 else 1;ex=x+side*D*(.33-.11*t);ey=y-D*(.08+.02*r.random())
  d.line([(x,y),(ex,ey)],fill=(115,91,64,255),width=2*Q)
  if i==4:
   # Dense conifer-like scale/needle sprays on stormbark cedar.
   for k in range(20):
    f=(k+.42)/20;lx=x+(ex-x)*f;ly=y+(ey-y)*f
    for sn in (-1,1):
     a=math.atan2(ey-y,ex-x)+sn*1.01;L=D*.092*(1-.43*f);leaf(im,(lx+math.cos(a)*L*.41,ly+math.sin(a)*L*.41),L,L*.23,a,green if k%3 else light,'lance',j*43+k)
   continue
  for k in range(10):
   f=(k+.5)/10;lx=x+(ex-x)*f;ly=y+(ey-y)*f;ang=math.atan2(ey-y,ex-x)+(-1 if k%2 else 1)*r.uniform(.51,1.14);L=D*(.16 if i==0 else .128 if i==7 else .13)*(1-.23*f);W=L*(.67 if i!=7 else .59)
   leaf(im,(lx+math.cos(ang)*L*.40,ly+math.sin(ang)*L*.40),L,W,ang,green if k%3 else light,'serrated' if i==0 else 'oval',i*261+j*31+k)
  if with_fruit and i==7 and j%2==0:
   # Small fire-following nectar flowers represented warm peach/cream,
   # no ash particle, fire mechanic or invented harvesting rule.
   for k in range(4):
    bx=ex+r.uniform(-.045,.045)*D;by=ey+r.uniform(-.03,.03)*D;rr=D*.026
    for t2 in range(5):
     aa=t2*math.tau/5;xx=bx+rr*.6*math.cos(aa);yy=by+rr*.6*math.sin(aa);d.ellipse((xx-rr*.51,yy-rr*.51,xx+rr*.51,yy+rr*.51),fill=(213,149,90,255))
    d.ellipse((bx-rr*.28,by-rr*.28,bx+rr*.28,by+rr*.28),fill=(181,120,53,255))
  if with_fruit and i==10 and j%2==0:
   for k in range(4):
    bx=ex+r.uniform(-.04,.04)*D;by=ey+r.uniform(-.03,.03)*D;rr=D*.027
    d.ellipse((bx-rr,by-rr,bx+rr,by+rr),fill=(79+r.randrange(-8,9),66+r.randrange(-7,8),127+r.randrange(-8,9),255))
    d.ellipse((bx-rr*.63,by-rr*.61,bx-rr*.20,by-rr*.22),fill=(120,109,166,255))
 return im.resize((S,S),Image.Resampling.LANCZOS)
for i in (0,4,7,10):
 for idx,im in [(i,shrub(i,True)),(i+11,shrub(i,False))]:atlas.paste(im,((idx%8)*S,(idx//8)*S))
g=glowfern();atlas.paste(g,((3%8)*S,(3//8)*S));atlas.paste(g,((14%8)*S,(14//8)*S))
atlas.paste(frostplume(),((8%8)*S,(8//8)*S))
# Emission texture is black everywhere except mature Glowfern tile 3.
# Same Cutout material for whole pack; no other foliage samples nonblack.
a=np.asarray(g.getchannel('A'),dtype=np.float32)/255.;yy,xx=np.mgrid[:S,:S]
intensity=np.clip(a*(.78+.22*np.exp(-((xx-S*.5)/(S*.055))**2)),0,1)
emi=np.zeros((1024,2048,3),dtype=np.uint8);patch=(intensity[:,:,None]*np.array([79,174,112])[None,None,:]).astype(np.uint8);emi[:S,3*S:4*S]=patch
Image.fromarray(emi).save(p/'flora_emission.png',optimize=True)
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque color and microscopic exterior texture; natural-looking bark,
# waxy star-ribbed cactus, sea ribbons, seed heads, fiber and fruit surfaces.
rng=np.random.default_rng(283027);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(97,76,54),(112,154,112),(96,159,145),(76,145,111),(100,76,59),(53,129,118),(79,130,65),(111,140,112),(135,167,155),(74,135,98),(55,111,82),(210,148,62),(118,95,72),(164,151,112),(115,96,65),(83,78,139)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.0,(T,T));ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*1.3+np.cos(X*.046+Y*.18)*1.1
 if i in (0,4,12,14):
  ridge+=np.sin(X*.30+np.sin(Y*.021)*1.5)*10+np.sin(X*.14+np.sin(Y*.063))*7
  if i==4:ridge-=np.exp(-(np.sin(X*.14+np.sin(Y*.04)*1.4)/.17)**2)*12
 elif i==2:
  ridge+=np.sin(X*.12)*6+np.sin(X*.31+Y*.016)*3
  for x in (45,96,150):
   for y in range(11,190,22):ridge-=np.exp(-((X-x)**2/5+(Y-y)**2/6))*12
 elif i==5:ridge+=np.sin(X*.085+Y*.014)*5+np.sin(Y*.26+np.sin(X*.08))*2.8
 elif i in (11,15):ridge+=np.sin(X*.11+Y*.03)*3;noise*=.55
 elif i==13:ridge+=np.sin(X*.25+Y*.06)*3+np.cos(Y*.29)*2
 else:
  ridge+=np.exp(-((X-T*.5)/(T*.035))**2)*12
  dx=np.abs(X-T*.5);vein=np.abs(np.sin((Y-dx*.75)*.20));ridge+=np.exp(-(vein/.105)**2)*5*(1-dx/T)
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
