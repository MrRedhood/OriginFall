from PIL import Image,ImageDraw
from pathlib import Path
import sys
p=Path(sys.argv[1]);out=Image.new('RGB',(5*180,3*180),(75,82,81));d=ImageDraw.Draw(out)
for i,aid in enumerate(('WTR-000126','WTR-000131','WTR-000136')):
 for j,f in enumerate((1,8,13,25,49)):
  im=Image.open(p/f'{aid}_{f}.png').convert('RGBA').resize((168,168));out.paste(im,(j*180+6,i*180+12),im);d.text((j*180+4,i*180+1),aid[-3:]+' pose '+str(f),fill='white')
out.save(p/'motion_review.jpg',quality=92)
