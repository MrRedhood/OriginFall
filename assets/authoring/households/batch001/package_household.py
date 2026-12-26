"""Stage verified local household art, parent sole remote writer."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,hashlib,shutil,sys,csv
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload';ids=[6,17,18,19,20,23,24,29,30,33];NAME='Household_Exterior_Hygiene_001';slug='household_exterior_hygiene_001';motion='Household_Exterior_Motion_001'
for q in ('assets/blender/households','assets/runtime/households','assets/runtime/map_icons','assets/qa','assets/authoring/households/batch001'):(out/q).mkdir(parents=True,exist_ok=True)
m=json.loads((p/'manifest_validated.json').read_text());assert len(m['records'])==10
def card(canvas,file,x,y,w,h):
 im=Image.open(file).convert('RGBA');im.thumbnail((w,h),Image.Resampling.LANCZOS);canvas.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2),im)
def sheet(name,labels,w,columns):
 rows=(len(ids)+columns-1)//columns;im=Image.new('RGB',(columns*w,(w+24)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,l in enumerate(labels):
  for i,n in enumerate(ids):
   aid=f'HUT-{n:06}';x=i%columns*w;y=(j*rows+i//columns)*(w+24)
   f=p/(aid+'_'+l+('.png' if l=='MASTER' else '_exported.png'));card(im,f,x,y,w,w);d.text((x+4,y+w+3),f'{aid} {l}',fill='white')
 im.save(out/'assets/qa'/name,quality=92)
sheet(slug+'_contact.jpg',['MASTER','R0'],270,5);sheet(slug+'_lods.jpg',['R1','R2'],170,10);sheet(slug+'_states.jpg',['used','damaged','maintenance'],170,10);sheet(slug+'_reverse.jpg',['R0_reverse'],210,5)
small=Image.new('RGB',(900,112),(57,69,69));d=ImageDraw.Draw(small)
for j,l in enumerate(('R0','R2')):
 for i,n in enumerate(ids):
  card(small,p/f'HUT-{n:06}_{l}_exported.png',i*90+29,j*56,32,32);d.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=94)
atlas=Image.new('RGBA',(640,256));rects={}
for i,n in enumerate(ids):
 aid=f'HUT-{n:06}';im=Image.open(p/f'{aid}_icon.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%5*128,i//5*128;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{NAME}_map.png',optimize=True)
audit={r['profile_id']:r for r in csv.DictReader((root/'household_visual_audit_001.csv').open())}
for r in m['records']:
 a=audit[r['id']];assert a['status']=='NEW_VISUAL_PENDING';r['canonical_function']=a['canonical_function'];r['canonical_visual_spec']=a['canonical_visual_spec'];r['resource_reference']=None;r['resource_note']='No new resource ID, actual service connection, health, sanitation or game operation.';r['icon_rect_px']=rects[r['id']]
 if r['id'] in ('HUT-000023','HUT-000030'):r['optional_animation_variant']={'runtime_file':f'assets/runtime/households/{motion}.glb','root_node':r['id']+'_motion_root','actual_godot_animation':'Pump_Handle_Visual' if r['id'].endswith('23') else 'Laundry_Crank_Visual','note':'R0 replacement art; do not count or load static duplicate. No gameplay or water/laundry process.'}
m['verification']['editable_source']='70 Blender source meshes: 10 detailed masters, 60 runtime LOD/state variants, one packed original atlas reopened.'
m['verification']['visual_review']='Actual master, Blender roundtrip R0/R1/R2, used/damaged/maintenance, reverse angles and 32px projection reviewed.'
m['verification']['animations']='Separate optional art companion contains two actually verified Godot playable transform clips. Other valve/door/flow/linkage work deferred until operation events; no gameplay.'
for ext in ('glb','blend'):m['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
m['shared_visual_aliases']={k:a['existing_visual_id'] for k,a in audit.items() if a['status']=='SHARED_VISUAL'}
m['composite_existing_visuals']={k:a['existing_visual_id'] for k,a in audit.items() if a['status']=='EXISTING_HOST_OR_COMPOSITE'}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(m,indent=2,ensure_ascii=False)+'\n')
for ext,folder in [('blend','assets/blender/households'),('glb','assets/runtime/households')]:
 shutil.copyfile(p/f'{NAME}.{ext}',out/folder/f'{NAME}.{ext}')
 shutil.copyfile(root/'motion1'/f'{motion}.{ext}',out/folder/f'{motion}.{ext}')
shutil.copyfile(root/'motion1'/'manifest_validated.json',out/'assets/qa'/'household_exterior_motion_001_manifest.json')
shutil.copyfile(root/'motion1_preview.jpg',out/'assets/qa'/'household_exterior_motion_001_poses.jpg')
for f in ['build_household.py','make_atlas.py','validate_household.py','check_household.gd','render_household.py','package_household.py','reproduce.sh','household_visual_audit_001.csv','README.md','audit_household.py','build_motion.py','check_motion.gd','validate_motion.py','reproduce_motion.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/households/batch001'/f)
lines=['','## Household Batch 001: exterior hygiene and portable service fixtures','','| Status | ID | Object | R0 triangles | R1 | R2 | Visible distinction |','|---|---|---|---:|---:|---:|---|']
for r in m['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['description']}; clean, used, damaged, maintenance. |")
lines+=['','First 33 exact HUT profiles reviewed: ten primary visuals, two shared aliases HUT001/003→BLD034, one HUT002 existing shelter/latrine composition candidate, 19 indoor/UI-only, one HUT021 pending public bathhouse BLD3661–3665. No new waste, water, health, sanitation networks or gameplay. Closed shell cabin no interior. HUT017 broad stepped bathing platform distinct from actual BLD065 mooring dock; HUT030 stacked laundry wringer distinct from FOD027 crop crusher.','',f'[Editable Blender source](../../assets/blender/households/{NAME}.blend) · [Runtime GLB](../../assets/runtime/households/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [Actual R1/R2](../../assets/qa/{slug}_lods.jpg) · [Actual state variants](../../assets/qa/{slug}_states.jpg) · [Actual reverse sides](../../assets/qa/{slug}_reverse.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Preview icon atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','60 actual static meshes, 10 primary R0 unique, zero degenerates. Optional [animation companion GLB](../../assets/runtime/households/Household_Exterior_Motion_001.glb) and [editable source](../../assets/blender/households/Household_Exterior_Motion_001.blend), [actual Godot playback report](../../assets/qa/household_exterior_motion_001_manifest.json), [preview poses](../../assets/qa/household_exterior_motion_001_poses.jpg). Four mesh nodes total, two actual imported transform-playable clips for HUT023 pump handle and HUT030 crank; same R0 triangle totals as static. Zero additional primary count. No actual operation, water or service gameplay, future event-bound door/flow effects, no measured physical Android FPS.','']
(root/'household_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("Household001: 10 local verified primary HUT IDs 6,17,18,19,20,23,24,29,30,33. 60 static R0/R1/R2 + used/damaged/maintenance meshes, 10 icons. Optional motion companion separate 4 meshes plus 2 actual Godot playable clips (HUT023,030) replacement R0, zero counted primaries. Audit 33 exact IDs: 2 shared HUT001/003→BLD034, 1 existing composite HUT002, 19 internal UI-only, 1 pending HUT021 bathhouse. Root merge payload + status + audit; only 10 new primary count after confirmed main. No gameplay, connected services, water/health simulation, technical sanitation design, interiors or measured physical FPS. Parent sole remote writer.\n")
print('HOUSEHOLD_STAGED',len(list(out.rglob('*'))),m['verification']['glb_sha256'],m['verification']['blend_sha256'])
