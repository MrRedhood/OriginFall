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
 ('Breadfruit',(47,91,42),(102,137,63),(139,154,70),'lobed'),
 ('Jackfruit',(50,94,40),(111,140,67),(160,145,68),'oval'),
 ('Guava',(60,105,52),(119,146,76),(167,184,88),'oval'),
 ('Passion fruit',(56,101,41),(110,143,69),(94,49,94),'hawthorn'),
 ('Prickly pear fruit',(63,111,71),(129,158,94),(168,59,67),'oval'),
 ('Acorn',(56,98,42),(119,142,59),(124,90,48),'hawthorn'),
 ('Hazelnut',(69,113,46),(139,157,77),(167,112,67),'serrated'),
 ('Beechnut',(67,108,48),(125,150,76),(126,91,62),'oval'),
 ('Chestnut',(54,105,48),(125,151,77),(138,125,63),'serrated'),
 ('Walnut',(54,101,42),(126,148,73),(133,150,68),'lance'),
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
 if kind in (0,1):
  d.ellipse((x-r*.83,y-r*1.20,x+r*.83,y+r*1.20),fill=(*col,255))
  for j in range(30 if kind==1 else 18):
   xx=rng.uniform(-.79,.79);yy=rng.uniform(-1.05,1.05)
   if (xx/.83)**2+(yy/1.2)**2<.90:
    v=tuple(max(0,min(255,c+rng.randint(-19,16))) for c in col);rr=max(1,r*.12)
    d.ellipse((x+r*xx-rr,y+r*yy-rr,x+r*xx+rr,y+r*yy+rr),fill=(*v,255))
 elif kind==5:
  d.ellipse((x-r*.7,y-r*.94,x+r*.7,y+r*.94),fill=(*col,255));d.ellipse((x-r*.82,y-r*1.03,x+r*.82,y-r*.29),fill=(86,78,49,255))
 elif kind==6:
  d.polygon([(x-r,y-r*.4),(x-r*.6,y-r),(x,y-r*.65),(x+r*.6,y-r),(x+r,y-r*.4),(x+r*.7,y+r),(x-r*.7,y+r)],fill=(104,137,64,255))
  d.ellipse((x-r*.62,y-r*.47,x+r*.62,y+r*.77),fill=(*col,255))
 elif kind==7:
  d.polygon([(x,y-r),(x+r*.85,y+r*.69),(x-r*.85,y+r*.69)],fill=(*col,255))
 elif kind==8:
  for j in range(18):
   a=math.tau*j/18;d.line([(x+r*.7*math.cos(a),y+r*.7*math.sin(a)),(x+r*1.15*math.cos(a),y+r*1.15*math.sin(a))],fill=(111,121,61,255),width=max(1,int(r*.1)))
  d.ellipse((x-r*.8,y-r*.8,x+r*.8,y+r*.8),fill=(*col,255))
 else:
  d.ellipse((x-r*.83,y-r*(1.1 if kind in (2,4) else .91),x+r*.83,y+r),fill=(*col,255))
 hi=tuple(min(255,int(c*1.28+18)) for c in col);d.ellipse((x-r*.42,y-r*.52,x-r*.05,y-r*.18),fill=(*hi,180))
def spray(i,with_fruit):
 name,green,light,fcol,shape=species[i];light=tuple(int(.84*g+.16*l) for g,l in zip(green,light));r=random.Random(1000+i*311);im=Image.new('RGBA',(S*Q,S*Q),(0,0,0,0));d=ImageDraw.Draw(im)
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
   L=S*Q*(.125 if i in (0,3,5) else .064 if i==9 else .105 if i in (1,2,6) else .09)*r.uniform(.84,1.17)
   W=L*(.54 if shape in ('lance','pear') else .68)
   leaf(im,(lx+math.cos(angle)*L*.2,ly+math.sin(angle)*L*.2),L,W,angle,green if k%2 else light,shape,i*533+j*27+k)
  if with_fruit and (j%2==0 or i in (3,4,5,6,7,8,9)):
   count=2 if i in (0,1,2,4,7) else 1
   for k in range(count):
    rx=x+(xx-x)*.73+r.uniform(-.045,.045)*S*Q;ry=y+(yy-y)*.73+r.uniform(.005,.07)*S*Q
    rr=S*Q*(.034 if i in (0,1) else .025 if i in (2,3,4) else .016)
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
palette=[(85,63,42),(112,85,53),(73,61,49),(73,126,80)]+[x[3] for x in species]+[(97,78,48),(153,126,81)]
Y,X=np.mgrid[:T,:T]
for i,c in enumerate(palette):
 noise=rng.normal(0,3,(T,T));ridge=(np.sin(X*.35+np.sin(Y*.032)*2.4)+.5*np.sin(X*.94+Y*.032))*7 if i<4 else np.sin(X*.31)*1.2
 if i==3:
  ridge=(np.cos(X*.30)*np.cos(Y*.30)> .96)*19+np.sin(X*.13)*2
 data=np.clip(np.array(c)[None,None,:]+(noise+ridge)[:,:,None],0,255).astype(np.uint8)
 opaque[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=data
Image.fromarray(opaque).save(p/'flora_bark_fruit.jpg',quality=92)
print('Atlas created',atlas.size)
