from PIL import Image,ImageDraw
from pathlib import Path
import sys,numpy as np,json
p=Path(sys.argv[1]);out=Image.new('RGB',(5*160,2*190),(30,33,35));draw=ImageDraw.Draw(out);checks={}
for i,(aid,alt) in enumerate([('LGT-000085','red'),('LGT-000111','white')]):
 states=['R0_lit_day','R0_lit_night','R0_'+alt+'_night','R0_off_night','R1_'+alt+'_night'];stats={}
 for j,s in enumerate(states):
  a=np.asarray(Image.open(p/f'{aid}_{s}.png').convert('RGBA'));rgb=a[a[...,3]>128,:3];stats[s]=[int(v) for v in rgb.max(axis=0)];im=Image.fromarray(a).resize((160,160));out.paste(im,(j*160,i*190+25),im);draw.text((j*160+3,i*190+5),aid[-3:]+' '+s,fill='white')
 assert max(stats['R0_off_night'])<=3
 checks[aid]=stats
a=checks['LGT-000085'];assert min(a['R0_lit_night'])>100 and a['R0_red_night'][0]>a['R0_red_night'][1]*1.6
b=checks['LGT-000111'];assert b['R0_lit_night'][0]>b['R0_lit_night'][2] and min(b['R0_white_night'])>100
out.save(p/'variant_states.jpg',quality=92);(p/'variant_state_stats.json').write_text(json.dumps(checks,indent=2)+'\n');print(checks)
