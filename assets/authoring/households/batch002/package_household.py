"""Stage verified local household art, parent sole remote writer."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,hashlib,shutil,sys,csv
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload';ids=[37,39,55,56,58,60,75,76,83,86];NAME='Household_Water_Utility_002';slug='household_water_utility_002';motion='Household_Water_Motion_002'
for q in ('assets/blender/households','assets/runtime/households','assets/runtime/map_icons','assets/qa','assets/authoring/households/batch002'):(out/q).mkdir(parents=True,exist_ok=True)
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
audit={r['profile_id']:r for r in csv.DictReader((root/'household_visual_audit_002.csv').open())}
for r in m['records']:
 a=audit[r['id']];assert a['status']=='NEW_VISUAL_PENDING';r['canonical_function']=a['canonical_function'];r['canonical_visual_spec']=a['canonical_visual_spec'];r['resource_reference']=None;r['resource_note']='No new resource ID, actual service connection, health, sanitation or game operation.';r['icon_rect_px']=rects[r['id']]
 if r['id'] in ('HUT-000039','HUT-000060','HUT-000076'):r['optional_animation_variant']={'runtime_file':f'assets/runtime/households/{motion}.glb','root_node':r['id']+'_motion_root','actual_godot_animation':{'HUT-000039':'Rain_Tap_Visual','HUT-000060':'Manual_Pump_Visual','HUT-000076':'Heat_Pump_Rotor_Visual'}[r['id']],'note':'R0 replacement art; do not count or load static duplicate. No gameplay or water/laundry process.'}
m['verification']['editable_source']='70 Blender source meshes: 10 detailed masters, 60 runtime LOD/state variants, one packed original atlas reopened.'
m['verification']['visual_review']='Actual master, Blender roundtrip R0/R1/R2, used/damaged/maintenance, reverse angles and 32px projection reviewed.'
m['verification']['animations']='Separate optional art companion contains three actually verified Godot playable transform clips. Other valve/door/flow/linkage work deferred until operation events; no gameplay.'
for ext in ('glb','blend'):m['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
m['shared_visual_aliases']={k:a['existing_visual_id'] for k,a in audit.items() if a['status']=='SHARED_VISUAL'}
m['composite_existing_visuals']={k:a['existing_visual_id'] for k,a in audit.items() if a['status']=='EXISTING_HOST_OR_COMPOSITE'}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(m,indent=2,ensure_ascii=False)+'\n')
for ext,folder in [('blend','assets/blender/households'),('glb','assets/runtime/households')]:
 shutil.copyfile(p/f'{NAME}.{ext}',out/folder/f'{NAME}.{ext}')
 shutil.copyfile(root/'motion1'/f'{motion}.{ext}',out/folder/f'{motion}.{ext}')
shutil.copyfile(root/'motion1'/'manifest_validated.json',out/'assets/qa'/'household_water_motion_002_manifest.json')
shutil.copyfile(root/'motion1_preview.jpg',out/'assets/qa'/'household_water_motion_002_poses.jpg')
for f in ['build_household.py','make_atlas.py','validate_household.py','check_household.gd','render_household.py','package_household.py','reproduce.sh','household_visual_audit_002.csv','README.md','audit_household.py','build_motion.py','check_motion.gd','validate_motion.py','reproduce_motion.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/households/batch002'/f)
lines=['','## Household Batch 002: exterior water and utility service objects','','| Status | ID | Object | R0 triangles | R1 | R2 | Visible distinction |','|---|---|---|---:|---:|---:|---|']
for r in m['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['description']}; clean, used, damaged, maintenance. |")
lines+=['','53 exact HUT034–086 reviewed: 10 unique new exterior/portable objects, 3 shared visual aliases, 3 existing host/composite candidates, 37 internal/hidden/UI-only. HUT039 first visible rain barrel; WTR011 pending future reuse. HUT060 compact cast-metal pump distinct from BLD074 timber counterweight lift, WTR004 pending future compatible composition. HUT080 reuses physical BLD071 ditch shape without merging wastewater and potable/irrigation networks. No actual service, sanitation, water, heat or health simulation.','',f'[Editable Blender source](../../assets/blender/households/{NAME}.blend) · [Runtime GLB](../../assets/runtime/households/{NAME}.glb) · [Actual master and R0](../../assets/qa/{slug}_contact.jpg) · [Actual R1/R2](../../assets/qa/{slug}_lods.jpg) · [State variants](../../assets/qa/{slug}_states.jpg) · [Actual reverse sides](../../assets/qa/{slug}_reverse.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Preview icon atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','60 actual static meshes, ten unique R0, zero degenerate. Optional [animation companion GLB](../../assets/runtime/households/Household_Water_Motion_002.glb), [editable source](../../assets/blender/households/Household_Water_Motion_002.blend), [actual playback report](../../assets/qa/household_water_motion_002_manifest.json), [motion pose sheet](../../assets/qa/household_water_motion_002_poses.jpg). Six mesh nodes for three imported playable clips: rain tap, manual pump handle, heat-pump rotor; same aggregate R0 triangle budgets. Zero extra primary count; no physical operation/flow/heat/power/game binding. No measured Android FPS.','']
(root/'household_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("Household002: 10 new local verified primary HUT IDs 37,39,55,56,58,60,75,76,83,86; 60 static runtime LOD/state meshes, ten icons, optional motion companion six mesh nodes plus three actual playable clips for HUT039,060,076 (replacement R0, no primary additions). Audit HUT034–086 53 exact profiles, 3 shared, 3 existing composite, 37 internal/hidden/UI-only. No new resource IDs, actual water/heat/health/utility network, technical service design or game implementation. Parent sole remote writer; count exactly ten after confirmed main. Physical Android FPS unmeasured.\n")
print('HOUSEHOLD_STAGED',len(list(out.rglob('*'))),m['verification']['glb_sha256'],m['verification']['blend_sha256'])
