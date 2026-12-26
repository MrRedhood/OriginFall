"""Package only verified adult giant-panda exterior art; parent owns repo status."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil
root=Path(__file__).resolve().parent;r=root/'rigged';out=root/'package';p=r/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/panda']:(out/q).mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
b=(r/'Giant_Panda_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 n=f'Giant_Panda_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/n).write_bytes(c);parts.append(dict(path=n,size=len(c),sha256=sha(c)))
assert hashlib.sha256(b''.join((sdir/x['path']).read_bytes() for x in parts)).hexdigest()==sha(b)
idx=dict(reconstruct_to='Giant_Panda_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b),note='Lossless transport parts; join and verify before opening.')
(sdir/'Giant_Panda_RIGGED.blend.parts.json').write_text(json.dumps(idx,indent=2)+'\n')
for f in ('sculpt_panda.py','coat_panda.py','bake_panda.py','rig_panda.py','render_panda.py','render_pose_panda.py','render_exported_panda.py','validate_panda.py','check_panda.gd','reopen_panda.py','qa_panda.sh','join_blender_source.py','package_panda.py'):
 shutil.copyfile(root/f,out/'assets/authoring/fauna/panda'/f)
for tier in ('mobile','HQ'):
 n=f'Giant_Panda_{tier}.glb';shutil.copyfile(r/n,out/'assets/runtime/fauna'/n)
f=p/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0
shutil.copyfile(f,out/'assets/runtime/map_icons/Giant_Panda_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+22)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+22);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=92)
qa=out/'assets/qa'
sheet([(l,p/(l+'.png')) for l in ('MASTER','HQ','R0','R1')],qa/'giant_panda_contact.jpg',2,420,350)
poses=['idle_1','walk_13','walk_25','walk_37','trot_17','drink_37','alert_37','listen_37','bamboo_feed_33','sniff_walk_33','run_13','rest_73','stretch_37','death_73']
sheet([(label,p/(label+'.png')) for label in poses],qa/'giant_panda_poses.jpg',4,280,235)
sheet([(l,p/f'FAU-000010_{l}_roundtrip.png') for l in ('HQ','R0','R1')],qa/'giant_panda_glb_roundtrip.jpg',3,360,300)
sheet([(l,root/'coated3'/f'{l}.png') for l in ['MASTER_side','MASTER_front']],qa/'giant_panda_source_detail.jpg',2,480,480)
reopen=json.loads((r/'reopen.json').read_text());assert reopen['actions']==15 and reopen['packed_images']==8
manifest={'id':'FAU-000010','name':'Adult giant panda','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00010 real, mountain bamboo forest; representative adult visual','source_master_triangles':reopen['meshes']['FAU-000010_MASTER'],'source':idx,'rigged_source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'runtime_sha256':{t:sha((r/f'Giant_Panda_{t}.glb').read_bytes()) for t in ('mobile','HQ')},'visual_review':'Original round compact deep torso, broad hindquarters, broad cheek skull and short muzzle, small rounded black ears, actual black saddle and black limbs, angled orbital patches, small toes/claws, restrained baked natural coat. Adult static preview, sampled real pose states and GLB roundtrip. Forage gesture animates without a bamboo prop or gameplay. R1 is a district-scale representation, not a close-up.','physical_android_fps':'Not measured'}
(qa/'giant_panda_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('FAU010_PACKAGE_READY',idx['sha256'],reopen)
