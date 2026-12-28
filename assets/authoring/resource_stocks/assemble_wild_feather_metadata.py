"""One genuine inventory icon from actual render and exact resource binding."""
import json,hashlib,io,struct,sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
from wild_feather_specs import OUT,QA,AID,RID,BASE,NAME,ICON
repo=Path(sys.argv[1]).resolve();catalog=json.loads((repo/'world_generation/data/production_catalog.json').read_text())
canonical=catalog['resources'][RID]
assert canonical['id']==RID and canonical['name']==NAME and canonical['category']=='Animal products' and canonical['era']=='Stone Age' and canonical['source']=='Wild bird habitats'
assert not [r for r in catalog['recipes'] if RID in r['inputs'] or RID in r['outputs']]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def digest(x):return hashlib.sha256(json.dumps(x,ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()).hexdigest()
mp=OUT/'docs/assets/wild_feather_stock_manifest.json';m=json.loads(mp.read_text());r=m['records'][0]
# Use actual diagonal silhouette on icon so slender shaft and barred vane are
# visible on small touch controls. A representative single feather, not count.
im=Image.open(QA/'renders'/f'{AID}_top.png').convert('RGBA').rotate(-38,resample=Image.Resampling.BICUBIC,expand=True)
bbox=im.getchannel('A').getbbox();assert bbox;im=im.crop(bbox);im.thumbnail((118,118),Image.Resampling.LANCZOS)
icon=Image.new('RGBA',(128,128));icon.alpha_composite(im,((128-im.width)//2,(128-im.height)//2))
path=OUT/'assets/icons/resource_stocks'/ICON;icon.save(path,optimize=True);assert Image.open(path).size==(128,128)
row={'pack':ICON,'rect':[0,0,128,128],'asset_id':AID};pack={'repository_path':str(path.relative_to(OUT)),'sha256':sha(path)}
icons={'schema':1,'packs':{ICON:pack},'assets':{AID:row},'resources':{RID:row}}
glb=(OUT/r['pack']).read_bytes();magic,v,total=struct.unpack_from('<4sII',glb);assert magic==b'glTF' and v==2 and total==len(glb)
n,typ=struct.unpack_from('<I4s',glb,12);assert typ==b'JSON';g=json.loads(glb[20:20+n]);bin=glb[n+28:];textures=[]
assert len(g['images'])==3 and len(g['materials'])==1
for k in ('albedo','normal','roughness'):
 mat=g['materials'][0];idx=(mat['normalTexture'] if k=='normal' else mat['pbrMetallicRoughness']['baseColorTexture'] if k=='albedo' else mat['pbrMetallicRoughness']['metallicRoughnessTexture'])['index']
 tex=g['images'][g['textures'][idx]['source']];view=g['bufferViews'][tex['bufferView']];raw=bin[view.get('byteOffset',0):view.get('byteOffset',0)+view['byteLength']]
 image=Image.open(io.BytesIO(raw)).convert('RGB');source=QA/'atlas'/f'{k}.png';src=Image.open(source).convert('RGB');assert image.size==src.size==(512,512)
 record={'kind':k,'name':tex['name'],'resolution':[512,512],'bytes':len(raw),'sha256':hashlib.sha256(raw).hexdigest(),'source_sha256':sha(source)}
 if k=='roughness':
  assert image.getchannel('G').tobytes()==src.getchannel('G').tobytes() and mat['pbrMetallicRoughness']['metallicFactor']==0
  record['exact_green_sha256']=hashlib.sha256(image.getchannel('G').tobytes()).hexdigest()
 else:assert raw==source.read_bytes()
 textures.append(record)
r.update({'source_sha256':sha(OUT/r['source']),'pack_sha256':sha(OUT/r['pack']),'pack_bytes':len(glb),'icon':row,'icon_pack':pack,'texture_maps':textures,'canonical_resource_sha256':digest(canonical),'canonical_source':canonical['source'],'canonical_era':canonical['era'],'canonical_catalog_use':canonical['uses'],'canonical_recipe_ids':[]})
profile={'name':NAME,'category':'Resource or resource-site visual','description':'One original asymmetrical gently arcing gray-brown naturally shed wild feather with a fine tapered ivory-gray quill, subtle irregular crossbars and individual vane grooves. It is a generic representative, not identification of an exact wild bird.', 'use':'Collectible animal-derived game stock. No verified current production recipe, nutrition, hunting or other new operation is granted by this visual. Feathers are not an edible food stock.', 'find':'Actual eligible mature wild bird habitats including eagle, falcon, owl, raven, parrot and woodpecker families, when the existing dry local natural shedding route produces a genuine nearby site.', 'acquire':'Collect an actual naturally shed feather stock site within the supported local range and eligible dry conditions before expiry. No harm, invented wildlife population or guaranteed resource is implied.', 'status':'Verified exact canonical resource stock icon and original independently addressable 3D reference. The representative single feather visual does not set stock amount, site creation rates or physical placement. Poultry feathers and down remain distinct.', 'source':'docs/assets/wild_feather_stock_status.md','appearance_role':'Naturally shed wild bird feather stock','resource_id':RID,'source_reference_id':RID,'source_name':NAME,'era':'Stone Age','catalog_use':canonical['uses'],'catalog_source':canonical['source_document'],'staged_recipe_links':[],'authoring_manifest':'docs/assets/wild_feather_stock_manifest.json','visual_lod_triangles':{k:v['triangles'] for k,v in r['lods'].items()},'visual_binding_status':'Exact canonical inventory resource icon and independently addressable 3D stock reference; runtime site scatter not asserted'}
m['records']=[r];mp.write_text(json.dumps(m,indent=2)+'\n')
(OUT/'docs/assets/wild_feather_stock_profile_additions.json').write_text(json.dumps({'schema':1,'records':{AID:profile}},indent=2,ensure_ascii=False)+'\n')
(OUT/'docs/assets/wild_feather_stock_icon_additions.json').write_text(json.dumps(icons,indent=2)+'\n')
gallery=Image.new('RGB',(1160,330),(31,38,42));draw=ImageDraw.Draw(gallery);font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',17)
for i,t in enumerate(['R0','R1','R2','top']):
 im=Image.open(QA/'renders'/f'{AID}_{t}.png').convert('RGBA');im.thumbnail((280,285));gallery.paste(im,(i*290+(290-im.width)//2,26),im);draw.text((i*290+8,312),f'{AID} • {t}',font=font,fill=(233,239,241))
gallery.save(OUT/'docs/assets/previews/wild_feather_stock_gallery.jpg',quality=93,optimize=True)
print('WILD_FEATHER_EXACT_METADATA',RID,AID,r['canonical_resource_sha256'],'one actual 128-square icon')
