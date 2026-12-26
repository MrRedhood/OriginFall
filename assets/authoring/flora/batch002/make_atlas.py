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
 ('Rose hip',(64,108,48),(126,148,82),(175,61,36),'serrated'),
 ('Bilberry',(54,102,48),(114,138,76),(53,62,96),'oval'),
 ('Lingonberry',(44,99,47),(95,135,70),(166,47,48),'oval'),
 ('Cloudberry',(72,108,49),(132,154,70),(199,120,37),'hawthorn'),
 ('Mulberry',(57,103,46),(122,144,70),(49,29,61),'lobed'),
 ('Wild fig',(70,106,48),(127,143,69),(117,59,50),'hawthorn'),
 ('Baobab fruit',(74,110,52),(128,144,78),(154,132,85),'lance'),
 ('Marula fruit',(69,110,50),(131,146,76),(181,158,65),'oval'),
 ('Tamarind pod',(54,101,42),(119,142,64),(122,77,40),'lance'),
 ('Wild mango',(49,95,41),(121,140,61),(164,131,48),'lance'),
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
   if shape=='pear':shapev*=.78+.35*t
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
 if kind in (3,4):
  # Aggregate berries: groups of tiny drupe-like lobes, naturally dark/red.
  for j in range(5):
   a=math.tau*j/5;rr=r*.53;xx=x+r*.47*math.cos(a);yy=y+r*.47*math.sin(a);c=tuple(max(0,min(255,c+rng.randint(-8,10))) for c in col)
   d.ellipse((xx-rr,yy-rr,xx+rr,yy+rr),fill=(*c,255))
 elif kind==6:
  d.ellipse((x-r*.68,y-r*.9,x+r*.68,y+r*.86),fill=(*col,255));d.ellipse((x-r,y-r*.12,x+r,y+r),fill=(*col,255))
 elif kind==8:
  d.rounded_rectangle((x-r*.55,y-r*1.8,x+r*.55,y+r*1.8),radius=r*.50,fill=(*col,255));d.line([(x,y-r*1.5),(x,y+r*1.5)],fill=(*tuple(min(255,c+25) for c in col),170),width=max(1,int(r*.18)))
 elif kind==9:
  d.polygon([(x-r,y-r*.4),(x-r*.72,y-r),(x+r*.70,y-r),(x+r,y-r*.4),(x+r*.3,y+r),(x-r*.25,y+r)],fill=(*col,255))
  for k in range(6):
   xx=x+r*rng.uniform(-.6,.6);yy=y+r*rng.uniform(-.5,.65);d.ellipse((xx-1,yy-1,xx+1,yy+1),fill=(196,163,78,255))
 else:d.ellipse((x-r,y-r,x+r,y+r),fill=(*col,255))
 hi=tuple(min(255,int(c*1.28+18)) for c in col);d.ellipse((x-r*.42,y-r*.52,x-r*.05,y-r*.18),fill=(*hi,180))
def spray(i,with_fruit):
 name,green,light,fcol,shape=species[i];light=tuple(int(.84*g+.16*l) for g,l in zip(green,light));r=random.Random(1000+i*311);im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));d=ImageDraw.Draw(im)
 if i==3:
  cx,cy=S*Q*.5,S*Q*.54
  for a in [-math.pi/2,math.pi*.18,math.pi*.82]:
   x=cx+math.cos(a)*S*Q*.21;y=cy+math.sin(a)*S*Q*.21
   d.line([(cx,cy),(x,y)],fill=(112,136,67,255),width=2*Q)
   leaf(im,(x,y),S*Q*.47,S*Q*.33,a,green,'hawthorn',100+int(a*100))
  if with_fruit:fruit(im,cx,cy+S*Q*.25,S*Q*.085,fcol,i,r)
  return im.resize((S,S),Image.Resampling.LANCZOS)
 # Twigs arch from a central origin into three/five laterals. Species silhouette varied.
 cx,cy=S*Q*.49,S*Q*.77;end=(S*Q*.53,S*Q*.13);bcol=(102,78,43,255)
 d.line([(cx,cy),(S*Q*.46,S*Q*.50),end],fill=bcol,width=4*Q)
 n=8 if i in (4,5,6,7,8,9) else 5 if i==3 else 6
 for j in range(n):
  t=(j+.4)/n;x=cx+(end[0]-cx)*t;y=cy+(end[1]-cy)*t
  side=-1 if j%2==0 else 1
  spread=S*Q*(.24+.10*math.sin(t*math.pi));xx=x+side*spread;yy=y-S*Q*(.05+.10*r.random())
  d.line([(x,y),(xx,yy)],fill=bcol,width=2*Q)
  leaves=11 if i==8 else 9 if i in (4,5,6,7,9) else 7
  for k in range(leaves):
   f=(k+.55)/leaves;lx=x+(xx-x)*f;ly=y+(yy-y)*f
   angle=math.atan2(yy-y,xx-x)+(-1 if k%2 else 1)*r.uniform(.25,1.1)
   L=S*Q*(.065 if i==8 else .115 if i in (4,5,9) else .093 if i in (6,7) else .09)*r.uniform(.84,1.17)
   W=L*(.54 if shape in ('lance','pear') else .68)
   leaf(im,(lx+math.cos(angle)*L*.2,ly+math.sin(angle)*L*.2),L,W,angle,green if k%2 else light,shape,i*533+j*27+k)
  if with_fruit and (j%2==0 or i in (3,4,5,6,7,8,9)):
   count=2 if i in (0,1,2,4,7) else 1
   for k in range(count):
    rx=x+(xx-x)*.73+r.uniform(-.045,.045)*S*Q;ry=y+(yy-y)*.73+r.uniform(.005,.07)*S*Q
    rr=S*Q*(.015 if i in (0,1,2,4,7) else .025 if i in (5,6,9) else .018)
    fruit(im,rx,ry,rr,fcol,i,r)
 leaf(im,end,S*Q*.11,S*Q*.062,-math.pi/2,light,shape,3000+i)
 return im.resize((S,S),Image.Resampling.LANCZOS)
for i in range(10):
 for index,im in [(i,spray(i,True)),(i+10,spray(i,False))]:
  atlas.paste(im,((index%8)*S,(index//8)*S))
 im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));leaf(im,(S*Q/2,S*Q/2),S*Q*.87,S*Q*.60,0,species[i][1],species[i][4],900+i)
 atlas.paste(im.resize((S,S),Image.Resampling.LANCZOS),(((i+20)%8)*S,((i+20)//8)*S))
atlas.save(p/'flora_sprays.png',optimize=True)
# Opaque material texture atlas: four bark surface grades, ten muted fruit skin colors,
# dry twig and fresh cut wood. Generate tiny pore/ridge variations reproducibly.
rng=np.random.default_rng(20261226);T=128;opaque=np.ones((512,512,3),dtype=np.uint8)
palette=[(85,63,42),(112,85,53),(73,61,49),(99,91,58)]+[x[3] for x in species]+[(97,78,48),(153,126,81)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,3,(T,T));ridge=(np.sin(X*.35+np.sin(Y*.032)*2.4)+.5*np.sin(X*.94+Y*.032))*7 if i<4 else np.sin(X*.31)*1.2
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=92)
print('Atlas created',atlas.size)
