"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[230,232,233,234,235,236,237,238,239,240];NAME='Culinary_Herb_Vegetable_Flora_022';slug='culinary_herb_vegetable_flora_022'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch022']:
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
allresources={230:['leaves'],232:['leaves'],233:['leaves','seeds'],234:['leaves'],235:['leaves','seeds'],236:['fruit'],237:['fruit'],238:['flower heads'],239:['flower heads'],240:['buds']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented.'
 r['placement']='species-compatible culinary garden or cultivated field, not universal placement. Basil and peppers prefer warmer growth conditions; brassicas and parsley/dill/coriander have distinct growth requirements pending species-level calibration.'
 if n in (236,237):r['crop_variant_note']='Separate recognizable cultivated fruit forms: elongated pointed chili vs blocky sweet pepper, not simple color aliases.'
 if n in (238,239,240):r['crop_variant_note']='Distinct cultivated brassica phenotypes: broccoli inflorescence, pale cauliflower curd, Brussels axillary buds. Common species does not imply interchangeable geometry.'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Basil broad opposite oval leaves and white flower whorls; oregano smaller oval subshrub leaf and terminal clusters; coriander lower lobes and upper fine sprays with pale umbels; parsley compact curly tripinnate mound; dill fine filament leaves and yellow umbels; elongated curved pointed chili fruit; blocky four-lobed bell fruit; broccoli clustered dark green flower heads; cauliflower ivory head among upright wrapper leaves; Brussels sprouts tall stalk with axillary green buds. Representative common-name and cultivated phenotype archetypes, not calibrated taxa or simulation.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={
 'PLT-000231':{'alias_of':'PLT-000056','reason':'Generic mint and existing peppermint leaf use the same representative mint plant visual; exact generic taxon not prescribed. No additional primary unless a distinct botanical visual is defined.','resource_references':['peppermint_leaf'],'resource_names_pending':['leaves']}
}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch022'/f)
lines=['','## Batch 022: culinary herbs and cultivated vegetables','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','Shared visual (not a new primary): PLT231 Mint → PLT056 Peppermint leaf. Existing peppermint_leaf remains; the new generic leaves product mapping pending. Distinct chili/bell and broccoli/cauliflower/Brussels cultivated harvest morphologies remain separate visuals.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original culinary herbs and distinct vegetable cultivar forms with true closed pepper fruit, flower head and axillary bud meshes. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with species-specific masked fine herb foliage and actual opaque leaf/fruit/floret meshes (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
10 new primary assets PLT-000230,232,233,234,235,236,237,238,239,240. One alias PLT231→056 Mint. Merge payload under assets/. Refresh main before applying. Increase verified flora 210→220, named runtime/state 1260→1320, icons 210→220, combined total by ten; profile coverage through PLT240, twenty cumulative shared aliases. Use flora_status_append.md exact rows. Checklist new status ✅, visual path assets/runtime/flora/Culinary_Herb_Vegetable_Flora_022.glb, node PLT-######_R0. Alias status SHARED_VISUAL use existing visual ID/path for PLT056. Canonical peppermint_leaf resource remains; new generic mint leaf mapping and all new asset product IDs pending. Add links to asset and authoring files. Separate pepper and brassica crop morphologies; common-name taxa and cultivar parameters uncalibrated, no gameplay or measured physical FPS. Parent sole remote writer; no registry overwrite here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
