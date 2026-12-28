#!/usr/bin/env python3
"""Canonical resource/profile/icon bindings from actual model renders only."""
import hashlib,io,json,sys,struct
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
from botanical_seed_specs import OUT,QA,SPECS,CANONICAL_USE
repo=Path(sys.argv[1]).resolve();catalog=json.loads((repo/'world_generation/data/production_catalog.json').read_text())
plant_profiles=json.loads((repo/'world_generation/game/data/asset_profiles/PLT.json').read_text())['records']
manifest_path=OUT/'docs/assets/botanical_seed_stocks_manifest.json';m=json.loads(manifest_path.read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def digest(v):return hashlib.sha256(json.dumps(v,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
def glb(p):
 raw=p.read_bytes();magic,version,size=struct.unpack_from('<4sII',raw);assert magic==b'glTF' and version==2 and size==len(raw)
 n,typ=struct.unpack_from('<I4s',raw,12);assert typ==b'JSON'
 g=json.loads(raw[20:20+n]);bn,bt=struct.unpack_from('<I4s',raw,20+n);assert bt==b'BIN\x00';return g,raw[28+n:28+n+bn]
profiles={};icons={'schema':1,'packs':{},'assets':{},'resources':{}};gallery=Image.new('RGB',(1440,760),(29,38,43));draw=ImageDraw.Draw(gallery)
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',17)
small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',14)
draw.text((12,12),'OriginFall | Two independent original botanical planting stocks',font=font,fill=(235,239,239))
for j,r in enumerate(m['records']):
 aid=r['id'];s=SPECS[aid];rid=s['resource_id'];pid=s['plant_id'];canonical=catalog['resources'][rid]
 assert canonical['name']==s['canonical_name'] and canonical['category']=='Named botanical materials' and canonical['era']=='Stone Age' and canonical['source']==s['canonical_source'] and canonical['uses']==CANONICAL_USE
 assert pid in plant_profiles and rid==r['resource_id'] and pid==r['source_plant_id']
 recipe_ids=[x['id'] for x in catalog['recipes'] if rid in x['inputs'] or rid in x['outputs']]
 assert not recipe_ids,('New recipe links require independently verified profile update',rid,recipe_ids)
 # Actual render pixels, not a generated unrelated icon; exact 128² canvas.
 im=Image.open(QA/'renders'/f'{aid}_R0.png').convert('RGBA');im.load();bbox=im.getchannel('A').getbbox();assert bbox
 crop=im.crop(bbox);crop.thumbnail((120,120),Image.Resampling.LANCZOS)
 icon=Image.new('RGBA',(128,128));icon.alpha_composite(crop,((128-crop.width)//2,(128-crop.height)//2))
 path=OUT/'assets/icons/resource_stocks'/s['icon'];icon.save(path,optimize=True);assert Image.open(path).size==(128,128)
 row={'pack':path.name,'rect':[0,0,128,128],'asset_id':aid}
 pack={'repository_path':str(path.relative_to(OUT)),'sha256':sha(path)}
 icons['packs'][path.name]=pack;icons['assets'][aid]=row;icons['resources'][rid]=row
 # Actual embedded texture bytes and pack/source receipts.
 g,bin=glb(OUT/r['pack']);textures=[]
 assert len(g['images'])==3
 for k in ('albedo','normal','roughness'):
  mat=g['materials'][0];index=(mat['normalTexture']['index'] if k=='normal' else mat['pbrMetallicRoughness']['baseColorTexture' if k=='albedo' else 'metallicRoughnessTexture']['index'])
  t=g['images'][g['textures'][index]['source']];vw=g['bufferViews'][t['bufferView']];raw=bin[vw.get('byteOffset',0):vw.get('byteOffset',0)+vw['byteLength']]
  im=Image.open(io.BytesIO(raw));assert im.size==(512,512)
  source_file=QA/'atlas'/aid/(k+'.png');original=source_file.read_bytes();original_image=Image.open(io.BytesIO(original)).convert('RGB');actual_image=im.convert('RGB')
  rec={'kind':k,'name':t['name'],'resolution':[512,512],'bytes':len(raw),'sha256':hashlib.sha256(raw).hexdigest(),'source_bytes':len(original),'source_sha256':hashlib.sha256(original).hexdigest()}
  if k=='roughness':
   # Blender's glTF exporter combines roughness with a default white
   # metallic channel. Scalar metallicFactor remains zero. The authored
   # green roughness and red channel pixels must be exactly unchanged.
   assert original_image.getchannel('R').tobytes()==actual_image.getchannel('R').tobytes()
   assert original_image.getchannel('G').tobytes()==actual_image.getchannel('G').tobytes()
   assert original_image.getchannel('B').getextrema()==(0,0) and actual_image.getchannel('B').getextrema()==(255,255) and mat['pbrMetallicRoughness']['metallicFactor']==0
   rec['exact_green_sha256']=hashlib.sha256(actual_image.getchannel('G').tobytes()).hexdigest();rec['runtime_packing']='Exact authored roughness green; constant white glTF metallic channel with metallicFactor 0.'
  else:assert raw==original,(aid,k,'albedo/normal must be byte-exact')
  textures.append(rec)
 r.update({'source_sha256':sha(OUT/r['source']),'pack_sha256':sha(OUT/r['pack']),'pack_bytes':(OUT/r['pack']).stat().st_size,'icon':row,'icon_pack':pack,'texture_maps':textures,'canonical_resource_sha256':digest(canonical),'canonical_source':canonical['source'],'canonical_era':'Stone Age','canonical_catalog_use':canonical['uses'],'canonical_recipe_ids':[]})
 profiles[aid]={
  'name':s['name'],'category':'Resource or resource-site visual','description':s['description'],
  'use':'Owned planting stock for the exact supported cultivation route. One owned seed establishes the corresponding herb plot; after 100 suitable in-game days the plot yields 12 corresponding leaf units once. Catalog purposes do not grant a medical effect or additional systems.',
  'find':f"{plant_profiles[pid]['name']} ({pid}); {s['habitat']}. Seed collection depends on an eligible nearby mature source, the local warm collection period and remaining finite source seed stock.",
  'acquire':'Collect the exact corresponding mature source’s separate finite seed bank when the actual game route allows; the bank cap is three units. Existing sowing consumes one owned seed. This visual does not grant stock or multiply seeds.',
  'status':'Verified original inventory/reference stock art and exact canonical resource icon. The number of visible seeds is illustrative, not inventory amount. No natural scatter or physical scene placement binding asserted.',
  'source':'docs/assets/botanical_seed_stocks_status.md','appearance_role':'Planting material / propagation stock',
  'resource_id':rid,'source_reference_id':rid,'source_name':canonical['name'],'source_plant_id':pid,
  'era':'Stone Age','catalog_use':canonical['uses'],'catalog_source':canonical['source_document'],
  'staged_recipe_links':[],'authoring_manifest':'docs/assets/botanical_seed_stocks_manifest.json',
  'visual_lod_triangles':{k:v['triangles'] for k,v in r['lods'].items()},
  'visual_binding_status':'Exact canonical inventory resource icon and independently addressable 3D stock reference, no natural-scatter binding'
 }
 for i,label in enumerate(['R0','R1','R2','top']):
  im=Image.open(QA/'renders'/f'{aid}_{label}.png').convert('RGBA');im.load()
  im.thumbnail((345,315),Image.Resampling.LANCZOS);x=i*360+(360-im.width)//2;y=48+j*354+(315-im.height)//2
  gallery.paste(im,(x,y),im);draw.text((i*360+8,48+j*354+317),f'{aid} • {s["name"]} • {label}',font=small,fill=(226,231,235))
gallery.save(OUT/'docs/assets/previews/botanical_seed_stocks_gallery.jpg',quality=92,optimize=True)
manifest_path.write_text(json.dumps(m,indent=2)+'\n')
(OUT/'docs/assets/botanical_seed_stocks_profile_additions.json').write_text(json.dumps({'schema':1,'records':profiles},ensure_ascii=False,indent=2)+'\n')
(OUT/'docs/assets/botanical_seed_stocks_icon_additions.json').write_text(json.dumps(icons,indent=2)+'\n')
print('BOTANICAL_SEED_METADATA_OK',len(profiles),'exact resource and source-plant records; two actual 128x128 icon bindings')
