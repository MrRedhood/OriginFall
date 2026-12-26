"""Package only verified adult crocodile exterior art; parent owns repo status."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil
root=Path(__file__).resolve().parent;r=root/'rigged';out=root/'package';p=r/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/crocodile']:(out/q).mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
b=(r/'Crocodile_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 n=f'Crocodile_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/n).write_bytes(c);parts.append(dict(path=n,size=len(c),sha256=sha(c)))
assert hashlib.sha256(b''.join((sdir/x['path']).read_bytes() for x in parts)).hexdigest()==sha(b)
idx=dict(reconstruct_to='Crocodile_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b),note='Lossless transport parts; join and verify before opening.')
(sdir/'Crocodile_RIGGED.blend.parts.json').write_text(json.dumps(idx,indent=2)+'\n')
for f in ('sculpt_crocodile.py','tighten_crocodile.py','coat_crocodile.py','bake_crocodile.py','rig_crocodile.py','render_crocodile.py','render_pose_crocodile.py','render_detail_crocodile.py','render_exported_crocodile.py','validate_crocodile.py','check_crocodile.gd','reopen_crocodile.py','qa_crocodile.sh','check_deform_crocodile.py','check_tail_crocodile.py','check_landing_crocodile.py','check_jaw_crocodile.py','join_blender_source.py','package_crocodile.py'):
 shutil.copyfile(root/f,out/'assets/authoring/fauna/crocodile'/f)
for tier in ('mobile','HQ'):
 n=f'Crocodile_{tier}.glb';shutil.copyfile(r/n,out/'assets/runtime/fauna'/n)
f=p/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0
shutil.copyfile(f,out/'assets/runtime/map_icons/Crocodile_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+22)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+22);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=92)
qa=out/'assets/qa'
sheet([(l,p/(l+'.png')) for l in ('MASTER','HQ','R0','R1')],qa/'crocodile_contact.jpg',2,420,350)
poses=['idle_1','walk_13','walk_25','walk_37','high_walk_17','swim_25','dive_33','paddle_21','jaw_open_37','bask_37','head_lift_37','tail_sweep_37','rest_73','crawl_37','death_73']
sheet([(label,p/(label+'.png')) for label in poses],qa/'crocodile_poses.jpg',4,280,235)
sheet([(l,p/f'FAU-000035_{l}_roundtrip.png') for l in ('HQ','R0','R1')],qa/'crocodile_glb_roundtrip.jpg',3,360,300)
sheet([(l,root/'coated'/f'{l}.png') for l in ['MASTER_side','MASTER_front']],qa/'crocodile_source_detail.jpg',2,480,480)
sheet([(l+' '+k,r/'close_detail'/f'{l}_{k}.png') for l in ('MASTER','HQ','R0') for k in ('head','skin','tail_detail')],qa/'crocodile_close_detail.jpg',3,480,420)
reopen=json.loads((r/'reopen.json').read_text());assert reopen['actions']==15 and reopen['packed_images']==8
manifest={'id':'FAU-000035','name':'Adult Crocodile','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00035 real aquatic river and estuary, carnivore fish/mammals/birds, solitary or aggregation, egg-laying nest guard, armored scales, long jaws and aquatic movement. Adult Nile crocodile visual representative.','source_master_triangles':reopen['meshes']['FAU-000035_MASTER'],'source':idx,'rigged_source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'runtime_sha256':{t:sha((r/f'Crocodile_{t}.glb').read_bytes()) for t in ('mobile','HQ')},'visual_review':'Original adult Nile crocodile representative: elongated low armored trunk, narrower V-shaped jaws distinctive from alligator, raised orbital ridges, golden slit eyes, separately articulated lower jaw and individual enamel teeth, splayed clawed limbs, long vertically compressed tapering tail with sculpted dorsal keeled scutes. Natural olive-gray, dark bands and pale belly. Actual contact, pose, close and GLB roundtrip; R1 district silhouette only. No physical Android FPS claim.','physical_android_fps':'Not measured'}
samples=json.loads((root/'deform-final.json').read_text());early=json.loads((root/'deform-preweight.json').read_text()) if (root/'deform-preweight.json').exists() else [];manifest['sampled_R0_deformation']={'edge_length_cutoff_m':.012,'sample_count':len(samples),'comparison_note':'Scale-aware crocodile threshold 12mm. Initial 11 excessive distal toe edge observations corrected by expanding limb region and rigid distal paw weights. Retested final skin; prone terminal pose tuned to eliminate visibly raised tail while retaining tested deformation.', 'initial_over_2x_edge_observations':sum(v['over_2x'] for v in early) if early else None,'final_over_2x_edge_observations':sum(v['over_2x'] for v in samples),'initial_max_edge_stretch_ratio':max(v['max'] for v in early) if early else None,'final_max_edge_stretch_ratio':max(v['max'] for v in samples),'samples':samples};

assert manifest['sampled_R0_deformation']['final_over_2x_edge_observations']==0
manifest['sampled_R0_tail_clearance']=json.loads((root/'tail-final.json').read_text());q=manifest['sampled_R0_tail_clearance'];assert q['total_overlapping_triangle_pairs']==0 and q['tail_floor_min_m']>=-.003 and q['full_mesh_floor_min_m']>=-.003 and q['worst_tail_root_nearest_rump_m']<=.100 and q['minimum_proximal_tail_rump_attachment_pairs']>0
manifest['sampled_R0_landing_and_aquatic_pose']=json.loads((root/'landing-final.json').read_text());death=next(v for v in manifest['sampled_R0_landing_and_aquatic_pose'] if v['clip']=='death');assert death['body_floor_min_m']<.10 and death['tail_max_m']<.45 and death['tail_min_m']<.08
manifest['sampled_R0_jaw_attachment']=json.loads((root/'jaw-final.json').read_text());j=manifest['sampled_R0_jaw_attachment'];assert j['minimum_hinge_overlap_pairs']>0 and j['lower_tooth_count']>=10 and j['upper_tooth_count']>=10 and j['max_lower_tooth_root_m']<=.025 and j['max_upper_tooth_root_m']<=.025 and j['opening_tip_gap_m']>j['rest_tip_gap_m']+.20
(qa/'crocodile_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('FAU035_PACKAGE_READY',idx['sha256'],reopen)
