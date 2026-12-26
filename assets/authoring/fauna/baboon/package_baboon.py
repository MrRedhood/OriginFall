"""Package only verified adult baboon exterior art; parent owns repo status."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil
root=Path(__file__).resolve().parent;r=root/'rigged';out=root/'package';p=r/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/baboon']:(out/q).mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
b=(r/'Baboon_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 n=f'Baboon_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/n).write_bytes(c);parts.append(dict(path=n,size=len(c),sha256=sha(c)))
assert hashlib.sha256(b''.join((sdir/x['path']).read_bytes() for x in parts)).hexdigest()==sha(b)
idx=dict(reconstruct_to='Baboon_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b),note='Lossless transport parts; join and verify before opening.')
(sdir/'Baboon_RIGGED.blend.parts.json').write_text(json.dumps(idx,indent=2)+'\n')
for f in ('sculpt_baboon.py','coat_baboon.py','bake_baboon.py','rig_baboon.py','render_baboon.py','render_pose_baboon.py','render_exported_baboon.py','validate_baboon.py','check_baboon.gd','reopen_baboon.py','qa_baboon.sh','check_deform_baboon.py','join_blender_source.py','package_baboon.py'):
 shutil.copyfile(root/f,out/'assets/authoring/fauna/baboon'/f)
for tier in ('mobile','HQ'):
 n=f'Baboon_{tier}.glb';shutil.copyfile(r/n,out/'assets/runtime/fauna'/n)
f=p/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0
shutil.copyfile(f,out/'assets/runtime/map_icons/Baboon_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+22)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+22);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=92)
qa=out/'assets/qa'
sheet([(l,p/(l+'.png')) for l in ('MASTER','HQ','R0','R1')],qa/'baboon_contact.jpg',2,420,350)
poses=['idle_1','walk_13','walk_25','walk_37','trot_17','drink_37','alert_37','listen_37','alarm_call_33','sniff_walk_33','run_13','rest_73','stretch_37','death_73']
sheet([(label,p/(label+'.png')) for label in poses],qa/'baboon_poses.jpg',4,280,235)
sheet([(l,p/f'FAU-000013_{l}_roundtrip.png') for l in ('HQ','R0','R1')],qa/'baboon_glb_roundtrip.jpg',3,360,300)
sheet([(l,root/'coated2'/f'{l}.png') for l in ['MASTER_side','MASTER_front']],qa/'baboon_source_detail.jpg',2,480,480)
reopen=json.loads((r/'reopen.json').read_text());assert reopen['actions']==15 and reopen['packed_images']==8
manifest={'id':'FAU-000013','name':'Adult baboon','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00013 real, savanna/woodland; representative adult visual','source_master_triangles':reopen['meshes']['FAU-000013_MASTER'],'source':idx,'rigged_source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'runtime_sha256':{t:sha((r/f'Baboon_{t}.glb').read_bytes()) for t in ('mobile','HQ')},'visual_review':'Original adult olive-baboon-like phenotype: elongated tapered muzzle, pronounced cheek pouches, naturally small eyes and ears, long slender quadruped stance, extended fingers and grasping rear toes, characteristic raised arching tail with four animated segments and muted ischial callosities. Olive-brown guard hair and dark bare muzzle. Species-specific visual alarm display. Reviewed adult static previews, sampled actual poses and GLB roundtrip. R1 district silhouette only; no close-up or game physics claim.','physical_android_fps':'Not measured'}
samples=json.loads((root/'deform-final.json').read_text());early=json.loads((root/'deform-preweight.json').read_text()) if (root/'deform-preweight.json').exists() else [];manifest['sampled_R0_deformation']={'edge_length_cutoff_m':.008,'sample_count':len(samples),'initial_over_2x_edge_observations':sum(v['over_2x'] for v in early) if early else None,'final_over_2x_edge_observations':sum(v['over_2x'] for v in samples),'initial_max_edge_stretch_ratio':max(v['max'] for v in early) if early else None,'final_max_edge_stretch_ratio':max(v['max'] for v in samples),'samples':samples};
(qa/'baboon_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('FAU013_PACKAGE_READY',idx['sha256'],reopen)
