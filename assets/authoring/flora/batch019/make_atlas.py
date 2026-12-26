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
 ('Giant sequoia',(66,101,49),(121,145,75),(119,82,49),'needle'),
 ('Coast redwood',(42,98,61),(95,137,83),(111,76,47),'needle'),
 ('Red mangrove',(61,124,66),(145,172,97),(116,91,62),'oval'),
 ('Black mangrove',(89,127,92),(162,180,130),(147,111,58),'lance'),
 ('Alder',(83,126,61),(154,169,84),(105,76,42),'serrated'),
 ('Aspen',(117,159,65),(174,194,97),(139,115,65),'round'),
 ('Sycamore',(77,126,54),(153,172,81),(149,115,58),'palmatelobe'),
 ('Ginkgo',(111,154,63),(187,205,95),(168,138,62),'fan'),
 ('Jacaranda',(73,132,62),(151,172,90),(137,105,183),'compound'),
 ('Neem',(70,130,63),(149,170,96),(147,167,69),'pinnate'),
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
 name,green,light,fcol,shape=species[i];r=random.Random(190017+i*143);im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));d=ImageDraw.Draw(im)
 D=S*Q;cx,cy=D*.50,D*.87;end=(D*.49,D*.09)
 d.line([(cx,cy),end],fill=(103,81,50,255),width=4*Q)
 if shape=='needle':
  # Giant sequoia short awl-shaped scale sprays versus flat long coast redwood needles.
  n=20 if i==0 else 15
  for j in range(n):
   t=(j+.5)/n;y=cy+(end[1]-cy)*t;x=cx+r.uniform(-.02,.02)*D;side=(-1 if j%2 else 1)
   ex=x+D*side*(.30+.07*math.sin(t*math.pi))*(1-.45*t);ey=y-D*(.045 if i==0 else .09)
   d.line([(x,y),(ex,ey)],fill=(109,83,45,255),width=(3 if i==0 else 2)*Q)
   for k in range(21 if i==0 else 17):
    f=(k+.4)/(21 if i==0 else 17);lx=x+(ex-x)*f;ly=y+(ey-y)*f
    for sn in (-1,1):
     a=math.atan2(ey-y,ex-x)+sn*(.58 if i==0 else 1.14)
     L=D*(.052 if i==0 else .105)*r.uniform(.81,1.23);W=L*(.29 if i==0 else .15)
     leaf(im,(lx+math.cos(a)*L*.37,ly+math.sin(a)*L*.37),L,W,a,green if k%3 else light,'lance',j*41+k)
   if with_fruit and j in (4,9,14):fruit(im,ex,ey+D*.027,D*(.031 if i==0 else .018),fcol,0,r)
  return im.resize((S,S),Image.Resampling.LANCZOS)
 # Broadleaf trees: 8–11 branchlets, species-specific shape, overlapping layered leaves.
 n=11 if i in (8,9) else 8 if i in (2,3,4,5) else 6
 for j in range(n):
  t=(j+.45)/n;x=cx+(end[0]-cx)*t;y=cy+(end[1]-cy)*t;side=-1 if j%2 else 1
  ex=x+side*D*(.30+.06*math.sin(t*math.pi))*(1-.21*t);ey=y-D*(.08+.04*r.random())
  d.line([(x,y),(ex,ey)],fill=(103,81,50,255),width=2*Q)
  if i in (8,9):
   # Jacaranda bipinnate tiny leaflets and lavender tubular flowers; neem in contrast
   # is simply pinnate with pointed, serrated individual leaflets.
   if i==8:
    for k in range(9):
     f=(k+.5)/9;lx=x+(ex-x)*f;ly=y+(ey-y)*f
     for sn in (-1,1):
      a=math.atan2(ey-y,ex-x)+sn*.92;L=D*.089;xx=lx+math.cos(a)*L;yy=ly+math.sin(a)*L
      for q in range(6):
       f2=(q+.4)/6;qx=lx+(xx-lx)*f2;qy=ly+(yy-ly)*f2
       for sign in (-1,1):leaf(im,(qx,qy),D*.034,D*.014,a+sign*1.02,green if q%2 else light,'oval',i*199+j*24+q)
    if with_fruit:
     # Dense blossom sprays of shaded bell-shaped florets blend into fine foliage.
     for k in range(18):
      f=r.uniform(.40,1.08);bx=x+(ex-x)*f+r.uniform(-.07,.07)*D;by=y+(ey-y)*f+r.uniform(-.065,.065)*D;rr=D*r.uniform(.014,.028);ang=r.random()*math.tau
      c=(r.randrange(124,168),r.randrange(91,134),r.randrange(171,211))
      for q in range(5):
       a=ang+q*math.tau/5;px=bx+rr*.58*math.cos(a);py=by+rr*.58*math.sin(a)
       d.ellipse((px-rr*.57,py-rr*.57,px+rr*.57,py+rr*.57),fill=(*c,255))
      d.ellipse((bx-rr*.26,by-rr*.26,bx+rr*.26,by+rr*.26),fill=(191,160,220,255))
   else:
    for k in range(10):
     f=(k+.55)/10;lx=x+(ex-x)*f;ly=y+(ey-y)*f
     for sn in (-1,1):
      a=math.atan2(ey-y,ex-x)+sn*.77;L=D*.13*(1-.48*f)
      leaf(im,(lx+math.cos(a)*L*.40,ly+math.sin(a)*L*.40),L,L*.37,a,green if k%2 else light,'serrated',j*57+k)
    if with_fruit and j%3==0:fruit(im,ex,ey,D*.022,fcol,3,r)
   continue
  leaves=10 if i in (2,3) else 7 if i in (4,5) else 6
  for k in range(leaves):
    f=(k+.5)/leaves;lx=x+(ex-x)*f;ly=y+(ey-y)*f
    ang=math.atan2(ey-y,ex-x)+(-1 if k%2 else 1)*r.uniform(.50,1.1)
    L=D*(.17 if i in (6,7) else .12)*r.uniform(.84,1.16)
    W=L*(.46 if i==3 else .68 if i==2 else .95 if i in (5,6,7) else .78)
    leaf(im,(lx+math.cos(ang)*L*.38,ly+math.sin(ang)*L*.38),L,W,ang,green if k%3 else light,shape,i*330+j*29+k)
 if with_fruit and i in (2,4,6,7):
  # Small propagules, alder cone-like catkins, plane fruit, Ginkgo seed; no harvest interface.
  for j in (0,1,2):
   x=D*(.30+j*.18);y=D*(.44+j*.08)
   fruit(im,x,y,D*(.023 if i!=2 else .017),fcol,0 if i==4 else 2,r)
 return im.resize((S,S),Image.Resampling.LANCZOS)
for i in range(10):
 for index,im in [(i,spray(i,True)),(i+10,spray(i,False))]:atlas.paste(im,((index%8)*S,(index//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Ten distinct bark treatments: deep red fibrous, coast reddish brown,
# dark salinity-tolerant bark, pale aspen with black eyes, exfoliating plane,
# cork-lenticular alder, fissures, and neutral dry/cut wood.
rng=np.random.default_rng(190019);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(133,83,56),(116,70,46),(104,86,65),(112,105,87),(103,92,76),(183,186,169),(160,162,136),(125,124,101),(121,103,83),(104,93,70),(100,88,70),(140,123,91),(102,94,79),(143,124,96),(108,92,70),(185,153,104)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.7,(T,T))
 ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*2+np.cos(X*.046+Y*.18)*1.2
 if i in (0,1,7,8,9,14):
  # longitudinal fibrous grooves, occasional narrow cracks
  ridge+=np.sin(X*(.30 if i==0 else .42)+np.sin(Y*.019)*2)*12+np.sin(X*.14+np.sin(Y*.07)*1.1)*8
  ridge-=np.exp(-(np.sin(X*.18+np.sin(Y*.035)*1.6)/.18)**2)*16
 elif i in (2,3,4):
  ridge+=np.cos(X*.21+Y*.033)*7+np.sin(Y*.36+np.sin(X*.13))*3
  if i==4:ridge-=np.exp(-(np.sin(Y*.35+np.sin(X*.092))/.12)**2)*10
 elif i==5:
  ridge+=np.sin(X*.13+np.sin(Y*.05))*2
  for x,y in ((36,40),(143,79),(83,150),(162,176)):
   ridge-=np.exp(-((X-x)**2/75+(Y-y)**2/7))*80
 elif i==6:
  # exfoliating plane bark: irregular pale, ochre, olive-gray mottles.
  mask=np.sin(X*.041+np.sin(Y*.067)*1.6)+np.cos(Y*.048+np.sin(X*.09)*1.1)
  ridge+=np.where(mask>.63,31,np.where(mask<-.52,-25,3))
 elif i==15:
  rad=np.sqrt((X-T*.5)**2+(Y-T*.5)**2);ridge+=np.sin(rad*.40)*12
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
