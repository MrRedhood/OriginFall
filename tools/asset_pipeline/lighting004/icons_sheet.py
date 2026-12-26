from PIL import Image,ImageDraw
import json,sys
from pathlib import Path
def icon(f,aid,size):
 a=Image.open(f).convert('RGBA')
 if aid in ('LGT-000048','LGT-000049','LGT-000050','LGT-000051','LGT-000052','LGT-000054'):
  box=a.getbbox();h=box[3]-box[1];w=box[2]-box[0];top=box[1];left=box[0];right=box[2]
  side=max(h*.33,w*1.25);cx=(left+right)/2;a=a.crop((int(cx-side/2),int(top-h*.04),int(cx+side/2),int(top-h*.04+side)))
 return a.resize((size,size),Image.Resampling.LANCZOS)
p=Path(sys.argv[1]);d=json.load(open(p/'manifest.json'));im=Image.new('RGB',(10*72,95),(55,62,63));dr=ImageDraw.Draw(im)
for j,r in enumerate(d['records']):
 a=icon(p/f"{r['id']}_R0_lit_day.png",r["id"],32);im.paste(a,(j*72+20,8),a);b=icon(p/f"{r['id']}_R0_lit_night.png",r["id"],32);im.paste(b,(j*72+20,43),b);dr.text((j*72+17,78),r['id'][-3:],fill='white')
im.save(p/'icons_32px.jpg',quality=94)
