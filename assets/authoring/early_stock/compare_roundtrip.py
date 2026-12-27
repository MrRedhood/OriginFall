"""Compare actual authored versus round-trip GLB renders, make visual QA contact."""
import sys,json,pathlib,numpy as np
from PIL import Image,ImageDraw
p=pathlib.Path(sys.argv[1]);d=json.loads((p/'manifest.json').read_text())
out=Image.new('RGB',(1200,8*290),(47,55,52));dr=ImageDraw.Draw(out)
lods=Image.new('RGB',(1050,8*300),(47,55,52));dl=ImageDraw.Draw(lods);checks=[]
for i,r in enumerate(d['assets']):
 for j,t in enumerate(['R0','R1','R2']):
  a=Image.open(p/f"{r['id']}_{t}.png").convert('RGBA');b=Image.open(p/f"{r['id']}_{t}_rt.png").convert('RGBA')
  A=np.asarray(a);B=np.asarray(b);ma=A[:,:,3]>80;mb=B[:,:,3]>80
  assert ma.sum()>250 and mb.sum()>250
  iou=(ma&mb).sum()/(ma|mb).sum();mae=np.abs(A[:,:,:3].astype('int16')-B[:,:,:3].astype('int16'))[ma&mb].mean()
  checks.append({'id':r['id'],'tier':t,'alpha_iou':float(iou),'shared_alpha_rgb_mae':float(mae),'source_visible_pixels':int(ma.sum()),'roundtrip_visible_pixels':int(mb.sum())})
  assert iou>.95,(r['id'],t,iou)
  im=a.copy();im.thumbnail((330,260));x=j*350;y=i*300
  lods.paste(im,(x+(350-im.width)//2,y),im);dl.text((x+6,y+263),r['id']+" "+t+" "+r['shape'],fill=(224,230,220))
  if t=='R0':
   for k,(im,label) in enumerate([(a,'source R0'),(b,'GLB R0')]):
    im.thumbnail((380,255));x=k*400;y=i*290;out.paste(im,(x+(400-im.width)//2,y),im);dr.text((x+8,y+260),r['id']+' '+label+' '+r['shape'],fill=(228,230,220))
  elif t=='R2':
   im=b.copy();im.thumbnail((380,255));x=800;y=i*290;out.paste(im,(x+(400-im.width)//2,y),im);dr.text((x+8,y+260),r['id']+' GLB R2 '+r['shape'],fill=(228,230,220))
out.save(p/'roundtrip_contact.jpg',quality=90);lods.save(p/'preview_lods.jpg',quality=90)
(p/'roundtrip_metrics.json').write_text(json.dumps(checks,indent=2)+'\n')
print('ROUNDTRIP',len(checks),'alpha IoU minimum',min(c['alpha_iou'] for c in checks),'shared alpha RGB MAE max',max(c['shared_alpha_rgb_mae'] for c in checks))
