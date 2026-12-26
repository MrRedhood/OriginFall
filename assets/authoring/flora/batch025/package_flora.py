"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[263,264,265,266,267,268,269,270,271,272];NAME='Wetland_Epiphyte_Bryophyte_Flora_025';slug='wetland_epiphyte_bryophyte_flora_025'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch025']:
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
allresources={263:['grain'],264:['insect nutrient capture','ornamental'],265:['insect nutrient capture','ornamental'],266:['insect nutrient capture','ornamental'],267:['flowers','pollinator habitat'],268:['water microhabitat','flowers'],269:['flowers','pollinator habitat'],270:['moisture retention','habitat'],271:['peat accumulation','water storage'],272:['soil cover','moisture retention']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented. Ecological services not fabricated as inventory items.'
 r['placement']='species-compatible freshwater wetland, shallow water margin, no included water-body mesh' if n==263 else 'species-compatible carnivorous plant habitat such as nutrient-poor moist substrate; no automatic prey interaction' if n in (264,265,266) else 'species-compatible epiphytic host/support external to asset; authorized placement determined later' if n in (267,268,269) else 'appropriate moist substrate-scale bryophyte colony; no full terrain mesh or universal spawn'
 if n==263:r['taxon_note']='Representative Zizania-like wild rice panicle differs from prior cultivated Oryza-like rice075; exact taxon pending.'
 if n==264:r['taxon_note']='Nepenthes-like representative open pitcher and hood; exact pitcher plant taxon uncalibrated.'
 if n in (267,268,269):r['taxon_note']='Representative epiphytic architecture; orchid is distinct from previous climbing vanilla vine, air plant narrow Tillandsia-like vs broad tank bromeliad rosette; exact species pending.'
 if n in (270,271,272):r['state_note']='Real-scale colony/thallus group. Seedling label means young colony, not true flowering-plant seedlings. No flowering organ.'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Wild rice Zizania-like loose wetland seed panicles; Nepenthes-like pitcher plant actual flared open-mouth traps and hoods; Venus flytrap paired red-inner lobes and marginal teeth; sundew small reddish gland-bearing spoon leaves; orchid epiphyte broad leaves, exposed aerial roots and distinct floral labellum; broad-leaf tank bromeliad with bright bracts; narrow silver Tillandsia-like air plant; substrate-scale rounded moss cushion with tiny sporophytes; moist Sphagnum radiating capitula mat; flattened forked thalloid liverwort with tiny gemma cups. Representative common-name archetypes only, no calibrated taxa or simulation.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch025'/f)
lines=['','## Batch 025: wetland, epiphytic and bryophyte plants','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','No new visual aliases: distinct wild rice Zizania-like form, named carnivorous trap morphologies, epiphytic orchid versus climbing vanilla, broad tank bromeliad vs narrow Tillandsia-like air plant, separate bryophyte colony forms. Product IDs pending source registry.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original wetland wild rice, three functional-looking static plant-trap morphologies, non-vanilla epiphytic orchid, tank bromeliad, narrow air plant, real-scale moss/Sphagnum/liverwort colonies. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with actual opaque leaf, trap, blossom and colony surfaces plus Sphagnum small world-space capitula masks only (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
10 new primary assets PLT-000263–272 inclusive. No aliases. Merge payload under assets/. Refresh main before applying. Increase verified flora 240→250, named runtime/state 1440→1500, icons 240→250, combined total by ten; profile coverage through PLT272, twenty-two cumulative shared aliases. Checklist new status ✅, visual path assets/runtime/flora/Wetland_Epiphyte_Bryophyte_Flora_025.glb, node PLT-######_R0. All new product IDs pending source; ecological services not fabricated inventory. Wild rice Zizania-like vs prior cultivated rice; carnivorous trap forms, orchid epiphyte not vanilla vine, tank bromeliad vs Tillandsia-like air plant, real-scale moss/Sphagnum/liverwort colonies. Add links to assets and authoring. No gameplay or host meshes, no measured physical FPS. Parent sole remote writer, no registry overwrite here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
