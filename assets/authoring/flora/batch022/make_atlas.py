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
 ('Basil',(76,143,64),(151,184,85),(215,210,177),'oval'),
 ('Oregano',(106,143,79),(162,172,104),(190,137,171),'oval'),
 ('Coriander',(83,145,65),(154,184,81),(218,218,184),'lobed'),
 ('Parsley',(52,125,56),(121,166,76),(171,180,93),'lobed'),
 ('Dill',(93,155,79),(156,189,110),(222,190,62),'lance'),
 ('Chili pepper',(59,123,62),(139,164,80),(185,45,32),'lance'),
 ('Bell pepper',(56,119,57),(138,161,85),(177,165,62),'oval'),
 ('Broccoli',(63,110,60),(116,149,89),(80,123,70),'ruffled'),
 ('Cauliflower',(79,130,86),(145,171,120),(219,214,171),'ruffled'),
 ('Brussels sprouts',(78,130,77),(142,167,103),(113,149,70),'ruffled'),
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
 # Only foliage surfaces for delicate culinary herbs use this shared cutout.
 name,green,light,fcol,shape=species[i];r=random.Random(230022+i*761);im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));d=ImageDraw.Draw(im)
 D=S*Q;cx,cy=D*.50,D*.89;end=(D*.50,D*.08)
 d.line([(cx,cy),end],fill=(112,144,70,255),width=3*Q)
 n=14 if i==4 else 9 if i==2 else 11
 for j in range(n):
  t=(j+.32)/n;y=cy+(end[1]-cy)*t;x=cx;side=(-1 if j%2 else 1);ex=x+side*D*(.34+.027*math.sin(math.pi*t))*(1-.47*t);ey=y-D*.09
  d.line([(x,y),(ex,ey)],fill=(111,142,68,255),width=2*Q)
  if i==4 or (i==2 and j>4):
   # Fine filiform dill and upper coriander: multiple pinnate branchlets.
   for k in range(15 if i==4 else 11):
    f=(k+.38)/(15 if i==4 else 11);lx=x+(ex-x)*f;ly=y+(ey-y)*f
    for sn in (-1,1):
     a=math.atan2(ey-y,ex-x)+sn*.86;L=D*(.095 if i==4 else .064)*(1-.40*f)
     xx=lx+math.cos(a)*L;yy=ly+math.sin(a)*L;d.line([(lx,ly),(xx,yy)],fill=(*(green if k%3 else light),255),width=2*Q)
     for q in range(5 if i==4 else 3):
      tt=(q+.4)/(5 if i==4 else 3);qx=lx+(xx-lx)*tt;qy=ly+(yy-ly)*tt
      for ss in (-1,1):
       b=a+ss*.91;L2=D*(.042 if i==4 else .031)*(1-.49*tt)
       d.line([(qx,qy),(qx+math.cos(b)*L2,qy+math.sin(b)*L2)],fill=(*(green if q%2 else light),255),width=2*Q)
  else:
   # Coriander lower flat lobes vs dark curly parsley tripinnate bunches.
   for k in range(10 if i==3 else 8):
    f=(k+.46)/(10 if i==3 else 8);lx=x+(ex-x)*f;ly=y+(ey-y)*f;ang=math.atan2(ey-y,ex-x)+(-1 if k%2 else 1)*r.uniform(.55,1.15)
    L=D*(.12 if i==3 else .15)*(1-.24*f)
    for sn in (-1,0,1):
     a=ang+sn*.64
     leaf(im,(lx+math.cos(a)*L*.39,ly+math.sin(a)*L*.39),L*.74,L*.58,a,green if k%3 else light,'lobed',i*139+j*39+k)
    if i==3:
     # Additional tightly curled lighter edge lobules, not coriander recolor.
     for q in range(5):
      a=ang+q*math.tau/5;xx=lx+math.cos(a)*L*.28;yy=ly+math.sin(a)*L*.28
      leaf(im,(xx,yy),L*.52,L*.46,a,light if q%2 else green,'serrated',j*43+k+q)
 return im.resize((S,S),Image.Resampling.LANCZOS)
for i in (2,3,4):
 for idx,im in [(i,spray(i,True)),(i+10,spray(i,False))]:atlas.paste(im,((idx%8)*S,(idx//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque atlas: species leaf veins and different fruit/head surface textures.
# Dark green broccoli floret buds, ivory granular cauliflower curd, orange-
# red long chili, contrasting golden-green blocky bell pepper, dry stalks.
rng=np.random.default_rng(230022);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(79,143,66),(105,141,78),(83,144,65),(54,126,57),(94,153,77),(58,124,62),(60,121,58),(64,110,54),(105,148,84),(84,133,81),(220,219,187),(225,189,54),(183,45,31),(167,159,45),(119,96,62),(218,211,173)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.0,(T,T));ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*1.5+np.cos(X*.046+Y*.18)*1.2
 if i in (7,15):
  # Repeated tiny compact florets without extra mesh divisions, eye-safe detail.
  step=8 if i==7 else 11
  for yy in range(0,T,step):
   for xx in range(0,T,step):
    x=xx+rng.uniform(-step*.35,step*.35);y=yy+rng.uniform(-step*.35,step*.35);r=rng.uniform(step*.19,step*.42)
    ridge+=np.exp(-((X-x)**2+(Y-y)**2)/(r*r))*rng.uniform(9,20)
    ridge-=np.exp(-((X-x-r*.65)**2+(Y-y+r*.55)**2)/(r*r*.6))*5
 elif i in (12,13):
  ridge+=np.sin(X*.10)*4+np.sin(X*.035+Y*.008)*3
  noise*=.48
 elif i==14:ridge+=np.sin(X*.31+np.sin(Y*.027)*1.5)*8
 elif i in (10,11):ridge+=np.sin(X*.09+Y*.12)*3
 else:
  ridge+=np.exp(-((X-T*.5)/(T*.035))**2)*12
  dx=np.abs(X-T*.5);vein=np.abs(np.sin((Y-dx*.78)*.19));ridge+=np.exp(-(vein/.105)**2)*7*(1-dx/T)
  if i==9:ridge+=np.cos(Y*.28+np.sin(X*.13))*2.7
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
