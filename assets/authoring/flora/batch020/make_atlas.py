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
 ('Moringa',(90,143,67),(157,180,95),(129,112,63),'compound'),
 ('Avocado',(54,108,56),(119,149,76),(82,113,45),'oval'),
 ('Papaya',(73,137,62),(159,179,84),(151,176,88),'palmatelobe'),
 ('Dragon fruit',(54,130,87),(98,171,116),(181,51,110),'lance'),
 ('Saguaro',(76,128,76),(122,159,107),(157,53,71),'needle'),
 ('Agave',(111,150,139),(174,181,164),(149,129,79),'lance'),
 ('Gorse',(63,112,52),(123,152,73),(233,185,41),'lance'),
 ('Creosote',(91,128,53),(150,169,67),(223,185,53),'oval'),
 ('Sagebrush',(139,151,122),(186,190,162),(155,141,92),'lobed'),
 ('Heather',(81,110,68),(147,159,97),(182,108,163),'needle'),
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
 name,green,light,fcol,shape=species[i];r=random.Random(203020+i*173);im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));d=ImageDraw.Draw(im)
 D=S*Q;cx,cy=D*.50,D*.90;end=(D*.49,D*.08)
 d.line([(cx,cy),end],fill=(118,96,57,255),width=3*Q)
 if i==9:
  # Vertical pink bell clusters densely packed on many tiny needle-like leaflets.
  for j in range(12):
   t=(j+.3)/12;y=cy+(end[1]-cy)*t;x=cx;side=(-1 if j%2 else 1)
   ex=x+side*D*(.27+.085*math.sin(math.pi*t))*(1-.4*t);ey=y-D*.16
   d.line([(x,y),(ex,ey)],fill=(117,95,60,255),width=2*Q)
   for k in range(20):
    f=(k+.3)/20;lx=x+(ex-x)*f;ly=y+(ey-y)*f
    for sn in (-1,1):
     a=math.atan2(ey-y,ex-x)+sn*.85
     leaf(im,(lx+math.cos(a)*D*.018,ly+math.sin(a)*D*.018),D*.051,D*.025,a,green if k%2 else light,'lance',j*31+k)
    if with_fruit and k>7:
     bx=lx+r.uniform(-.024,.024)*D;by=ly+r.uniform(-.021,.021)*D;rr=D*r.uniform(.012,.023)
     c=(r.randrange(153,197),r.randrange(91,145),r.randrange(143,183))
     d.ellipse((bx-rr*.75,by-rr,bx+rr*.75,by+rr*.76),fill=(*c,255))
     d.ellipse((bx-rr*.41,by+rr*.27,bx+rr*.41,by+rr*.83),fill=(218,160,196,255))
  return im.resize((S,S),Image.Resampling.LANCZOS)
 n=12 if i==0 else 11 if i==6 else 9 if i in (1,7,8) else 6
 for j in range(n):
  t=(j+.45)/n;x=cx+(end[0]-cx)*t;y=cy+(end[1]-cy)*t;side=-1 if j%2 else 1
  ex=x+side*D*(.31+.055*math.sin(t*math.pi))*(1-.25*t);ey=y-D*(.075+.05*r.random())
  d.line([(x,y),(ex,ey)],fill=(109,88,54,255),width=2*Q)
  if i==0:
   # Fine tripinnate compound leaf sprays with rounded tiny individual leaflets.
   for k in range(9):
    f=(k+.5)/9;lx=x+(ex-x)*f;ly=y+(ey-y)*f
    for sn in (-1,1):
     a=math.atan2(ey-y,ex-x)+sn*.92;L=D*.090;xx=lx+math.cos(a)*L;yy=ly+math.sin(a)*L
     for q in range(5):
      f2=(q+.45)/5;qx=lx+(xx-lx)*f2;qy=ly+(yy-ly)*f2
      for sign in (-1,1):leaf(im,(qx,qy),D*.038,D*.024,a+sign*.99,green if q%2 else light,'oval',i*293+j*25+q)
   if with_fruit and j%4==0:
    # Long thin pendant moringa pods with natural brownish-green grooves.
    for k in range(2):
     bx=ex+(k-.5)*D*.055;by=ey
     d.line([(bx,by),(bx+D*.035,by+D*.25)],fill=(118,133,58,255),width=7*Q)
     d.line([(bx+2*Q,by),(bx+D*.034+2*Q,by+D*.25)],fill=(169,158,87,255),width=Q)
   continue
  if i==6:
   # Dense thorny evergreen needle sprays and golden pea-shaped flowers.
   for k in range(17):
    f=(k+.35)/17;lx=x+(ex-x)*f;ly=y+(ey-y)*f
    for sn in (-1,1):
     a=math.atan2(ey-y,ex-x)+sn*.82;L=D*(.072+.035*(1-f));leaf(im,(lx+math.cos(a)*L*.45,ly+math.sin(a)*L*.45),L,L*.15,a,green if k%3 else light,'lance',j*43+k)
    if with_fruit and k in (5,9,13,16):
     bx=lx+r.uniform(-.021,.021)*D;by=ly+r.uniform(-.025,.025)*D;rr=D*.035;ang=r.random()*math.tau
     u=(math.cos(ang),math.sin(ang));v=(-u[1],u[0])
     def P(x,y):return (bx+x*u[0]+y*v[0],by+x*u[1]+y*v[1])
     d.polygon([P(-rr*.55,0),P(-rr*.10,-rr*.68),P(rr*.54,-rr*.61),P(rr*.90,0),P(rr*.51,rr*.58),P(-rr*.18,rr*.49)],fill=(236,187,42,255))
     d.ellipse((bx-rr*.25,by-rr*.25,bx+rr*.25,by+rr*.25),fill=(178,128,40,255))
   continue
  leaves=8 if i==1 else 11 if i in (7,8) else 7
  for k in range(leaves):
   f=(k+.5)/leaves;lx=x+(ex-x)*f;ly=y+(ey-y)*f
   ang=math.atan2(ey-y,ex-x)+(-1 if k%2 else 1)*r.uniform(.5,1.17)
   L=D*(.16 if i==1 else .085 if i==7 else .095 if i==8 else .12)*r.uniform(.84,1.16)
   W=L*(.56 if i==1 else .50 if i==7 else .42 if i==8 else .65)
   if i==7:
    # Creosote leaf pair at the joint, not a single generic leaf.
    for sn in (-1,1):leaf(im,(lx+math.cos(ang+sn*.46)*L*.39,ly+math.sin(ang+sn*.46)*L*.39),L,W,ang+sn*.46,green if k%3 else light,'oval',j*47+k)
   elif i==8:
    # Three shallow distal lobes, fine silvery coloration and fuzzy pale veins.
    leaf(im,(lx+math.cos(ang)*L*.39,ly+math.sin(ang)*L*.39),L,W,ang,green if k%3 else light,'lobed',j*47+k)
   else:leaf(im,(lx+math.cos(ang)*L*.39,ly+math.sin(ang)*L*.39),L,W,ang,green if k%3 else light,shape,j*47+k)
  if with_fruit and i==1 and j%2==0:
   bx=ex;by=ey+D*.035;rr=D*.039
   d.ellipse((bx-rr*.65,by-rr*.9,bx+rr*.65,by+rr*.6),fill=(85,116,50,255));d.ellipse((bx-rr*.87,by-rr*.2,bx+rr*.87,by+rr*1.25),fill=(91,124,55,255))
   for q in range(22):
    xx=bx+r.uniform(-.49,.49)*rr;yy=by+r.uniform(-.1,1)*rr;d.ellipse((xx-1,yy-1,xx+1,yy+1),fill=(58,90,44,255))
  elif with_fruit and i==7 and j%2==0:
   for k in range(2):
    bx=ex+r.uniform(-.03,.03)*D;by=ey+r.uniform(-.03,.03)*D;rr=D*.024
    for q in range(5):
     aa=q*math.tau/5;xx=bx+rr*.55*math.cos(aa);yy=by+rr*.55*math.sin(aa);d.ellipse((xx-rr*.52,yy-rr*.52,xx+rr*.52,yy+rr*.52),fill=(224,186,54,255))
    d.ellipse((bx-rr*.25,by-rr*.25,bx+rr*.25,by+rr*.25),fill=(167,120,38,255))
 return im.resize((S,S),Image.Resampling.LANCZOS)
# Only six tree/shrub rows use foliage cutout; other tiles are retained
# as neutral reserved atlas space, avoiding duplicate unused texture details.
for i in (0,1,6,7,8,9):
 for index,im in [(i,spray(i,True)),(i+10,spray(i,False))]:atlas.paste(im,((index%8)*S,(index//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque tiles represent plant flesh, trunk scars, waxy ribs/veins/pore detail,
# thorny shrub, dragon-fruit skin with bract striation, dry/cut biomass.
rng=np.random.default_rng(203020);T=192;opaque=np.ones((T*4,T*4,3),dtype=np.uint8)
palette=[(88,122,65),(59,108,54),(156,142,112),(66,135,83),(78,130,77),(115,150,137),(102,154,81),(89,126,56),(142,153,122),(94,114,71),(179,53,103),(79,141,67),(129,114,87),(173,176,91),(121,100,68),(183,155,108)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,2.0,(T,T));ridge=np.sin(X*.22+np.sin(Y*.028)*2.5)*1.5+np.cos(X*.046+Y*.18)*1.2
 if i==2:
  # Papaya petiole scars wrap around trunk as intermittent transverse bands.
  ridge+=np.sin(Y*.23+np.sin(X*.07)*.48)*11-np.exp(-(np.sin(Y*.20+np.sin(X*.04)*.20)/.13)**2)*14
 elif i in (3,4):
  ridge+=np.sin(X*.13)*7+np.sin(X*.31+Y*.013)*3
  for x in (43,96,149):
   for y in range(11,190,24):ridge-=np.exp(-((X-x)**2/5+(Y-y)**2/7))*18
 elif i in (5,6,11):
  ridge+=np.exp(-((X-T*.5)/(T*.047))**2)*11+np.sin(X*.28+np.sin(Y*.053)*1.3)*3
  if i==6:
   for k in range(62):
    x,y=rng.integers(5,T-5,2);r=rng.uniform(1.8,4.8)
    ridge+=np.exp(-((X-x)**2+(Y-y)**2)/(r*r))*17
 elif i==10:
  ridge+=np.sin((X+Y*.74)*.10)*5+np.sin((X-Y*.54)*.12)*5
 elif i in (12,14):ridge+=np.sin(X*.26+np.sin(Y*.019)*2.1)*8+np.sin(X*.14+np.sin(Y*.07)*1.1)*6
 elif i==13:ridge+=np.sin(X*.21)*3
 elif i==15:
  rad=np.sqrt((X-T*.5)**2+(Y-T*.5)**2);ridge+=np.sin(rad*.42)*11
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=90)
print('Atlas created',atlas.size)
