"""Create actual matched render sheets from the final imported Blender GLBs."""
from pathlib import Path
import sys
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[4];p=ROOT/'qa/renders';out=ROOT/'docs/assets/previews';out.mkdir(parents=True,exist_ok=True)
ids=['PAN-000026','PAN-000051','PAN-000052'];names=['Cattle','Sheep','Domestic goat'];tris=[7494,8360,8360]
fonts=Path('/usr/share/fonts/truetype/dejavu');hfont=ImageFont.truetype(str(fonts/'DejaVuSans-Bold.ttf'),28);font=ImageFont.truetype(str(fonts/'DejaVuSans.ttf'),20);small=ImageFont.truetype(str(fonts/'DejaVuSans.ttf'),16)
def sheet(name,title,views,w,h):
 c=Image.new('RGB',(w*3+32,h*len(views)*2+126),(16,24,32));d=ImageDraw.Draw(c)
 d.text((16,10),title,font=hfont,fill=(238,245,249))
 d.text((16,50),'Actual imported 3D models with matched camera and lighting. Standard packs unchanged.',font=small,fill=(178,194,211))
 for i,(aid,n) in enumerate(zip(ids,names)):
  x=16+i*w;d.text((x+9,78),f'{n} • {aid}',font=font,fill=(216,228,239))
  for k,v in enumerate(views):
   for j,t in enumerate(['before','after']):
    y=110+(k*2+j)*h;im=Image.open(p/f'{aid}_{t}_{v}.png').convert('RGB').resize((w-4,h-4),Image.Resampling.LANCZOS);c.paste(im,(x,y))
    label=('Original R0' if t=='before' else f'Optional R0C • {tris[i]:,} tris')+' • '+v
    d.rectangle((x+5,y+5,x+w-10,y+29),fill=(24,34,43));d.text((x+10,y+7),label,font=small,fill=(232,241,244))
 c.save(out/name,quality=92,optimize=True)
sheet('livestock_close_body_comparison.jpg','OriginFall livestock | exterior close detail',['threequarter','side'],440,336)
if '--body-only' in sys.argv:sys.exit(0)
sheet('livestock_close_head_comparison.jpg','OriginFall livestock | actual head and coat geometry',['head'],460,354)
