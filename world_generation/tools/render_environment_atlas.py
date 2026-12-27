from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import json,gzip
p=Path(__file__).resolve().parents[1]/'data'
raw=(p/'environment_gallery_samples.json').read_bytes() if (p/'environment_gallery_samples.json').exists() else gzip.decompress((p/'environment_gallery_samples.json.gz').read_bytes())
d=json.loads(raw);profiles=json.loads((p/'environment_profiles.json').read_text())
im=Image.new('RGB',(1800,1580),'#10202b');draw=ImageDraw.Draw(im)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';bold='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def f(n,b=False):return ImageFont.truetype(bold if b else font,n)
draw.text((45,28),'ORIGINFALL / ENVIRONMENT ATLAS',font=f(41,True),fill='#eef5f4')
draw.text((47,88),'54 seed-driven terrain provinces  •  41 natural  •  13 fictional  •  reference seed 20261227',font=f(23),fill='#abc4ca')
mapim=Image.open(p/'planet_environment_atlas.png').convert('RGB').resize((1700,850),Image.Resampling.NEAREST);im.paste(mapim,(50,135))
draw.text((50,1004),'NATURAL AND FICTIONAL PROVINCES',font=f(24,True),fill='#e7f0ee')
for k,a in enumerate(profiles):
    col=k//14;row=k%14;x=50+col*435;y=1055+row*34
    draw.rounded_rectangle((x,y+2,x+22,y+24),radius=4,fill=a['color'])
    draw.text((x+29,y+2),a['name'],font=f(17),fill='#a9eeee' if a['fictional'] else '#e3eceb')
draw.text((50,1543),'Macro-scale province candidates; actual local landforms, water boundaries, climate and habitat are queried at metre scale.',font=f(17),fill='#a2bdc4')
im.save(p/'planet_environment_overview.jpg',quality=91)
(p/'environment_gallery_samples.json.gz').write_bytes(gzip.compress(raw,mtime=0))
summary={'seed':d['seed'],'atlas_sha256':d['atlas_sha256'],'environment_sha256':d['environment_sha256'],'profile_counts':d['province_counts'],'landmass_count':len(d['landmasses']),'landmass_area_km2':sum(r['area_km2'] for r in d['landmasses']),'landmasses':d['landmasses'],'gallery_sites':[{'name':a['name'],'latitude_rad':a['lat'],'longitude_rad':a['lon'],'instances':len(a['natural']),'fictional':a['fictional']} for a in d['profiles']]}
(p/'environment_reference_manifest.json').write_text(json.dumps(summary,indent=2)+'\n')
