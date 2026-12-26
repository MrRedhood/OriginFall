"""Package exact reviewed polar bear source and validated runtime GLBs without gameplay."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil,gzip,csv,io,subprocess
root=Path('.');src=root/'fauna009';out=root/'publish_fauna009';base=root/'publish_flora015';rig=src/'rigged3';preview=rig/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/polar_bear','docs/assets']:(out/q).mkdir(parents=True,exist_ok=True)
def digest(b):return hashlib.sha256(b).hexdigest()
b=(rig/'Polar_Bear_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 q=f'Polar_Bear_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/q).write_bytes(c);parts.append(dict(path=q,size=len(c),sha256=digest(c)))
assert b==b''.join((sdir/x['path']).read_bytes() for x in parts)
ix={'reconstruct_to':'Polar_Bear_RIGGED.blend','parts':parts,'size':len(b),'sha256':digest(b),'note':'Lossless transport parts; join and verify before opening. Intact runtime GLBs separate.'}
(sdir/'Polar_Bear_RIGGED.blend.parts.json').write_text(json.dumps(ix,indent=2)+'\n')
auth=out/'assets/authoring/fauna/polar_bear'
for f in ['sculpt_polar.py','coat_polar.py','bake_polar.py','rig_polar_ik.py','render_polar.py','render_pose_polar.py','render_exported_polar.py','validate_polar.py','check_polar.gd','package_polar.py']:shutil.copyfile(src/f,auth/f)
shutil.copyfile(root/'publish_fauna007/assets/authoring/fauna/fox/join_blender_source.py',auth/'join_blender_source.py')
p=auth/'join_blender_source.py';p.write_text(p.read_text().replace('leopard','bear'))
for tier in ['mobile','HQ']:
 f=rig/f'Polar_Bear_{tier}.glb';shutil.copyfile(f,out/'assets/runtime/fauna'/f.name)
f=preview/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0;shutil.copyfile(f,out/'assets/runtime/map_icons/Polar_Bear_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+23)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+23);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=91)
qa=out/'assets/qa'
sheet([(l,preview/(l+'.png')) for l in ['MASTER','HQ','R0','R1']],qa/'polar_bear_contact.jpg',2,420,350)
sheet([(p,png) for p,png in [(f.stem,f) for f in [preview/(x+'.png') for x in ['idle_1','walk_13','walk_25','walk_37','trot_17','drink_37','alert_37','listen_37','swim_33','sniff_walk_33','run_13','rest_73','stretch_37','death_73']]]],qa/'polar_bear_poses.jpg',4,280,235)
sheet([(l,preview/f'FAU-000009_{l}_roundtrip.png') for l in ['HQ','R0','R1']],qa/'polar_bear_glb_roundtrip.jpg',3,360,300)
manifest={'id':'FAU-000009','name':'Adult polar bear','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00009 (real), Arctic coast and sea ice; representative adult visual','source_master_triangles':207100,'source':ix,'rigged_source_reopen':{'mesh_objects':4,'armature_objects':1,'actions':15,'packed_images':8},'mobile':json.loads((rig/'mobile_validation.json').read_text()),'HQ':json.loads((rig/'HQ_validation.json').read_text()),'godot_mobile':(src/'godot3_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(src/'godot3_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((preview/'pose_bounds.json').read_text()),'visual_review':'Master and actual exported R0/HQ reviewed; original streamlined long polar body, extended neck, narrow elongated skull, low shoulder, broad flattened paws, small integrated ears, ivory guard-hair coat and tiny tail, distinct from Brown bear. All 14 sampled pose renders reviewed. R1 silhouette intentionally only district projection; no close-up photorealism claim. Motion clips are visual actions, not game simulation.','physical_android_fps':'Not measured','runtime_sha256':{t:digest((rig/f'Polar_Bear_{t}.glb').read_bytes()) for t in ['mobile','HQ']}}
(qa/'polar_bear_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
status=(base/'docs/assets/asset_status.md').read_text();old='Verified wildlife primary models: 8. Combined primary asset count: 638.';assert old in status;status=status.replace(old,'Verified wildlife primary models: 9. Combined primary asset count: 639.');(out/'docs/assets/asset_status.md').write_text(status)
status=(root/'publish_fauna008/docs/assets/fauna_status.md').read_text();line='| ✅ | FAU-000008 | Adult Brown bear | 220752 | 1202 | 312 | 6396 | 23 / 15 |';assert line in status;status=status.replace(line,line+'\n| ✅ | FAU-000009 | Adult Polar bear | 207100 | 1124 | 292 | 6008 | 23 / 15 |')
status+='\n## Polar bear\n- [Editable source parts index](../../assets/blender/fauna/Polar_Bear_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Polar_Bear_mobile.glb), [optional HQ](../../assets/runtime/fauna/Polar_Bear_HQ.glb). Join using assets/authoring/fauna/polar_bear/join_blender_source.py.\n- [Source comparison](../../assets/qa/polar_bear_contact.jpg), [actual GLB roundtrip](../../assets/qa/polar_bear_glb_roundtrip.jpg), [actual poses](../../assets/qa/polar_bear_poses.jpg), [map icon](../../assets/runtime/map_icons/Polar_Bear_map.png), [validation](../../assets/qa/polar_bear_manifest.json).\n- Original streamlined body, elongated lower neck, narrow muzzle, small ears, broadened pale paws and ivory coat, polar-specific 23-joint endpoints, separate paddling motion. Paddling is a visual in-place clip with no game water physics. All 15 clips imported with actual motion in both mobile and HQ; 14 sampled pose states reviewed. R0 1124 and district R1 292, optional HQ 6008. Representative adult city-camera art; other biological variants and distant impostor still pending; no gameplay or measured physical Android FPS.\n'
(out/'docs/assets/fauna_status.md').write_text(status)
buf=io.StringIO(newline='');w=csv.writer(buf);count=0
with gzip.open(base/'docs/assets/asset_checklist.csv.gz','rt',newline='') as f:
 for row in csv.reader(f):
  if len(row)>1 and row[1]=='FAU-000009':assert row[0]=='PENDING_REVIEW';row=['✅',row[1],row[2],'assets/runtime/fauna/Polar_Bear_mobile.glb','FAU-000009 original sculpt','FAU-000009_R0','Adult primary with HQ, R0/R1, map icon, 23-bone rig and 15 moving clips tested; other variants, game integration and physical FPS pending.'];count+=1
  w.writerow(row)
assert count==1
(out/'docs/assets/asset_checklist.csv.gz').write_bytes(gzip.compress(buf.getvalue().encode(),9,mtime=0))
g=(base/'INSTRUCTIONS.md').read_text();g+='\n- FAU-000009 Polar bear: [editable source parts](assets/blender/fauna/Polar_Bear_RIGGED.blend.parts.json), [mobile](assets/runtime/fauna/Polar_Bear_mobile.glb), [optional HQ](assets/runtime/fauna/Polar_Bear_HQ.glb), [actual contact](assets/qa/polar_bear_contact.jpg), [actual GLB roundtrip](assets/qa/polar_bear_glb_roundtrip.jpg), [actual poses](assets/qa/polar_bear_poses.jpg), [map icon](assets/runtime/map_icons/Polar_Bear_map.png), [manifest](assets/qa/polar_bear_manifest.json), all authoring/verification/join scripts under assets/authoring/fauna/polar_bear. Lossless join before editing. Independent streamlined polar proportions and natural ivory coat, 23 bone movement, 15 clips for presentation only; use R0 near, R1 small, HQ selectively. Other biological variants, collision, animation integration, far impostor and physical device FPS pending.\n'
(out/'INSTRUCTIONS.md').write_text(g)
print('Ready verified adult polar candidate 639',ix['sha256'],len(parts))
