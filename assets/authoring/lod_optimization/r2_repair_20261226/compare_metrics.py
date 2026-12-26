from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np,sys,json
p=Path(sys.argv[1]);names=sys.argv[2:];out=Image.new('RGB',(960,260*len(names)),(110,126,130));dr=ImageDraw.Draw(out);r=[]
for i,n in enumerate(names):
 views=[]
 for k in range(2):
  a,b=[Image.open(p/f'{n}_{k}_{t}.png').convert('RGBA') for t in ('before','after')]
  aa,bb=np.array(a)/255,np.array(b)/255;ma,mb=aa[:,:,3]>.5,bb[:,:,3]>.5;inter=ma&mb;union=ma|mb
  iou=float(inter.sum()/union.sum());rgb=float(np.abs(aa[:,:,:3]-bb[:,:,:3])[inter].mean());views.append({'silhouette_iou':round(iou,5),'mean_rgb_error':round(rgb,5)})
  for j,img in enumerate([a,b]):
   tile=Image.new('RGBA',img.size,(110,126,130,255));tile.alpha_composite(img);x=(k*2+j)*240;y=i*260;out.paste(tile.convert('RGB').resize((240,240)),(x,y));dr.text((x+5,y+241),f'{n} {"old" if j==0 else "new"} view{k+1}',fill='white')
 ok=all(v['silhouette_iou']>=.90 and v['mean_rgb_error']<=.10 for v in views);r.append({'mesh':n,'views':views,'visual_threshold_pass':ok});print(n,views,ok)
out.save(p/'qa_contact.jpg',quality=90);(p/'visual_metrics.json').write_text(json.dumps(r,indent=2))
