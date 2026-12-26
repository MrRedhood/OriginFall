"""Package only verified adult otter exterior art; parent owns repo status."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil
root=Path(__file__).resolve().parent;r=root/'rigged';out=root/'package';p=r/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/otter']:(out/q).mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
b=(r/'Otter_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 n=f'Otter_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/n).write_bytes(c);parts.append(dict(path=n,size=len(c),sha256=sha(c)))
assert hashlib.sha256(b''.join((sdir/x['path']).read_bytes() for x in parts)).hexdigest()==sha(b)
idx=dict(reconstruct_to='Otter_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b),note='Lossless transport parts; join and verify before opening.')
(sdir/'Otter_RIGGED.blend.parts.json').write_text(json.dumps(idx,indent=2)+'\n')
for f in ('sculpt_otter.py','tighten_otter.py','coat_otter.py','bake_otter.py','rig_otter.py','render_otter.py','render_pose_otter.py','render_detail_otter.py','render_exported_otter.py','validate_otter.py','check_otter.gd','reopen_otter.py','qa_otter.sh','check_deform_otter.py','check_tail_otter.py','check_landing_otter.py','join_blender_source.py','package_otter.py'):
 shutil.copyfile(root/f,out/'assets/authoring/fauna/otter'/f)
for tier in ('mobile','HQ'):
 n=f'Otter_{tier}.glb';shutil.copyfile(r/n,out/'assets/runtime/fauna'/n)
f=p/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0
shutil.copyfile(f,out/'assets/runtime/map_icons/Otter_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+22)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+22);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=92)
qa=out/'assets/qa'
sheet([(l,p/(l+'.png')) for l in ('MASTER','HQ','R0','R1')],qa/'otter_contact.jpg',2,420,350)
poses=['idle_1','walk_13','walk_25','walk_37','bound_17','swim_25','dive_33','paddle_21','fish_catch_37','forage_37','groom_37','play_roll_37','sit_73','den_entry_37','death_73']
sheet([(label,p/(label+'.png')) for label in poses],qa/'otter_poses.jpg',4,280,235)
sheet([(l,p/f'FAU-000034_{l}_roundtrip.png') for l in ('HQ','R0','R1')],qa/'otter_glb_roundtrip.jpg',3,360,300)
sheet([(l,root/'coated'/f'{l}.png') for l in ['MASTER_side','MASTER_front']],qa/'otter_source_detail.jpg',2,480,480)
sheet([(l+' '+k,r/'close_detail'/f'{l}_{k}.png') for l in ('MASTER','HQ','R0') for k in ('head','skin','tail_detail')],qa/'otter_close_detail.jpg',3,480,420)
reopen=json.loads((r/'reopen.json').read_text());assert reopen['actions']==15 and reopen['packed_images']==8
manifest={'id':'FAU-000034','name':'Adult Otter','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00034 real aquatic river/coast, carnivore fish, crabs, mollusks, family/social group, swimming/diving/current navigation, denning and play. Eurasian river otter adult representative.','source_master_triangles':reopen['meshes']['FAU-000034_MASTER'],'source':idx,'rigged_source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'runtime_sha256':{t:sha((r/f'Otter_{t}.glb').read_bytes()) for t in ('mobile','HQ')},'visual_review':'Original Eurasian river otter adult: long streamlined torso, short webbed five-digit limbs, low flattened broad skull, small rounded ears, pale throat and lower cheeks, darker chocolate dorsal coat, genuine fine whiskers in HQ and long tapering flexible furred tail. Distinct aquatic swimming/diving/paddle and play-roll, catch, forage and den-entry clips. R1 district silhouette only. Actual contact/pose/close/GLB roundtrip; no physical Android FPS claim.','physical_android_fps':'Not measured'}
samples=json.loads((root/'deform-final.json').read_text());early=json.loads((root/'deform-preweight.json').read_text()) if (root/'deform-preweight.json').exists() else [];manifest['sampled_R0_deformation']={'edge_length_cutoff_m':.006,'sample_count':len(samples),'comparison_note':'Scale-aware otter threshold 6mm. Initial skin and stroke range produced excessive hind-limb deformation; broadened hip skin and bounded both terrestrial bound and aquatic hind strokes before final retest.', 'initial_over_2x_edge_observations':sum(v['over_2x'] for v in early) if early else None,'final_over_2x_edge_observations':sum(v['over_2x'] for v in samples),'initial_max_edge_stretch_ratio':max(v['max'] for v in early) if early else None,'final_max_edge_stretch_ratio':max(v['max'] for v in samples),'samples':samples};

assert manifest['sampled_R0_deformation']['final_over_2x_edge_observations']==0
manifest['sampled_R0_tail_clearance']=json.loads((root/'tail-final.json').read_text());q=manifest['sampled_R0_tail_clearance'];assert q['total_overlapping_triangle_pairs']==0 and q['tail_floor_min_m']>=-.003 and q['full_mesh_floor_min_m']>=-.003 and q['worst_tail_root_nearest_rump_m']<=.040 and q['minimum_proximal_tail_rump_attachment_pairs']>0
manifest['sampled_R0_landing_and_aquatic_pose']=json.loads((root/'landing-final.json').read_text());assert next(v for v in manifest['sampled_R0_landing_and_aquatic_pose'] if v['clip']=='death')['body_floor_min_m']<.055
(qa/'otter_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('FAU034_PACKAGE_READY',idx['sha256'],reopen)
