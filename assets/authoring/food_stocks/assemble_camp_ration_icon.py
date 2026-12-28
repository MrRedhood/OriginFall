"""Create exact resource/asset icon and profile from actual selected R0 Blender render."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import hashlib,json
root=Path(__file__).resolve().parents[3];p=root/'docs/assets/camp_fruit_nut_ration_manifest.json';m=json.loads(p.read_text())
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
im=Image.open(root/'qa/camp_ration_R0.png').convert('RGBA');assert im.getbbox()
cropped=im.crop(im.getbbox());cropped.thumbnail((150,150),Image.Resampling.LANCZOS);icon=Image.new('RGBA',(160,160));icon.alpha_composite(cropped,((160-cropped.width)//2,(160-cropped.height)//2))
ip=root/'assets/icons/food_stocks/camp_fruit_nut_ration_icon.png';icon.save(ip,optimize=True)
gallery=Image.new('RGB',(4*420,450),(32,38,43));draw=ImageDraw.Draw(gallery)
for i,view in enumerate(['R0','R1','R2','top']):
 im=Image.open(root/'qa'/f'camp_ration_{view}.png').convert('RGBA');im.thumbnail((420,420),Image.Resampling.LANCZOS);gallery.paste(im,(i*420,0),im)
 draw.text((i*420+12,425),f'Camp ration · {view}',fill=(230,234,240),font=ImageFont.truetype('DejaVuSans.ttf',15))
gallery.save(root/'assets/qa/food_stocks/camp_fruit_nut_ration_gallery.jpg',quality=92)
r={'pack':ip.name,'rect':[0,0,160,160],'asset_id':m['id']}
m['icon']=r;m['icon_pack']={'repository_path':str(ip.relative_to(root)),'sha256':sha(ip)}
m['source_sha256']=sha(root/m['source']);m['pack_sha256']=sha(root/m['pack']);m['pack_bytes']=(root/m['pack']).stat().st_size
m['canonical_recipe_ids']=['camp_prepare_dried_fruit_nut_ration','camp_prepare_fresh_fruit_nut_ration']
m['canonical_catalog_sha256']='869f9f79e1968fff5d0886600f7b76c8a9c2ace2d7f26343b561e4cceb95bafc'
p.write_text(json.dumps(m,indent=2)+'\n')
profile={'name':'Camp fruit-and-nut ration','category':'Food or ingredient stock visual','description':'A modest hand-woven shallow tray containing mixed dark dried-looking berry pieces, irregular golden wild-fruit bits and warm tan hazelnut kernels. Represents a prepared camp ration stock rather than a modern plated dish, living plant or generic dried forage.','use':'Canonical prepared camp food stock for future food distribution and consumption systems; the current appearance does not introduce nutrition, feeding or shelf-life mechanics.','find':'Stone Age completed communal hearth (BLD-000031), using the exact in-game ration routes and owned gathered ingredients. Not a natural gatherable object.','acquire':'Two exact canonical game-stock recipes use owned finite ingredients, a completed hearth, food.hearth knowledge and assigned crew. See the recipe panel for verified game transaction requirements; the visual grants no inventory or work.','status':'verified visual; exact canonical game-stock reference, no new operational mechanic','source':'docs/assets/camp_fruit_nut_ration_status.md','resource_id':'camp_fruit_nut_ration','era':'Stone Age','staged_recipe_links':m['canonical_recipe_ids'],'appearance_role':'prepared_inventory_stock'}
(root/'docs/assets/camp_fruit_nut_ration_profile_addition.json').write_text(json.dumps({'schema':1,'records':{m['id']:profile}},indent=2)+'\n')
(root/'docs/assets/camp_fruit_nut_ration_icon_addition.json').write_text(json.dumps({'schema':1,'packs':{ip.name:m['icon_pack']},'assets':{m['id']:r},'resources':{m['resource_id']:r}},indent=2)+'\n')
