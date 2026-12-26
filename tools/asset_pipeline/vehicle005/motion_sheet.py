from PIL import Image,ImageDraw
from pathlib import Path
import sys
p=Path(sys.argv[1]);o=Image.new('RGB',(800,10*185+28),(62,70,68));d=ImageDraw.Draw(o)
for j,n in enumerate((1,6,18,49)):d.text((j*200+8,7),f'Visual pose {n}',fill='white')
for i,n in enumerate((42,43,44,45,46,49,50,52,53,54)):
 aid=f'VEH-{n:06}'
 for j,frame in enumerate((1,6,18,49)):
  im=Image.open(p/f'{aid}_frame{frame}.png').convert('RGBA');im.thumbnail((192,162));o.paste(im,(j*200+(200-im.width)//2,i*185+43),im)
 d.text((6,i*185+29),aid,fill='white')
o.save(p/'motion_review.jpg',quality=94)
