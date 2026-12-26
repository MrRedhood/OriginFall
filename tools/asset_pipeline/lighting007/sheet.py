from PIL import Image,ImageDraw
import sys,json
from pathlib import Path
p=Path(sys.argv[1]);d=json.load(open(p/'manifest.json'));modes=['R0_lit_day','R0_lit_night','R1_lit_day','R1_lit_night','R0_off_day','R2_lit_night']
out=Image.new('RGB',(6*180,len(d["records"])*146+24),(39,43,43));dr=ImageDraw.Draw(out)
for j,s in enumerate(modes):dr.text((j*180+8,5),s,fill='white')
for i,r in enumerate(d['records']):
 for j,s in enumerate(modes):
  f=p/(r['id']+'_'+s+'.png');x=j*180;y=i*146+24
  dr.rectangle((x,y,x+179,y+145),fill=(13,16,19) if 'night' in s else (91,99,100))
  if f.exists():
   im=Image.open(f).convert('RGBA');im.thumbnail((146,124));out.paste(im,(x+(180-im.width)//2,y+17),im)
  else:dr.text((x+12,y+70),'CULL',fill='white')
  if j==0:dr.text((x+3,y+2),r['id']+' '+r['name'][:19],fill='white')
out.save(p/'lighting_review.jpg',quality=92)
