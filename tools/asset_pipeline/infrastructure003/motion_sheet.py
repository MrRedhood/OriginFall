from PIL import Image,ImageDraw
from pathlib import Path
import sys
p=Path(sys.argv[1]);o=Image.new('RGB',(1000,285),(62,70,68));d=ImageDraw.Draw(o)
for j,n in enumerate((1,13,25,49)):
 im=Image.open(p/f'frame{n}.png').convert('RGBA');im.thumbnail((245,245));d.text((j*250+8,7),f'Visual pose {n}',fill='white');o.paste(im,(j*250,30),im)
o.save(p/'motion_review.jpg',quality=94)
