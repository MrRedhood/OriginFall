"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[218,221,222,223,224,225,226,227,228,229];NAME='Spice_Coastal_Herb_Flora_021';slug='spice_coastal_herb_flora_021'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch021']:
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
allresources={218:['berries','oil'],221:['vanilla pods'],222:['peppercorns'],223:['bark spice'],224:['flower buds'],225:['seeds','mace'],226:['seed pods'],227:['rhizomes'],228:['rhizomes'],229:['stigmas']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented.'
 r['placement']='species-compatible coastal or open temperate shrub habitat; no universal coastal placement' if n==218 else 'warm humid tropical climate, climbing host/support external to the asset' if n in (221,222) else 'species-compatible tropical soil and moisture; no underground rhizome meshes' if n in (223,224,225,226,227,228) else 'temperate seasonal sunny site with well-drained soil, exact season/phenology pending calibration'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Sea buckthorn thorny branching with silver lance foliage and orange fruits; vanilla orchid climbing thick elliptical leaves, pale flowers, long hanging pods and aerial roots; black pepper heart-leaf climbing vine and pendant berry racemes; cinnamon reddish bark and three-veined oval leaves; clove dense upright crown with terminal red flower buds; nutmeg broad layered crown and split yellow fruits with reddish mace; cardamom broad tall leafy shoots with basal seed pods; ginger narrow leafy shoots and cone inflorescence; turmeric broader wavy blades and pink upper bracts; saffron crocus purple tepals and red stigmas. Representative common-name archetypes, not calibrated taxa or simulation.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={
 'PLT-000219':{'alias_of':'PLT-000066','reason':'Juniper shrub shares existing juniper berry plant visual; no species-level distinction prescribed (PLT160 already aliases it).','resource_references':['juniper_berry'],'resource_names_pending':['browse']},
 'PLT-000220':{'alias_of':'PLT-000212','reason':'Generic Agave visual is already blue-gray succulent rosette; blue agave row shares fiber/sap and lacks a specified distinct taxon. No duplicate until an explicit species differentiation is established.','resource_references':[],'resource_names_pending':['fiber','sap']}
}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch021'/f)
lines=['','## Batch 019: coastal shrub, spice vines, trees and herbs','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','Shared visuals (not new primaries): PLT219 Juniper shrub → PLT066 Juniper berry; PLT220 Blue agave → PLT212 Agave. Existing juniper_berry remains; new product mappings for browse/fiber/sap pending. Do not conflate distinct resource entries with visual aliases.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original coastal berry shrub, tropical climbing spice vines and woody spice trees, leaf-sheath herbs and saffron crocus with distinct botanical morphologies. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with species-specific masked world-space woody foliage, real opaque vine/herb leaf/flower geometry (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
10 new primary assets PLT-000218,221,222,223,224,225,226,227,228,229; two aliases PLT219→066 Juniper shrub and PLT220→212 Blue agave. Merge payload under assets/. Refresh main before applying. Increase verified flora 200→210, named runtime/state 1200→1260, icons 200→210, combined total by ten; profile coverage through PLT229, nineteen cumulative shared aliases. Use flora_status_append.md exact rows. Checklist new status ✅, visual path assets/runtime/flora/Spice_Coastal_Herb_Flora_021.glb, node PLT-######_R0. Alias status SHARED_VISUAL use existing visual identifiers and paths for PLT066/212. Canonical juniper_berry resource remains; new browse/fiber/sap and all new asset product IDs pending. Add links to all asset and authoring paths. Common-name taxa uncalibrated, climbing support external, above-grade vegetation only, no gameplay or measured FPS. Parent sole remote writer; no registry overwrite here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
