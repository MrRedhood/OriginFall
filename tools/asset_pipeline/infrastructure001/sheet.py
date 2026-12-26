from PIL import Image,ImageDraw
from pathlib import Path
import sys,json
p=Path(sys.argv[1]);d=json.load(open(p/'manifest.json'));rec=d['records']
def sheet(labels,name):
 w=180;h=155;out=Image.new('RGB',(len(labels)*w,len(rec)*h+24),(52,59,58));dr=ImageDraw.Draw(out)
 for j,label in enumerate(labels):dr.text((j*w+4,5),label,fill='white')
 for i,r in enumerate(rec):
  for j,label in enumerate(labels):
   f=p/f"{r['id']}_map.png" if label=='map' else p/f"{r['id']}_{label}_exported.png";x=j*w;y=i*h+24;dr.rectangle((x,y,x+w-1,y+h-1),fill=(77,84,83))
   if f.exists():
    im=Image.open(f).convert('RGBA');im.thumbnail((w-4,h-18));out.paste(im,(x+(w-im.width)//2,y+17),im)
   if j==0:dr.text((x+3,y+1),r['id']+' '+r['name'][:16],fill='white')
 out.save(p/name,quality=92)
sheet(['R0','R1','map','R0_reverse'],'infrastructure_lods.jpg');sheet(['R1','used','damaged','maintenance'],'infrastructure_states.jpg')
