"""Package only verified adult wildebeest exterior art; parent owns repo status."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil
root=Path(__file__).resolve().parent;r=root/'rigged';out=root/'package';p=r/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/wildebeest']:(out/q).mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
b=(r/'Wildebeest_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 n=f'Wildebeest_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/n).write_bytes(c);parts.append(dict(path=n,size=len(c),sha256=sha(c)))
assert hashlib.sha256(b''.join((sdir/x['path']).read_bytes() for x in parts)).hexdigest()==sha(b)
idx=dict(reconstruct_to='Wildebeest_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b),note='Lossless transport parts; join and verify before opening.')
(sdir/'Wildebeest_RIGGED.blend.parts.json').write_text(json.dumps(idx,indent=2)+'\n')
for f in ('sculpt_wildebeest.py','coat_wildebeest.py','bake_wildebeest.py','rig_wildebeest.py','render_wildebeest.py','render_pose_wildebeest.py','render_exported_wildebeest.py','validate_wildebeest.py','check_wildebeest.gd','reopen_wildebeest.py','qa_wildebeest.sh','check_deform_wildebeest.py','join_blender_source.py','package_wildebeest.py'):
 shutil.copyfile(root/f,out/'assets/authoring/fauna/wildebeest'/f)
for tier in ('mobile','HQ'):
 n=f'Wildebeest_{tier}.glb';shutil.copyfile(r/n,out/'assets/runtime/fauna'/n)
f=p/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0
shutil.copyfile(f,out/'assets/runtime/map_icons/Wildebeest_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+22)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+22);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=92)
qa=out/'assets/qa'
sheet([(l,p/(l+'.png')) for l in ('MASTER','HQ','R0','R1')],qa/'wildebeest_contact.jpg',2,420,350)
poses=['idle_1','walk_13','walk_25','walk_37','trot_17','drink_37','alert_37','listen_37','herd_scan_33','graze_walk_33','run_13','rest_73','stretch_37','death_73']
sheet([(label,p/(label+'.png')) for label in poses],qa/'wildebeest_poses.jpg',4,280,235)
sheet([(l,p/f'FAU-000016_{l}_roundtrip.png') for l in ('HQ','R0','R1')],qa/'wildebeest_glb_roundtrip.jpg',3,360,300)
sheet([(l,root/'coated2'/f'{l}.png') for l in ['MASTER_side','MASTER_front']],qa/'wildebeest_source_detail.jpg',2,480,480)
reopen=json.loads((r/'reopen.json').read_text());assert reopen['actions']==15 and reopen['packed_images']==8
manifest={'id':'FAU-000016','name':'Adult wildebeest','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00016 real, savanna; representative adult visual','source_master_triangles':reopen['meshes']['FAU-000016_MASTER'],'source':idx,'rigged_source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'runtime_sha256':{t:sha((r/f'Wildebeest_{t}.glb').read_bytes()) for t in ('mobile','HQ')},'visual_review':'Original adult blue wildebeest exterior: high massive forequarters/deep brisket and sloping lighter hindquarters, short muscular neck, long broad bovine muzzle, distinct curved horns sweeping laterally then upward, lateral ears, dark dorsal mane and layered beard, slim legs with cloven hooves and black tail brush. Natural blue-grey taupe coat with subdued dark shoulder shadow bars, dark face and keratin horns. Species-specific herd lookout and grazing gait. Reviewed adult static previews, sampled actual poses and GLB roundtrip. R1 district silhouette only; no close-up or game physics claim.','physical_android_fps':'Not measured'}
samples=json.loads((root/'deform-final.json').read_text());early=json.loads((root/'deform-preweight.json').read_text()) if (root/'deform-preweight.json').exists() else [];manifest['sampled_R0_deformation']={'edge_length_cutoff_m':.012,'sample_count':len(samples),'comparison_note':'Initial comparison is the earlier rig revision where available.', 'initial_over_2x_edge_observations':sum(v['over_2x'] for v in early) if early else None,'final_over_2x_edge_observations':sum(v['over_2x'] for v in samples),'initial_max_edge_stretch_ratio':max(v['max'] for v in early) if early else None,'final_max_edge_stretch_ratio':max(v['max'] for v in samples),'samples':samples};
(qa/'wildebeest_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('FAU016_PACKAGE_READY',idx['sha256'],reopen)
