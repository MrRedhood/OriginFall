from PIL import Image,ImageDraw
from pathlib import Path
import sys,numpy as np,json
p=Path(sys.argv[1]);states=['R0_lit_day','R0_lit_night','R0_red_night','R0_green_night','R0_off_night','R1_red_night','R1_green_night','R2_red_night','R2_green_night'];out=Image.new('RGB',(5*156,2*190),(30,33,35));draw=ImageDraw.Draw(out);stats={}
for j,s in enumerate(states):
 a=np.asarray(Image.open(p/f'LGT-000118_{s}.png').convert('RGBA'));rgb=a[a[...,3]>128,:3];stats[s]=[int(v) for v in rgb.max(axis=0)];im=Image.fromarray(a).resize((156,156));x=j%5*156;y=j//5*190;out.paste(im,(x,y+25),im);draw.text((x+3,y+5),s,fill='white')
assert max(stats['R0_off_night'])<=3 and stats['R0_red_night'][0]>stats['R0_red_night'][1]*1.6 and stats['R0_green_night'][1]>stats['R0_green_night'][0]*1.3
out.save(p/'variant_states.jpg',quality=92);(p/'variant_state_stats.json').write_text(json.dumps({'LGT-000118':stats},indent=2)+'\n');print(stats)
