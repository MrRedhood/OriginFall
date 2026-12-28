"""Assemble editorial evidence from actual before/after Blender render outputs."""
from pathlib import Path
import sys
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[4]
p=ROOT/'qa/renders';o=ROOT/'docs/assets/previews';o.mkdir(parents=True,exist_ok=True)
names=['om','mira','ananya','kavya','ishita']
fontdir=Path('/usr/share/fonts/truetype/dejavu')
font=ImageFont.truetype(str(fontdir/'DejaVuSans.ttf'),23);small=ImageFont.truetype(str(fontdir/'DejaVuSans.ttf'),17);head=ImageFont.truetype(str(fontdir/'DejaVuSans-Bold.ttf'),29)
def paste(canvas,path,xy,size):
 im=Image.open(path).convert('RGB');im=im.resize(size,Image.Resampling.LANCZOS);canvas.paste(im,xy)
w=320;canvas=Image.new('RGB',(w*5+32,2*w+142),(16,24,34));d=ImageDraw.Draw(canvas)
d.text((16,10),'OriginFall founder R0 | original / refined',font=head,fill=(240,245,249))
d.text((16,50),'Matched neutral lighting and camera. Actual Blender imports; not concept art.',font=small,fill=(178,192,211))
for i,n in enumerate(names):
 x=16+w*i;d.text((x+10,79),n.title(),font=font,fill=(210,226,238))
 paste(canvas,p/(n+'_before_face.png'),(x,110),(w-4,w-4))
 paste(canvas,p/(n+'_review_face.png'),(x,110+w),(w-4,w-4))
 d.text((x+8,115),'Before',font=small,fill=(205,214,220))
 d.text((x+8,115+w),'Refined',font=small,fill=(205,214,220))
canvas.save(o/'founder_refinement_matched.jpg',quality=91,optimize=True)
w=270;h=360;canvas=Image.new('RGB',(w*5+32,2*h+116),(16,24,34));d=ImageDraw.Draw(canvas)
d.text((16,10),'Founder full-body comparison | original and refined',font=head,fill=(240,245,249))
d.text((16,50),'Exact clothed body/rig geometry unchanged; refined R0 head/neck and hair.',font=small,fill=(178,192,211))
for i,n in enumerate(names):
 x=16+w*i;d.text((x+10,78),n.title(),font=font,fill=(210,226,238))
 for j,t in enumerate(('before','review')):
  paste(canvas,p/(n+'_'+t+'_body.png'),(x+12,108+j*h),(252,352))
  d.text((x+18,114+j*h),'Before' if j==0 else 'Refined',font=small,fill=(210,220,235))
canvas.save(o/'founder_refinement_body.jpg',quality=91,optimize=True)
if '--matched-only' in sys.argv:sys.exit(0)
w=280;canvas=Image.new('RGB',(w*5+32,4*w+116),(16,24,34));d=ImageDraw.Draw(canvas)
d.text((16,10),'Founder silhouettes | profile and back',font=head,fill=(240,245,249))
d.text((16,50),'Actual original and refined imported models: distinct knot, braid, crop and swept hair.',font=small,fill=(178,192,211))
for i,n in enumerate(names):
 x=16+w*i;d.text((x+9,77),n.title(),font=font,fill=(210,226,238))
 for j,(view,t) in enumerate([('profile','before'),('profile','review'),('back','before'),('back','review')]):
  paste(canvas,p/(n+'_'+t+'_'+view+'.png'),(x,110+j*w),(w-4,w-4))
  d.text((x+8,116+j*w),('Original' if t=='before' else 'Refined')+' '+view,font=small,fill=(214,224,234))
canvas.save(o/'founder_refinement_profile_back.jpg',quality=91,optimize=True)
