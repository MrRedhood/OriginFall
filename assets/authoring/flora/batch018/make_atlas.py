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
 ('Sea lettuce',(76,153,64),(134,178,79),(86,126,59),'ruffled'),
 ('Sargassum',(119,108,64),(163,147,79),(138,125,58),'lance'),
 ('Water chestnut',(79,133,61),(144,166,84),(119,97,61),'lance'),
 ('Duckweed',(85,148,56),(159,180,85),(104,145,63),'oval'),
 ('Azolla',(83,141,63),(149,155,80),(124,87,59),'lobed'),
 ('Marsh mallow',(91,137,76),(147,166,100),(203,170,181),'lobed'),
 ('Marsh marigold',(65,126,51),(137,157,73),(226,167,46),'oval'),
 ('Pickerelweed',(62,121,66),(141,168,94),(128,119,181),'pear'),
 ('Acacia',(75,123,61),(145,166,76),(196,161,74),'lance'),
 ('Eucalyptus',(84,132,99),(156,175,133),(164,156,116),'lance'),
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
 if i in (8,9):
  # Detailed compound acacia versus hanging simple grey-green eucalyptus sprays.
  cx,cy=S*Q*.50,S*Q*.88;tip=(S*Q*.51,S*Q*.12)
  d.line([(cx,cy),tip],fill=(113,90,56,255),width=3*Q)
  for j in range(11):
   t=(j+.8)/12;x=cx+(tip[0]-cx)*t;y=cy+(tip[1]-cy)*t
   sn=(-1 if j%2 else 1);ex=x+sn*S*Q*(.30-.14*t);ey=y-S*Q*.08
   d.line([(x,y),(ex,ey)],fill=(110,89,53,255),width=2*Q)
   if i==8:
    for k in range(10):
     f=(k+.5)/10;lx=x+(ex-x)*f;ly=y+(ey-y)*f
     for side in (-1,1):
      a=math.atan2(ey-y,ex-x)+side*.79
      leaf(im,(lx,ly),S*Q*.072,S*Q*.025,a,green if k%2 else light,'oval',j*31+k)
    if with_fruit and j%3==0:
     for k in range(4):fruit(im,ex+S*Q*.025*math.cos(k*2.399),ey+S*Q*.027*math.sin(k*2.399),S*Q*.025,fcol,2,r)
   else:
    for k in range(5):
     f=(k+.6)/5;lx=x+(ex-x)*f;ly=y+(ey-y)*f
     a=math.atan2(ey-y,ex-x)+(.75 if sn>0 else -.75)
     leaf(im,(lx+S*Q*.035*math.cos(a),ly+S*Q*.055),S*Q*.18,S*Q*.05,a,green if k%2 else light,'lance',j*31+k)
    if with_fruit and j%3==0:fruit(im,ex,ey,S*Q*.029,fcol,3,r)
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
# Genuine floating fern cluster cutout, used on low horizontal cards to represent multiple organisms.
for tile,dead in [(24,False),(28,True)]:
 im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));dd=ImageDraw.Draw(im);r=random.Random(718+tile)
 for j in range(13):
  angle=j*2.399;center=(S*Q*(.50+math.cos(angle)*(.06+.20*(j%4)/3)),S*Q*(.50+math.sin(angle)*(.06+.20*(j%4)/3)))
  length=S*Q*(.15+.10*r.random());end=(center[0]+math.cos(angle)*length,center[1]+math.sin(angle)*length)
  dd.line([center,end],fill=(120,102,60,255) if dead else (88,119,66,255),width=2*Q)
  for k in range(7):
   f=(k+.35)/7;x=center[0]+(end[0]-center[0])*f;y=center[1]+(end[1]-center[1])*f
   for side in (-1,1):
    a=angle+side*.94;L=S*Q*(.064-.020*f);c=(143,120,75) if dead else ((111,119,66) if (j+k)%6==0 else (88+j%4*12,136+k%3*7,65+j%3*6))
    leaf(im,(x+math.cos(a)*L*.35,y+math.sin(a)*L*.35),L,L*.70,a,c,'oval',j*33+k)
 atlas.paste(im.resize((S,S),Image.Resampling.LANCZOS),((tile%8)*S,(tile//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque material texture atlas: four bark surface grades, ten muted fruit skin colors,
# dry twig and fresh cut wood. Generate tiny pore/ridge variations reproducibly.
rng=np.random.default_rng(20261226);T=128;opaque=np.ones((512,512,3),dtype=np.uint8)
palette=[x[1] for x in species]+[(116,93,65),(175,160,134),(228,199,211),(222,176,53),(105,84,53),(120,109,185)]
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
  if i in (0,1,7,8,9):ridge+=np.sin(X*.38+np.sin(Y*.18)*2.6)*3.5+np.sin(Y*.38+X*.27)*1.8
  if i==4:ridge+=np.cos(np.sqrt((X-T*.5)**2+(Y-T*.65)**2)*.26)*2.7
 if i==10:
  ridge+=3.8*np.abs(np.sin((X+Y)*.23)*np.sin((X-Y)*.23))
 if i==10:ridge+=np.sin(Y*.38+np.sin(X*.019)*2)*9+np.cos(Y*.81+X*.07)*4
 if i==11:ridge+=np.sin(X*.48+Y*.037)*8+np.sin(X*.09+np.sin(Y*.021)*3)*8+np.cos(X*.16+Y*.023)*6
 if i==14:ridge+=np.sin(X*.55+Y*.12)*8
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=92)
print('Atlas created',atlas.size)
