"""Stage local payload for parent review; never writes remote."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,hashlib,shutil,sys,csv
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload';ids=[82,90,94,99,109,110,111,112,113,114];NAME='Food_Storage_Service_Objects_003';slug='food_storage_service_objects_003'
for q in ('assets/blender/food','assets/runtime/food','assets/runtime/map_icons','assets/qa','assets/authoring/food/batch003'):(out/q).mkdir(parents=True,exist_ok=True)
m=json.loads((p/'manifest_validated.json').read_text());assert len(m['records'])==10
def card(canvas,file,x,y,w,h):
 im=Image.open(file).convert('RGBA');im.thumbnail((w,h),Image.Resampling.LANCZOS);canvas.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2),im)
def sheet(name,labels,w,columns):
 rows=(len(ids)+columns-1)//columns;im=Image.new('RGB',(columns*w,(w+24)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,l in enumerate(labels):
  for i,n in enumerate(ids):
   aid=f'FOD-{n:06}';x=i%columns*w;y=(j*rows+i//columns)*(w+24)
   f=p/(aid+'_'+l+('.png' if l=='MASTER' else '_exported.png'));card(im,f,x,y,w,w);d.text((x+4,y+w+3),f'{aid} {l}',fill='white')
 im.save(out/'assets/qa'/name,quality=92)
sheet(slug+'_contact.jpg',['MASTER','R0'],290,5);sheet(slug+'_lods.jpg',['R0','R1'],175,10);sheet(slug+'_reverse.jpg',['R0_reverse'],240,5)
small=Image.new('RGB',(900,112),(57,69,69));d=ImageDraw.Draw(small)
for j,l in enumerate(('R0','R1')):
 for i,n in enumerate(ids):
  card(small,p/f'FOD-{n:06}_{l}_exported.png',i*90+29,j*56,32,32);d.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=94)
atlas=Image.new('RGBA',(640,256));rects={}
for i,n in enumerate(ids):
 aid=f'FOD-{n:06}';im=Image.open(p/f'{aid}_icon.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%5*128,i//5*128;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{NAME}_map.png',optimize=True)
audit={r['profile_id']:r for r in csv.DictReader((root/'food_profile_visual_audit_003.csv').open())}
for r in m['records']:
 a=audit[r['id']];assert a['status']=='NEW_VISUAL_PENDING';r['canonical_function']=a['canonical_function'];r['canonical_asset_spec']=a['canonical_asset_spec'];r['resource_reference']=None;r['resource_note']='No new resource ID, recipe inventory or gameplay; canonical function only.';r['icon_rect_px']=rects[r['id']]
m['verification']['editable_source']='30 Blender meshes: 10 detailed masters, 20 runtime LODs, packed original atlas verified by reopen.'
m['verification']['visual_review']='Actual masters, Blender roundtrip R0/R1, reverse-side R0 and 32px projected views visually reviewed; transparent map/inventory atlas 10 icons. R2 culled per FOD spec.'
for ext in ('glb','blend'):m['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
m['shared_visual_aliases']={k:a['existing_visual_id'] for k,a in audit.items() if a['status']=='SHARED_VISUAL'}
m['composite_existing_visuals']={k:a['existing_visual_id'] for k,a in audit.items() if a['status']=='EXISTING_HOST_OR_COMPOSITE'}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(m,indent=2,ensure_ascii=False)+'\n')
for ext,folder in [('blend','assets/blender/food'),('glb','assets/runtime/food')]:shutil.copyfile(p/f'{NAME}.{ext}',out/folder/f'{NAME}.{ext}')
for f in ['build_food.py','make_atlas.py','validate_food.py','check_food.gd','render_food.py','package_food.py','reproduce.sh','food_profile_visual_audit_003.csv','README.md','audit_food.py']:shutil.copyfile(root/f,out/'assets/authoring/food/batch003'/f)
lines=['','## Food Batch 003: storage units, exterior service objects and utensils','','| Status | ID | Object | R0 triangles | R1 | R2 | Visible distinction |','|---|---|---|---:|---:|---|---|']
for r in m['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | Culled | {r['description']} |")
lines+=['','60 exact source profiles FOD055–114 audited: ten genuine exterior objects, eight shared existing visual aliases, ten existing host/composite candidates, twenty-two UI-only/internal functions, ten unresolved host visuals. Only the ten new primary art pieces count. FOD085 food-safe silo reuses actual existing BLD541/545 silo forms. FOD082 closed external cargo container, no vehicle/chassis; future transport can reuse. FOD099 generic noncombat food-service trailer, no weapons or tactical features, reusable by festival and relief compositions. Indoor operations remain abstract. No new resource IDs, manufactured inventory, game logic or validated technical mechanisms.','',f'[Editable Blender source](../../assets/blender/food/{NAME}.blend) · [Runtime GLB](../../assets/runtime/food/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R0/R1 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Actual reverse side](../../assets/qa/{slug}_reverse.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Inventory/map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Twenty actual runtime meshes, ten unique R0 geometry, zero degenerates. One original packed shared natural and metal material atlas. Canonical L2 no visual geometry. No measured physical Android FPS.','']
(root/'food_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("Food003: 10 new local-verified primary FOD IDs 082,090,094,099,109,110,111,112,113,114; 20 R0/R1 meshes, ten transparent icons, L2 culled. Adjacent food_profile_visual_audit_003.csv enumerates 60 reviewed FOD055–114: 8 shared, 10 existing host/composite candidates, 22 indoor UI-only, 10 unresolved host visuals. Preserve all canonical functional profiles; merge payload and status append; count exactly ten genuine new primary art on root-confirmed main. No gameplay, resources, real cooking mechanisms, measured phone FPS. Parent sole remote writer.\n")
print('FOOD_STAGED',len(list(out.rglob('*'))),m['verification']['glb_sha256'],m['verification']['blend_sha256'])
