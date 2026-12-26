from PIL import Image,ImageDraw
from pathlib import Path
import sys,numpy as np,json
p=Path(sys.argv[1]);items=['R0_lit_day','R0_lit_night','R0_green_day','R0_green_night','R0_off_day','R0_off_night','R1_lit_night','R1_green_night','R2_lit_night','R2_green_night']
out=Image.new('RGB',(5*156,2*190),(33,36,38));draw=ImageDraw.Draw(out);stats={}
for j,s in enumerate(items):
 f=p/('LGT-000046_'+s+'.png');a=np.asarray(Image.open(f).convert('RGBA'));rgb=a[a[...,3]>128,:3];stats[s]=[int(v) for v in rgb.max(axis=0)]
 im=Image.fromarray(a).resize((156,156));x=j%5*156;y=j//5*190;out.paste(im,(x,y+25),im);draw.text((x+4,y+5),s,fill='white')
assert stats['R0_lit_night'][0]>stats['R0_lit_night'][1] and stats['R0_green_night'][1]>stats['R0_green_night'][0] and max(stats['R0_off_night'])<=3
out.save(p/'signal_states.jpg',quality=92);(p/'signal_state_stats.json').write_text(json.dumps(stats,indent=2)+'\n')
print(stats)
