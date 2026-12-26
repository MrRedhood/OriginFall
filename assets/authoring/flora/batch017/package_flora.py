"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[170,171,173,174,175,176,177,178,179,180];NAME='Wetland_Marine_Flora_017';slug='wetland_marine_flora_017'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch017']:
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
allresources={170:['sandalwood_heartwood'],171:['common_reed','common_reed_culms','common_reed_leaves'],173:['papyrus_stalk'],174:['bulrush_stem','bulrush_stems','bulrush_rhizomes'],175:['sedge_fiber','sedge_stems','sedge_seeds'],176:['water_lily_seed','water_lily_rhizomes','water_lily_seeds'],177:['lotus_rhizome','lotus_seeds','lotus_rhizomes'],178:['kelp'],179:['nori_seaweed'],180:['dulse_seaweed']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=allresources[n];r['placement']='submerged marine visual, holdfast anchored to appropriate seabed' if n>=178 else 'water-surface pad; placement relative to water level must be resolved during game integration' if n in (176,177) else 'wetland substrate, no universal placement' if n>=171 else 'appropriate woodland site'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Sandalwood broadleaf crown, articulated reed panicles, papyrus terminal umbels, bulrush bare culms with lateral clusters, sedge tuft, notched floating lily pads with cream flowers, raised lotus round pads and pink flowers, broad golden kelp ribbons, flattened purple nori blades and branched red dulse. Common-name archetypes only; taxon-specific biology/yields pending. Marine macroalgae have no true flowers/seeds/terrestrial roots.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={'PLT-000172':{'alias_of':'PLT-000045','reason':'Cattail leaves and seed fluff share existing cattail rhizome plant visual. Separate inventory resources; no additional primary count.','resource_references':['cattail_leaf','cattail_leaves','cattail_seed_fluff']}}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch017'/f)
lines=['','## Batch 017: sandalwood, wetlands and marine macroalgae','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','Shared visual (not a new primary asset): PLT-000172 Cattail → PLT-000045 Cattail rhizome. Existing harvest IDs remain separate.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original sandalwood, distinct wetland culms/tussocks, floating lily versus raised lotus pads and three different marine algae silhouettes. Actual Godot 60 meshes, unique primary geometry, zero degenerates, editable 70 source meshes, two packed textures. Far geometry (not billboard), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text('''# Merge instructions (parent sole remote writer)
10 new verified primary assets PLT-000170,171,173,174,175,176,177,178,179,180. PLT-000172 shared alias to PLT-000045, no new primary. Merge payload files under assets/. Update latest main's status and checklist after refreshing its current counts; do not replace with this stage's stale baseline. Increase verified flora 160→170, flora runtime 960→1020, icons 160→170, combined total by ten. Source profiles coverage 000001–000180, ten shared aliases (previous nine + cattail). Use flora_status_append.md for exact per-ID rows. Checklist new rows status ✅, path assets/runtime/flora/Wetland_Marine_Flora_017.glb, name and named node PLT-######_R0. Alias status SHARED_VISUAL and copy existing PLT-000045 path/visual identifiers; separate inventory resources. Add instruction link for all asset and authoring paths, with common-name taxa uncalibrated, submerged marine placement and water pad surface anchor deferred, R2 low geometry, no measured physical FPS. Payload files are actual checked outputs; no status registry files overwritten here.
''')
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
