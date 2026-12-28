"""Compact publication diagrams from actual final Blender renders only."""
from PIL import Image,ImageDraw,ImageFont
from garment_specs import SPECS,OUT,QA
source=QA/'renders_final';dest=OUT/'docs/assets/previews';dest.mkdir(parents=True,exist_ok=True)
names=list(SPECS);bg='#18262d';fg='#f0f2ee';muted='#afbec4'
def font(n):return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',n)
def title(d,a,b):
 d.text((16,12),a,font=font(25),fill=fg);d.text((16,45),b,font=font(15),fill=muted)
def load(name,tier,view):
 p=source/f'{name}_{tier}_{view}.jpg';im=Image.open(p);im.load();assert im.size==(620,800),(p,im.size);return im.convert('RGB')
def fit(c,im,box):
 im.thumbnail((box[2],box[3]),Image.Resampling.LANCZOS);c.paste(im,(box[0]+(box[2]-im.width)//2,box[1]+(box[3]-im.height)//2))
for views,filename,heading in [(('front','threequarter'),'practical_garments_front_angles.jpg','Fitted original textile exteriors'),(('rear','walk'),'practical_garments_rear_motion.jpg','Rear silhouettes and actual walk poses')]:
 w=1464;hh=872;tw=240;th=367
 c=Image.new('RGB',(w,hh),bg);d=ImageDraw.Draw(c);title(d,'OriginFall | '+heading,'Three existing non-founder appearances • same individual, same camera before/after • visual-only refinements')
 for k,n in enumerate(names):
  x=10+k*484
  d.text((x+4,74),SPECS[n]['style'],font=font(16),fill=fg)
  for j,v in enumerate(views):
   y=103+j*380
   for i,t in enumerate(('before','after')):
    xx=x+i*240
    d.text((xx+5,y),f'{t.title()} • {v.replace("threequarter","three-quarter")}',font=font(13),fill=muted)
    fit(c,load(n,t,v),(xx,y+20,tw,th-25))
 c.save(dest/filename,quality=92,optimize=True)
# Technical garment crop of the clothed torso and shoulders, not a different
# generated portrait, no altered geometry or fabricated pixel detail.
c=Image.new('RGB',(1330,797),bg);d=ImageDraw.Draw(c);title(d,'OriginFall | Woven garment material fit','Matched actual exterior render crops • fitted silhouettes and real packed PBR material additions')
for k,n in enumerate(names):
 x=10+k*440;d.text((x+3,75),SPECS[n]['style'],font=font(16),fill=fg)
 for j,t in enumerate(('before','after')):
  y=105+j*340
  im=load(n,t,'front').crop((112,170,508,565));fit(c,im,(x,y,438,315))
  d.text((x+5,y+315),t.title(),font=font(14),fill=muted)
c.save(dest/'practical_garments_textiles.jpg',quality=92,optimize=True)
print('PRACTICAL_GALLERY_OK 24 exact final matched renders, 3 galleries')
