from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np,json
root=Path(__file__).parent
for n in (17,19,22):
 d=root/f'{n:03}';ids=json.loads((d/'records.json').read_text());report=[]
 for level in ('R0','R1','R2'):
  canvas=Image.new('RGB',(len(ids)*96,222),(228,230,232));draw=ImageDraw.Draw(canvas)
  small=Image.new('RGB',(len(ids)*72,90),(228,230,232));sd=ImageDraw.Draw(small)
  for ix,i in enumerate(ids):
   a=Image.open(d/'original'/f'{i}_{level}.png').convert('RGBA');b=Image.open(d/'low'/f'{i}_{level}.png').convert('RGBA')
   q={}
   for size in (160,32):
    aa=np.asarray(a.resize((size,size),Image.Resampling.LANCZOS)).astype(float)/255;bb=np.asarray(b.resize((size,size),Image.Resampling.LANCZOS)).astype(float)/255
    xa=aa[:,:,3]>=.5;xb=bb[:,:,3]>=.5;union=(xa|xb).sum();iou=float((xa&xb).sum()/union) if union else 1.
    rgb_a=aa[:,:,:3]*aa[:,:,3:]+(1-aa[:,:,3:])*.9;rgb_b=bb[:,:,:3]*bb[:,:,3:]+(1-bb[:,:,3:])*.9
    q[str(size)]={'alpha_iou':iou,'mean_rgb_abs':float(np.abs(rgb_a-rgb_b).mean()),'alpha_area_delta':float(abs(xa.sum()-xb.sum())/max(1,xa.sum()))}
   report.append({'id':i,'lod':level,'comparison':q})
   for y,img in [(14,a),(110,b)]:
    z=img.resize((96,96),Image.Resampling.LANCZOS);canvas.paste(z,(ix*96,y),z)
   draw.text((ix*96+1,1),i[-6:],fill=(30,30,30));draw.text((ix*96+1,208),f'{q["32"]["alpha_iou"]:.2f}',fill=(30,30,30))
   for y,img in [(10,a),(48,b)]:
    z=img.resize((32,32),Image.Resampling.LANCZOS);small.paste(z,(ix*72+20,y),z)
   sd.text((ix*72,0),i[-6:],fill=(30,30,30))
  canvas.save(d/f'compare_{level}.jpg',quality=90)
  small.save(d/f'compare_{level}_32px.jpg',quality=95)
 (d/'shaded_compare.json').write_text(json.dumps(report,indent=2)+'\n')
 print(n,len(report),[(size,min(x['comparison'][size]['alpha_iou'] for x in report),max(x['comparison'][size]['mean_rgb_abs'] for x in report)) for size in ['160','32']])
