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
 ('Ryegrass',(88,140,62),(158,175,87),(143,150,75),'needle'),
 ('Switchgrass',(100,149,70),(166,178,102),(151,139,77),'needle'),
 ('Miscanthus',(99,144,77),(177,185,113),(190,179,148),'needle'),
 ('Jatropha',(65,125,64),(145,173,87),(142,163,75),'palmatelobe'),
 ('Eelgrass',(62,132,75),(128,171,95),(128,147,82),'lance'),
 ('Giant kelp',(131,110,58),(183,153,79),(151,130,69),'lance'),
 ('Spirulina culture',(38,99,84),(94,151,114),(105,131,75),'oval'),
 ('Hornwort',(81,139,64),(142,174,92),(126,151,72),'needle'),
 ('Water hyacinth',(65,126,59),(148,173,88),(157,130,192),'oval'),
 ('Taro',(53,117,67),(130,164,85),(146,165,95),'heart'),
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
def plume():
 # Dense but airy buff silver grass panicle; individually fine branching
 # awns, not an opaque wool ball. See-through around feather-like outline.
 D=S*Q;im=Image.new('RGBA',(D,D),(0,0,0,0));d=ImageDraw.Draw(im);r=random.Random(251024);cx,cy=D*.50,D*.91;tip=(D*.49,D*.07)
 d.line([(cx,cy),tip],fill=(155,141,103,255),width=3*Q)
 for j in range(21):
  t=(j+.42)/21;x=cx+(tip[0]-cx)*t;y=cy+(tip[1]-cy)*t;side=(-1 if j%2 else 1)
  ex=x+side*D*(.29+.05*math.sin(math.pi*t))*(1-.78*t);ey=y-D*.12
  d.line([(x,y),(ex,ey)],fill=(147,133,98,255),width=Q)
  for k in range(11):
   f=(k+.4)/11;lx=x+(ex-x)*f;ly=y+(ey-y)*f
   for side2 in (-1,1):
    a=math.atan2(ey-y,ex-x)+side2*.75;L=D*r.uniform(.045,.079)*(1-.35*f);xx=lx+math.cos(a)*L;yy=ly+math.sin(a)*L
    c=(r.randrange(176,216),r.randrange(164,200),r.randrange(134,172),255)
    d.line([(lx,ly),(xx,yy)],fill=c,width=Q)
    d.ellipse((xx-Q,yy-Q*1.7,xx+Q,yy+Q*1.7),fill=c)
 return im.resize((S,S),Image.Resampling.LANCZOS)
atlas.paste(plume(),((2%8)*S,(2//8)*S))
def culture(idx):
 # Macro-scale appearance of a concentrated microbial culture is fine
 # continuously distributed blue-green biomass, not visible giant filaments.
 # Irregular edges, tiny granular variation and no illustrative microbes.
 r=np.random.default_rng(251024+idx);Y,X=np.mgrid[:S,:S];xx=(X-S*.50)/(S*.5);yy=(Y-S*.5)/(S*.5)
 rad=np.sqrt(xx*xx+yy*yy);theta=np.arctan2(yy,xx);edge=.86+.035*np.sin(theta*5+.6)+.025*np.cos(theta*9+1.1)
 mask=np.clip((edge-rad)*25,0,1);noise=r.normal(0,1.9,(S,S));cloud=np.sin(X*.065+np.sin(Y*.04)*1.5)*5+np.cos(Y*.089+np.sin(X*.061)*1.4)*4
 density=(1 if idx==6 else .72 if idx==16 else .82);base=np.array((33,106,88) if idx==6 else (66,132,100) if idx==16 else (107,104,70))
 # Fine natural concentration changes, not oversized spirulina coils.
 grain=(r.random((S,S))>.82)*6
 rgb=np.clip(base[None,None,:]+(noise+cloud+grain)[:,:,None],0,255).astype(np.uint8)
 alpha=np.clip(mask*255*density,0,255).astype(np.uint8)
 return Image.fromarray(np.dstack((rgb,alpha)),'RGBA')
for idx in (6,16,26):atlas.paste(culture(idx),((idx%8)*S,(idx//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque plant surfaces: arching grasses, sea-ribbon blades, golden-brown
# kelp, aquatic leaf veins, tropical dark-green leaves and bark.
rng=np.random.default_rng(251024);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(87,142,62),(100,146,72),(109,151,82),(65,126,64),(65,133,77),(130,111,59),(43,102,84),(80,138,62),(68,127,64),(58,121,71),(159,130,189),(217,188,77),(119,97,66),(151,139,76),(116,99,66),(206,196,159)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.0,(T,T));ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*1.3+np.cos(X*.046+Y*.18)*1.1
 if i in (12,14):ridge+=np.sin(X*.29+np.sin(Y*.021)*1.5)*8
 elif i==13:
  ridge+=np.sin(X*.31+np.sin(Y*.095))*5+np.sin(Y*.36)*2
 elif i==5:
  # Laminated, leathery sea kelp blades with faint pigment undulations.
  ridge+=np.sin(X*.095+Y*.013)*5+np.sin(Y*.28+np.sin(X*.09)*1.8)*2.6
 elif i==10:
  ridge+=np.exp(-((X-T*.50)/(T*.06))**2)*18-np.sin(Y*.13)*3
 elif i in (0,1,2,4,7):
  ridge+=np.exp(-((X-T*.5)/(T*.035))**2)*(23 if i==2 else 11)
  ridge+=np.sin(X*.21+np.sin(Y*.035))*2
 else:
  ridge+=np.exp(-((X-T*.5)/(T*.035))**2)*12
  dx=np.abs(X-T*.5);vein=np.abs(np.sin((Y-dx*.74)*.20));ridge+=np.exp(-(vein/.105)**2)*6*(1-dx/T)
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
