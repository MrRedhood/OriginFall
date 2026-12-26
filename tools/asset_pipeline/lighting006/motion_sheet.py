from PIL import Image,ImageDraw
from pathlib import Path
import sys
p=Path(sys.argv[1]);out=Image.new('RGB',(750,180),(26,30,32));d=ImageDraw.Draw(out)
for i,f in enumerate((1,13,25,37,49)):
 im=Image.open(p/f'pose_{f}.png').convert('RGBA').resize((150,150));out.paste(im,(i*150,25),im);d.text((i*150+6,6),f'Frame {f}',fill='white')
out.save(p/'motion_review.jpg',quality=92)
