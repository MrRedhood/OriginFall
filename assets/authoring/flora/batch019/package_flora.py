"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[193,194,195,196,197,198,199,200,201,202];NAME='Forest_Coastal_Ornamental_Flora_019';slug='forest_coastal_ornamental_flora_019'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch019']:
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
allresources={193:['timber','seeds'],194:['timber','seeds'],195:['shore stabilization','nursery habitat'],196:['shore stabilization','woody biomass'],197:['wood','nitrogen-rich leaf litter'],198:['wood','browse'],199:['wood','shade'],200:['seeds','leaves'],201:['flowers','shade'],202:['leaves','seed oil','timber']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented. Ecosystem services are not inventory items.'
 r['placement']='suitable intertidal brackish/saline coastal sediment; root geometry above grade, water surface separate' if n in (195,196) else 'temperate wetland or river margin' if n==197 else 'species-appropriate woodland or cultivated planting site; not universal climate placement'
 if n in (193,194):r['taxon_note']='Representative giant-sequoia-like and coast-redwood-like forms respectively; distinct common-name rows, exact taxa pending.'
 if n==199:r['taxon_note']='Plane-tree-like sycamore visual with palmate foliage and exfoliating bark; exact common-name taxon pending.'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Giant-sequoia massive red fluted trunk and broad conical crown; tall slim coast redwood; red mangrove above-grade stilt roots; black mangrove pencil pneumatophores; alder wetland spreading crown; aspen pale bole and round foliage; sycamore exfoliating bark and palmate leaves; Ginkgo notched fans; jacaranda lavender blossom sprays; neem simply pinnate serrated foliage. Common-name archetypes only, not calibrated taxa or simulation.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch019'/f)
lines=['','## Batch 019: forest, coastal and ornamental trees','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','No new shared visual aliases. All ten resource IDs pending source registry mapping; do not invent. Sequoia and redwood treated as distinct giant sequoia and coast redwood common-name representative visuals, exact taxa pending.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original forest/coastal/ornamental trees with distinct architectures, leaf/flower textures and bark atlas. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with species-specific masked world-space canopy sprays (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
10 new primary assets PLT-000193–202 inclusive; no additional aliases. Merge payload files under assets/. Refresh main before applying. Increase verified flora 180→190, flora runtime 1080→1140, icons 180→190, combined total by ten. Profile coverage 000001–000202, twelve cumulative shared aliases. Use flora_status_append.md for exact per-ID rows. Checklist new rows status ✅, path assets/runtime/flora/Forest_Coastal_Ornamental_Flora_019.glb, name and named node PLT-######_R0. All resource-ID mappings remain pending in source and must not be invented; ecosystem services not invented as inventory resources. Add links to asset and authoring paths, common-name taxa not calibrated, no gameplay, no measured FPS. Actual checked outputs; no registry files overwritten here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
