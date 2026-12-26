"""Package only verified adult rabbit exterior art; parent owns repo status."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil
root=Path(__file__).resolve().parent;r=root/'rigged';out=root/'package';p=r/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/rabbit']:(out/q).mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
b=(r/'Rabbit_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 n=f'Rabbit_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/n).write_bytes(c);parts.append(dict(path=n,size=len(c),sha256=sha(c)))
assert hashlib.sha256(b''.join((sdir/x['path']).read_bytes() for x in parts)).hexdigest()==sha(b)
idx=dict(reconstruct_to='Rabbit_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b),note='Lossless transport parts; join and verify before opening.')
(sdir/'Rabbit_RIGGED.blend.parts.json').write_text(json.dumps(idx,indent=2)+'\n')
for f in ('sculpt_rabbit.py','tighten_rabbit.py','coat_rabbit.py','bake_rabbit.py','rig_rabbit.py','render_rabbit.py','render_pose_rabbit.py','render_detail_rabbit.py','render_exported_rabbit.py','validate_rabbit.py','check_rabbit.gd','reopen_rabbit.py','qa_rabbit.sh','check_deform_rabbit.py','check_tail_rabbit.py','check_tuft_rabbit.py','check_landing_rabbit.py','join_blender_source.py','package_rabbit.py'):
 shutil.copyfile(root/f,out/'assets/authoring/fauna/rabbit'/f)
for tier in ('mobile','HQ'):
 n=f'Rabbit_{tier}.glb';shutil.copyfile(r/n,out/'assets/runtime/fauna'/n)
f=p/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0
shutil.copyfile(f,out/'assets/runtime/map_icons/Rabbit_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+22)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+22);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=92)
qa=out/'assets/qa'
sheet([(l,p/(l+'.png')) for l in ('MASTER','HQ','R0','R1')],qa/'rabbit_contact.jpg',2,420,350)
poses=['idle_1','hop_9','hop_17','hop_25','bound_13','forage_37','alert_37','ear_scan_37','thump_37','groom_37','sniff_37','run_11','crouch_73','burrow_dig_33','death_73']
sheet([(label,p/(label+'.png')) for label in poses],qa/'rabbit_poses.jpg',4,280,235)
sheet([(l,p/f'FAU-000031_{l}_roundtrip.png') for l in ('HQ','R0','R1')],qa/'rabbit_glb_roundtrip.jpg',3,360,300)
sheet([(l,root/'coated2'/f'{l}.png') for l in ['MASTER_side','MASTER_front']],qa/'rabbit_source_detail.jpg',2,480,480)
sheet([(l+' '+k,r/'close_detail'/f'{l}_{k}.png') for l in ('MASTER','HQ','R0') for k in ('head','skin','ear_front')],qa/'rabbit_close_detail.jpg',3,480,420)
reopen=json.loads((r/'reopen.json').read_text());assert reopen['actions']==15 and reopen['packed_images']==8
manifest={'id':'FAU-000031','name':'Adult Rabbit','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00031 real, meadow/forest edge, herbivore grasses and herbs, colony/solitary, burrow and zigzag flee, long ears and strong hind legs. Adult European wild rabbit representative.','source_master_triangles':reopen['meshes']['FAU-000031_MASTER'],'source':idx,'rigged_source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'runtime_sha256':{t:sha((r/f'Rabbit_{t}.glb').read_bytes()) for t in ('mobile','HQ')},'visual_review':'Original adult European rabbit: compact crouched round hindquarter, short delicate front paws, strong folded rear legs with elongated hind feet, triangular small muzzle, broad rounded independently flexible moderate-length ears, warm agouti gray-brown coat, pale throat/ventrum, pale tail underside, large dark brown eyes, actual fine HQ whiskers. Paired hind propulsion, distinct hop/bound/run, sniff, thump, ear scan and burrow digging art clips; no gameplay. Actual contact/pose/close/GLB roundtrip reviewed; R1 district silhouette only. No physical Android FPS claim.','physical_android_fps':'Not measured'}
samples=json.loads((root/'deform-final.json').read_text());early=json.loads((root/'deform-preweight.json').read_text()) if (root/'deform-preweight.json').exists() else [];manifest['sampled_R0_deformation']={'edge_length_cutoff_m':.004,'sample_count':len(samples),'comparison_note':'Small-scale rabbit threshold 4mm; earlier comparison only where a candidate exists.', 'initial_over_2x_edge_observations':sum(v['over_2x'] for v in early) if early else None,'final_over_2x_edge_observations':sum(v['over_2x'] for v in samples),'initial_max_edge_stretch_ratio':max(v['max'] for v in early) if early else None,'final_max_edge_stretch_ratio':max(v['max'] for v in samples),'samples':samples};

manifest['sampled_R0_tail_clearance']=json.loads((root/'tail-final.json').read_text());assert manifest['sampled_R0_tail_clearance']['total_overlapping_triangle_pairs']==0 and manifest['sampled_R0_tail_clearance']['tail_floor_min_m']>=-.003
manifest['sampled_R0_ear_attachment']=json.loads((root/'tuft-final.json').read_text());q=manifest['sampled_R0_ear_attachment'];assert q['worst_root_nearest_head_surface_m']<=.010 and q['total_exposed_ear_trunk_pairs']==0 and q['total_exposed_ear_ear_pairs']==0
manifest['sampled_R0_landing_and_flight']=json.loads((root/'landing-final.json').read_text());assert next(v for v in manifest['sampled_R0_landing_and_flight'] if v['clip']=='death')['body_floor_min_m']<.045
assert all(v['full_mesh_min_m']>.007 for v in manifest['sampled_R0_landing_and_flight'] if v['clip'] in ('hop','bound','run'))
(qa/'rabbit_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('FAU031_PACKAGE_READY',idx['sha256'],reopen)
