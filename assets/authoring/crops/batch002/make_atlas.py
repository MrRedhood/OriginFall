from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np,math,random,sys
p=Path(sys.argv[1]);p.mkdir(parents=True,exist_ok=True)
palette=[(99,143,78),(103,139,75),(95,141,66),(107,144,100),(87,138,75),(96,132,78),(71,130,74),(76,124,66),(107,137,67),(86,145,65),(90,147,73),(103,141,77),(222,179,41),(172,108,53),(180,74,40),(117,92,60),(226,210,178),(194,133,45),(82,109,53),(101,72,39)]
T=256;Y,X=np.mgrid[:T,:T];rng=np.random.default_rng(175337);out=np.zeros((T*5,T*4,3),np.uint8)
for i,c in enumerate(palette):
 n=rng.normal(0,2.8,(T,T));dx=np.abs(X-T/2);r=np.sin(X*.11+Y*.06)*2
 if i<12:r+=np.exp(-(dx/6)**2)*16+np.exp(-(np.abs(np.sin((Y-dx*.66)*.15))/.08)**2)*6*(1-dx/T)
 elif i in (12,16,17):r+=np.sin(X*.14+Y*.08)*3
 elif i in (13,14,19):
  for y in range(12,T,16):
   for x in range(12,T,18):r+=np.exp(-((X-x)**2/12+(Y-y)**2/12))*rng.uniform(7,25)
 elif i==15:r+=np.sin(X*.24+np.sin(Y*.018)*3)*8
 else:r+=np.sin(X*.18+np.sin(Y*.11))*5
 out[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=np.clip(np.array(c)[None,None,:]+(n+r)[:,:,None],0,255).astype(np.uint8)
Image.fromarray(out).save(p/'crop_atlas.jpg',quality=91)
# Original compound pistachio leaf sprays; lanceolate almond leaf/white blossom
# sprays. Different geography, real world-space oriented crown foliage cards.
S=128;Q=3;D=S*Q;A=Image.new('RGBA',(S*8,S*4),(0,0,0,0))
def leaf(d,x,y,L,W,a,col):
 co,si=math.cos(a),math.sin(a)
 def pos(v,w):return (x+v*co-w*si,y+v*si+w*co)
 pts=[]
 for side in (-1,1):
  for j in (range(17) if side==-1 else reversed(range(17))):
   t=j/16;pts.append(pos(L*(t-.5),W*.5*side*math.sin(math.pi*t)**.68))
 d.polygon(pts,fill=(*col,255));d.line([pos(-L*.45,0),pos(L*.45,0)],fill=(*(min(c+35,255) for c in col),220),width=2)
def spray(spec,state):
 im=Image.new('RGBA',(D,D),(0,0,0,0));d=ImageDraw.Draw(im);r=random.Random(1737+spec*221+state*299)
 base=(D*.48,D*.91);top=(D*.55,D*.06);d.line([base,top],fill=(133,112,60,255),width=7)
 for j in range(7):
  t=(j+.4)/7;cx=base[0]+(top[0]-base[0])*t;cy=base[1]+(top[1]-base[1])*t
  for side in (-1,1):
   ex=cx+side*D*(.32-.08*t);ey=cy-D*.12;d.line([(cx,cy),(ex,ey)],fill=(128,114,65,255),width=4)
   for k in range(4):
    f=(k+.4)/4;x=cx+(ex-cx)*f;y=cy+(ey-cy)*f;ang=math.atan2(ey-cy,ex-cx)+(-1 if k%2 else 1)*.48
    col=tuple(max(0,min(255,v+r.randrange(-10,10))) for v in ((124,139,75) if state==3 else (98,148,75) if spec==0 else (88,138,66)))
    leaf(d,x,y,D*(.14 if spec==0 else .21),D*(.082 if spec==0 else .052),ang,col)
    if spec==0 and state==2 and k%2==0:
     # Tiny inconspicuous pale green flower clusters along the rachis.
     rr=D*.012
     for z in range(4):
      aa=z*math.tau/4;xx=x+math.cos(aa)*rr;yy=y+math.sin(aa)*rr;d.ellipse((xx-rr*.64,yy-rr*.64,xx+rr*.64,yy+rr*.64),fill=(182,178,101,255))
    if spec==1 and state==2 and k%2==0:
     rr=D*.016
     for z in range(5):
      aa=z*math.tau/5;xx=x+math.cos(aa)*rr;yy=y+math.sin(aa)*rr;d.ellipse((xx-rr*.73,yy-rr*.73,xx+rr*.73,yy+rr*.73),fill=(224,220,198,255))
    if spec==0 and state==0 and k%2==0:
     rr=D*.018;d.ellipse((x-rr*.7,y-rr,x+rr*.7,y+rr),fill=(173,111,77,255))
    if spec==1 and state==0 and k%2==0:
     rr=D*.023;d.ellipse((x-rr*.5,y-rr,x+rr*.5,y+rr),fill=(141,167,92,255))
 return im.resize((S,S),Image.Resampling.LANCZOS)
for spec in (0,1):
 for state in range(4):
  ix=state*2+spec;A.paste(spray(spec,state),(ix%8*S,ix//8*S))
A.save(p/'crop_sprays.png',optimize=True)
