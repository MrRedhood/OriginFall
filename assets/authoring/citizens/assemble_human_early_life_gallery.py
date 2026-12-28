"""Compose actual source renders into review images; Pillow development-only."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[3];src=root/'qa/renders';dest=root/'assets/qa/citizens';dest.mkdir(exist_ok=True,parents=True)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def f(n):return ImageFont.truetype(font,n)
groups=['infant','young-child','adolescent'];labels=['Infant — swaddled resting visual','Young child — age-adjusted body and hands','Adolescent — independent longer limbs']
for mode,title in [('group','12 independently authored early-life archetypes'),('motion','Actual age-appropriate motion pose samples')]:
 canvas=Image.new('RGB',(1800,1490),(23,32,40));d=ImageDraw.Draw(canvas)
 d.text((22,17),'ORIGINFALL  /  HUMAN EARLY-LIFE CITIZENS',font=f(35),fill=(235,237,232));d.text((22,62),title+' | fully clothed original Blender source render',font=f(21),fill=(152,183,195))
 # each age has a large render panel; stage-specific capture scales differ.
 for i,(stage,label) in enumerate(zip(groups,labels)):
  x=20+(i%2)*880;y=110+(i//2)*690
  d.text((x,y),label,font=f(24),fill=(232,235,230))
  text='Presentations M01, M02, F01, F02' if mode=='group' else ('Breathing/relaxed rest only' if stage=='infant' else 'Age-specific in-place walking sample')
  d.text((x,y+32),text,font=f(17),fill=(150,180,190))
  im=Image.open(src/(stage+'_'+mode+'.png')).convert('RGB');im.thumbnail((850,600),Image.Resampling.LANCZOS);canvas.paste(im,(x+(850-im.width)//2,y+61))
 # fourth panel holds same-scale comparison for group and motion sheets when available.
 p=src/'same_world_scale.png'
 if p.is_file():
  x=900;y=800;d.text((x,y),'Same-world-scale comparison (representative art)',font=f(24),fill=(232,235,230))
  d.text((x,y+32),'Infant on resting cloth, young child, adolescent',font=f(17),fill=(150,180,190))
  im=Image.open(p).convert('RGB');im.thumbnail((850,600),Image.Resampling.LANCZOS);canvas.paste(im,(x+(850-im.width)//2,y+61))
 canvas.save(dest/('human_early_life_gallery.jpg' if mode=='group' else 'human_early_life_motion_review.jpg'),quality=91,optimize=True)
