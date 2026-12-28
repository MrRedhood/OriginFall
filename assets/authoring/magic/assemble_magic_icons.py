"""Actual source-rendered folio icon and ten effect-reference atlas cells."""
import json,pathlib,hashlib
from PIL import Image,ImageDraw,ImageFont
root=pathlib.Path(__file__).resolve().parents[3];p=root/'docs/assets/magic_visuals_manifest.json';m=json.loads(p.read_text())
atlas=Image.new('RGBA',(4*160,3*160),(0,0,0,0));gallery=Image.new('RGB',(5*300,4*330),(22,26,33));d=ImageDraw.Draw(gallery);f=ImageFont.truetype('DejaVuSans.ttf',14)
def tile(path,j):
 im=Image.open(path).convert('RGBA');assert im.getbbox()
 crop=im.crop(im.getbbox());crop.thumbnail((146,146),Image.Resampling.LANCZOS);x=j%4*160;y=j//4*160
 atlas.alpha_composite(crop,(x+(160-crop.width)//2,y+(160-crop.height)//2))
 return [x,y,160,160]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
rect=tile(root/'qa/renders/PMC-000256.png',0)
for i,r in enumerate(m['records']):
 r['effect_reference_rect']=tile(root/'qa/renders'/f"{r['queue_id']}_13.png",i+1)
 for j,frame in enumerate([13,37]):
  x=i%5*300;y=(i//5*2+j)*330
  im=Image.open(root/'qa/renders'/f"{r['queue_id']}_{frame}.png").convert('RGBA');im.thumbnail((300,300));gallery.paste(im,(x,y),im)
  d.text((x+6,y+300),r['queue_id']+' · '+r['name'][:28],font=f,fill=(245,245,245));d.text((x+6,y+315),'frame '+str(frame),font=f,fill=(134,185,217))
path=root/'assets/icons/magic/originfall_magic_reference_icons.png';atlas.save(path,optimize=True)
gallery.save(root/'assets/qa/magic/magic_visuals_gallery.jpg',quality=92)
m['icon_pack']={'repository_path':str(path.relative_to(root)),'sha256':sha(path)}
m['records'][0]['primary']['icon']={'pack':path.name,'rect':rect,'asset_id':'PMC-000256'}
p.write_text(json.dumps(m,indent=2)+'\n')
profile={'name':'Illuminated research folio','category':'Civilian magic research equipment reference','description':'A hide-bound open folio with warm metal corner details, layered parchment leaves and original abstract illuminated manuscript marks. Optional separate glowing symbol animation is a cosmetic reference.','use':'Research-library or inventory visual reference; no knowledge, spell or skill is granted by this mesh.','find':'Intended Arcane University research context (MAG-001, profession reference 664). No automatic interior placement or job binding.','acquire':'No verified acquisition, construction, recipe or magical trigger. Reference visual only.','status':'verified visual; gameplay support not implemented','source':'docs/assets/magic_visuals_status.md','queue_id':'MAG-001','appearance_role':'inventory_reference'}
(root/'docs/assets/magic_profile_additions.json').write_text(json.dumps({'schema':1,'records':{'PMC-000256':profile}},indent=2)+'\n')
(root/'docs/assets/magic_icon_additions.json').write_text(json.dumps({'schema':1,'packs':{path.name:m['icon_pack']},'assets':{'PMC-000256':m['records'][0]['primary']['icon']}},indent=2)+'\n')
