"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[273,274,275,276,277,278,279,280,281,282];NAME='Fern_Tundra_Moonleaf_Flora_026';slug='fern_tundra_moonleaf_flora_026'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch026']:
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
allresources={273:['leaf biomass','habitat'],274:['forest understory habitat'],275:['silica-rich stems'],276:['groundcover','spores'],277:['browse','habitat'],278:['browse','soil cover'],279:['nectar','seeds'],280:['fodder','erosion control'],281:['nectar','ornamental'],282:['night-visible foliage','herbal ingredient']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented. Ecosystem services not fabricated as inventory goods.'
 r['placement']='species-compatible fern/spore plant habitat, suitable moisture and substrate; exact taxa pending' if n in (273,274,275,276) else 'species-compatible tundra/alpine site, short growing season; no snow mesh or universal tundra spawning' if n in (277,278,279,280,281) else 'rare fictional biome per canonical plan; exact ecology and thresholds unresolved'
 if n==273:r['taxon_note']='Bracken-like broad triangular tripinnate foliage distinct from earlier generic Fiddlehead52 fern.'
 if n==277:r['taxon_note']='Prostrate Arctic willow dwarf form differs from prior drooping willow tree055.'
 if n==278:r['taxon_note']='Ground-level dwarf birch shrub differs from prior birch tree147.'
 if n in (273,274,275,276):r['state_note']='Spore-bearing plant, no actual flowers/seeds. Seedling label means young shoot/fern growth, not a flowering-plant seedling.'
 if n==282:r['fiction_note']='Canonical night-visible foliage property; artistic pale light-reflective silver-blue curved leaves only. No shader light, night gameplay, medicinal efficacy or scientific properties claimed.'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Broad triangular tripinnate bracken fronds; tall fibrous-caudex tree fern crown; jointed silica-rich horsetail culms with radial whorls and strobili; creeping forked clubmoss microphyll shoots and spore cones; prostrate Arctic willow small silver oval leaves; dwarf birch low serrate-leaved shrub; four cupped golden Arctic poppy petals; pale tufted alpine snow grass seedheads; silver-white Edelweiss star bracts and yellow florets; fictional Moonleaf shrub silver-blue crescent foliage. Representative common-name and fictional design archetypes only, no calibrated biology or gameplay.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch026'/f)
lines=['','## Batch 026: fern, tundra and Moonleaf plants','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','No new visual aliases: truly distinct bracken/tree fern fronds, horsetail joints, clubmoss, prostrate Arctic willow and dwarf birch shrubs vs prior mature trees, native alpine blooms, fictional Moonleaf. Product IDs pending source registry.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original fern and spore-bearing species, tundra dwarf shrubby forms and alpine flowers, and fictional silver-blue Moonleaf foliage (visual only). Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with actual opaque stems, frond rachis and alpine floral anatomy; masked world-space fern pinnae and shrub leaves (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
10 new primary assets PLT-000273–282 inclusive. No aliases. Merge payload under assets/. Refresh main before applying. Increase verified flora 250→260, named runtime/state 1500→1560, icons 250→260, combined total by ten; profile coverage through PLT282, twenty-two cumulative shared aliases. Checklist new status ✅, visual path assets/runtime/flora/Fern_Tundra_Moonleaf_Flora_026.glb, node PLT-######_R0. All new product IDs pending source, ecological services not fabricated inventory. Distinct fern and spore architectures, tundra dwarf forms not duplicate trees, distinctive alpine flowers and fictional Moonleaf pale silver-blue foliage; no new fictional mechanics or night shader/medicinal claims. Add links to assets/authoring. No gameplay or measured physical FPS. Parent sole remote writer, no registry overwrite here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
