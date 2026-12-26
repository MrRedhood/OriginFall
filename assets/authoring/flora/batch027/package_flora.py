"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[283,284,285,286,287,288,289,290,291,292,293];NAME='Fictional_Biome_Flora_027';slug='fictional_biome_flora_027'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch027']:
 (out/q).mkdir(parents=True,exist_ok=True)
manifest=json.loads((p/'manifest_validated.json').read_text());assert len(manifest['records'])==11
def card(im,file,rect):
 a=Image.open(file).convert('RGBA');a.thumbnail((rect[2],rect[3]),Image.Resampling.LANCZOS);x=rect[0]+(rect[2]-a.width)//2;y=rect[1]+(rect[3]-a.height)//2;im.paste(a,(x,y),a)
def sheet(name,labels,sz,columns):
 w,h=sz;rows=(len(ids)+columns-1)//columns
 im=Image.new('RGB',(w*columns,(h+22)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,label in enumerate(labels):
  for i,n in enumerate(ids):
   aid=f'PLT-{n:06}';x=i%columns*w;y=(j*rows+i//columns)*(h+22);card(im,p/(f'{aid}_{label}.png' if label=='MASTER' else f'{aid}_{label}_exported.png'),(x,y,w,h));d.text((x+4,y+h+3),f'{aid} {label}',fill='white')
 im.save(out/'assets/qa'/name,quality=90)
sheet(slug+'_contact.jpg',['MASTER','R0'],(280,280),6);sheet(slug+'_lods.jpg',['R1','R2'],(180,180),11);sheet(slug+'_states.jpg',['seedling','harvested','dead'],(180,180),11)
small=Image.new('RGB',(990,112),(57,69,69));dd=ImageDraw.Draw(small)
for j,l in enumerate(['R0','R2']):
 for i,n in enumerate(ids):
  card(small,p/f'PLT-{n:06}_{l}_exported.png',(i*90+29,j*56,32,32));dd.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=95)
atlas=Image.new('RGBA',(768,256));rects={}
for i,n in enumerate(ids):
 aid=f'PLT-{n:06}';im=Image.open(p/f'{aid}_map.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%6*128,i//6*128;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{NAME}_map.png',optimize=True)
allresources={283:['dense structural wood'],284:['fiber','wetland filtration'],285:['desert fruit','ornamental'],286:['subtle bioluminescent foliage'],287:['weather-resistant bark'],288:['aquatic biomass'],289:['sweet fruit'],290:['fire-following nectar'],291:['insulating fiber'],292:['climbing fiber','fruit'],293:['edible berries']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented. Habitat/wetland filtration not inventory.'
 r['placement']='species-compatible woodland per canon, exact fictional ecology unresolved' if n in (283,287) else 'wetland source habitat per canon' if n==284 else 'arid scrub/rocky desert per canon' if n==285 else 'aquatic fictional habitat, exact water conditions pending' if n==288 else 'rare fictional biome per canon, exact habitat requirements/calibration pending; climbing support external' if n in (289,292) else 'rare fictional biome per canon, exact habitat requirements/calibration pending'
 r['fiction_note']='Representative visual interpretation of canonical name, anatomy and stated harvest traits; no invented physical properties, thresholds, processing, edible safety beyond canon or gameplay.'
 if n==286:r['fiction_note']='Canonical subtle bioluminescent foliage represented as faint isolated emissive texture on mature fronds only. No dynamic light entity, shader-driven gameplay, harvest effect or fabricated bioluminescence strength in canon.'
manifest['map_atlas']={'file':NAME+'_map.png','width':768,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='77 meshes (11 master, 66 runtime/state), three packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Ironroot thick fluted hardwood trunk and spreading crown; Mistcap wetland reed pale clustered cap panicles; Starglass waxy pale ribbed cactus and desert fruit (not actual glass); Glowfern curved mature fronds with subtle isolated emissive texture; Stormbark cedar tall deeply fissured conifer-like crown; Deepwater ribbonweed submerged curved lamina; Amberfruit looping climber with amber-colored fruit; Ashflower low grey-green shrub and warm flowers; Frostsilk pale fine silky plumes; Skyvine climbing stems and tendrils with contrasting fruit; Duskberry shrub dark indigo berries. Representative fictional art based on canonical name, anatomy and stated harvest traits, not calibrated biology/mechanics.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={}
# Actual imported dark renders. Alpha-transparent background, samples compared
# only across opaque pixels. A non-glowing reference shares the same masked
# material but its atlas texels are black. This is a visual QA, not physics.
import numpy as np
glow=Image.open(p/'PLT-000286_dark_exported.png').convert('RGBA')
ref=Image.open(p/'PLT-000283_dark_exported.png').convert('RGBA')
def opaque_stats(im):
 a=np.asarray(im);rgb=a[:,:,:3][a[:,:,3]>200];assert len(rgb)>0
 return {'pixels':len(rgb),'mean_rgb':float(rgb.mean()),'max_rgb':int(rgb.max())}
gs,rs=opaque_stats(glow),opaque_stats(ref);assert gs['mean_rgb']>rs['mean_rgb']+1.0,(gs,rs)
dark=Image.new('RGB',(960,344),(10,14,17));d=ImageDraw.Draw(dark)
for j,(im,label) in enumerate([(Image.open(p/'PLT-000286_R0_exported.png'),'Glowfern daylight'),(glow,'Glowfern no ambient/Sun'),(ref,'Ironroot no ambient/Sun')]):
 card(dark, p/(['PLT-000286_R0_exported.png','PLT-000286_dark_exported.png','PLT-000283_dark_exported.png'][j]),(j*320,0,320,320));d.text((j*320+8,324),label,fill='white')
dark.save(out/'assets/qa'/f'{slug}_glowfern_dark.jpg',quality=92)
manifest['verification']['dark_comparison']={'glowfern':gs,'non_emitting_reference':rs,'no_ambient_or_sun':True,'scope':'Actual imported GLB dark render with no dynamic light; not gameplay.'}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch027'/f)
lines=['','## Batch 027: final fictional biome botanical profiles','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','No new visual aliases. Final PLT283–293 complete source botanical profile coverage 293 (271 unique primary assets plus 22 shared visual aliases cumulative). Fictional canon traits interpreted visually only, all product IDs pending.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Glowfern dark render](../../assets/qa/{slug}_glowfern_dark.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original fictional tree, reed, cactus, fern, aquatic ribbon, vine, shrub and grass forms. Actual Godot 66 meshes, eleven unique primary geometries, zero degenerates, editable 77 source meshes, three packed textures (two shared materials). Far geometry uses actual opaque anatomy and masked world-space foliage/plumes, isolated faint Glowfern emission texture (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
11 new primary assets PLT-000283–293 inclusive. No aliases. Final botanical profile coverage 293 = 271 primary visuals + 22 shared visual aliases. Merge payload under assets/. Refresh main before applying. Increase verified flora 260→271, named runtime/state 1560→1626, icons 260→271, combined total by eleven; profile coverage through PLT293. Checklist new status ✅, visual path assets/runtime/flora/Fictional_Biome_Flora_027.glb, node PLT-######_R0. All new product IDs pending and ecosystem services not fabricated inventory. Two shared materials with 3 packed textures, including faint isolated mature Glowfern emissive atlas region; dark comparison and actual Godot emission validated, no dynamic lights. Fictional names/traits artistic representative, no invented mechanics or medicinal effects. Add asset/authoring links and final BOTANICAL profile count not gameplay completeness; new canonical crop CRP registry separately. No game implementation or measured physical FPS, parent sole remote writer, no registry overwrite here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
