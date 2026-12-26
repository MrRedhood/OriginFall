"""Stage verified local household art, parent sole remote writer."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,hashlib,shutil,sys,csv
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload';ids=[89,95,101,106,108,119,120,130,141,142];NAME='Household_Waste_Vent_Power_003';slug='household_waste_vent_power_003';motion='Household_Waste_Vent_Motion_003'
for q in ('assets/blender/households','assets/runtime/households','assets/runtime/map_icons','assets/qa','assets/authoring/households/batch003'):(out/q).mkdir(parents=True,exist_ok=True)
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
audit={r['profile_id']:r for r in csv.DictReader((root/'household_visual_audit_003.csv').open())}
for r in m['records']:
 a=audit[r['id']];assert a['status']=='NEW_VISUAL_PENDING';r['canonical_function']=a['canonical_function'];r['canonical_visual_spec']=a['canonical_visual_spec'];r['resource_reference']=None;r['resource_note']='No new resource ID, actual service connection, health, sanitation or game operation.';r['icon_rect_px']=rects[r['id']]
 if r['id'] in ('HUT-000101','HUT-000108','HUT-000130'):r['optional_animation_variant']={'runtime_file':f'assets/runtime/households/{motion}.glb','root_node':r['id']+'_motion_root','actual_godot_animation':{'HUT-000101':'Refuse_Lid_Visual','HUT-000108':'Compost_Lid_Visual','HUT-000130':'Window_Fan_Visual'}[r['id']],'note':'R0 replacement art; do not count or load static duplicate. No gameplay or water/laundry process.'}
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
shutil.copyfile(root/'motion1'/'manifest_validated.json',out/'assets/qa'/'household_waste_vent_motion_003_manifest.json')
shutil.copyfile(root/'motion1_preview.jpg',out/'assets/qa'/'household_waste_vent_motion_003_poses.jpg')
for f in ['build_household.py','make_atlas.py','validate_household.py','check_household.gd','render_household.py','package_household.py','reproduce.sh','household_visual_audit_003.csv','README.md','audit_household.py','build_motion.py','check_motion.gd','validate_motion.py','reproduce_motion.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/households/batch003'/f)
lines=['','## Household Batch 003: exterior waste, vent and power-service objects','','| Status | ID | Object | R0 triangles | R1 | R2 | Visible distinction |','|---|---|---|---:|---:|---:|---|']
for r in m['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['description']}; clean, used, damaged, maintenance. |")
lines+=['','Final 56 exact HUT087–142 reviewed: ten new genuine exterior objects, five shared visuals, five existing host/composition candidates, eighteen indoor/hidden UI-only, eighteen unresolved host/vehicle visuals. Exact pending BLD/WTR/VEH links retained, no duplicate building/vehicle. HUT121 integrated chimney host appearances actual BLD331/333 manifest, not standalone new. HUT131 possible compressor exterior from HUT076 only, no installed AC. Closed waste volumes, no visible contents or technical treatment/electrical design. Combined 142 profiles: 30 new primary, ten shared art, nine host/composite, 74 indoor/hidden UI-only, 19 unresolved hosts. Review coverage not complete implementation or all host art.','',f'[Editable Blender source](../../assets/blender/households/{NAME}.blend) · [Runtime GLB](../../assets/runtime/households/{NAME}.glb) · [Actual master and R0](../../assets/qa/{slug}_contact.jpg) · [Actual R1/R2](../../assets/qa/{slug}_lods.jpg) · [State variants](../../assets/qa/{slug}_states.jpg) · [Actual reverse sides](../../assets/qa/{slug}_reverse.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Preview icon atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','60 actual static nodes, ten R0 unique, zero degenerates, 10 original masters. Optional [animation companion GLB](../../assets/runtime/households/Household_Waste_Vent_Motion_003.glb), [editable source](../../assets/blender/households/Household_Waste_Vent_Motion_003.blend), [actual playback report](../../assets/qa/household_waste_vent_motion_003_manifest.json), [motion poses](../../assets/qa/household_waste_vent_motion_003_poses.jpg). Six optional mesh nodes, three actual playable transform clips for HUT101 refuse lid, HUT108 compost lid, HUT130 fan. Same aggregate R0 triangle budgets. No extra primary count, physical gameplay, service binding or measured Android FPS.','']
(root/'household_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("Household003 final: 10 new local verified primary HUT IDs 89,95,101,106,108,119,120,130,141,142; 60 static runtime meshes, ten icons, optional motion companion six nodes + three actual imported/playable transform clips for HUT101,108,130 replacement R0 only. Review final 56 source profiles: 5 shared, 5 existing host/composition, 18 internal UI-only, 18 host/vehicle pending. Overall HUT142 audited, 30 new primary, 10 aliases, 9 composition candidates, 74 indoor/UI-only, 19 pending hosts. Complete crosswalk and overlay outside payload; only count ten new after root confirms private main. No actual service/game/resource/technical treatment/energy engineering, no measured physical Android FPS. Parent sole remote writer.\n")
print('HOUSEHOLD_STAGED',len(list(out.rglob('*'))),m['verification']['glb_sha256'],m['verification']['blend_sha256'])
