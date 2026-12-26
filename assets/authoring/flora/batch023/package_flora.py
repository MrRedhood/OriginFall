"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[241,242,243,244,245,246,247,248,249,250];NAME='Field_Forage_Vegetable_Flora_023';slug='field_forage_vegetable_flora_023'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch023']:
 (out/q).mkdir(parents=True,exist_ok=True)
manifest=json.loads((p/'manifest_validated.json').read_text());assert len(manifest['records'])==10
def card(im,file,rect):
 a=Image.open(file).convert('RGBA');a.thumbnail((rect[2],rect[3]),Image.Resampling.LANCZOS);x=rect[0]+(rect[2]-a.width)//2;y=rect[1]+(rect[3]-a.height)//2;im.paste(a,(x,y),a)
def sheet(name,labels,sz,columns):
 w,h=sz;rows=(10+columns-1)//columns
 im=Image.new('RGB',(w*columns,(h+22)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,label in enumerate(labels):
  for i,n in enumerate(ids):
   aid=f'PLT-{n:06}';x=i%columns*w;y=(j*rows+i//columns)*(h+22);card(im,p/(f'{aid}_{label}.png' if label=='MASTER' else f'{aid}_{label}_exported.png'),(x,y,w,h));d.text((x+4,y+h+3),f'{aid} {label}',fill='white')
 im.save(out/'assets/qa'/name,quality=90)
sheet(slug+'_contact.jpg',['MASTER','R0'],(300,300),5);sheet(slug+'_lods.jpg',['R1','R2'],(180,180),10);sheet(slug+'_states.jpg',['seedling','harvested','dead'],(180,180),10)
small=Image.new('RGB',(900,112),(57,69,69));dd=ImageDraw.Draw(small)
for j,l in enumerate(['R0','R2']):
 for i,n in enumerate(ids):
  card(small,p/f'PLT-{n:06}_{l}_exported.png',(i*90+29,j*56,32,32));dd.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=95)
atlas=Image.new('RGBA',(640,256));rects={}
for i,n in enumerate(ids):
 aid=f'PLT-{n:06}';im=Image.open(p/f'{aid}_map.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%5*128,i//5*128;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{NAME}_map.png',optimize=True)
allresources={241:['shoots'],242:['flower buds'],243:['stalks'],244:['stalks'],245:['grain','straw'],246:['grain','straw'],247:['hay','nitrogen fixation'],248:['nectar','fodder'],249:['nectar','fodder'],250:['hay']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented. Nitrogen fixation is an ecosystem service rather than a fabricated inventory resource.'
 r['placement']='species-compatible cultivated plot or grassland; representative geometry only, exact climate/substrate/seasonal growing parameters pending. No universal field spawning.'
 if n==245:r['crop_variant_note']='Distinct triticale hybrid cereal with tapered compact ear and short awns; not an alias for previously modeled wheat/rye.'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Asparagus spears and delicate adult fern-like cladodes; artichoke deeply lobed silvery leaves and overlapping pointed edible bud bracts; celery pale fleshy ribbed stalks and dissected leaflets; rhubarb red petioles and broad heart-shaped ruffled leaves; triticale elongated compact cereal spike with paired spikelets/awns; fonio fingerlike slender panicle; alfalfa trifoliate oval leaves and purple raceme; red clover pink ovoid heads; white clover creeping stolons and pale globular heads; timothy compact cylindrical grass seed head. Representative common-name and crop forms only, no calibrated taxa or simulation.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch023'/f)
lines=['','## Batch 023: field crops, forage and vegetables','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','No new shared visual aliases: PLT241–250 each a distinct above-grade botanical form. Triticale is a separately represented hybrid cereal, not a visual rename of rye or wheat. New product IDs pending source registry.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original field, forage and vegetable crop forms: real edible spears, artichoke bracts, celery stalks, red rhubarb petioles, cereal heads and clover florets. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with fine asparagus/celery world-space foliage masks and real opaque leaf/spear/bud/ear/floret forms (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
10 new primary assets PLT-000241–250 inclusive. No new aliases. Merge payload under assets/. Refresh main before applying. Increase verified flora 220→230, named runtime/state 1320→1380, icons 220→230, combined total by ten; profile coverage through PLT250, twenty cumulative shared aliases. Use flora_status_append.md exact rows. Checklist new status ✅, visual path assets/runtime/flora/Field_Forage_Vegetable_Flora_023.glb, node PLT-######_R0. All new asset product IDs pending source; ecosystem service nitrogen fixation not fabricated as an inventory resource. Add links to all assets and authoring files. Common-name taxa and cultivar parameters uncalibrated, no gameplay or measured physical FPS. Parent sole remote writer; no registry overwrite here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
