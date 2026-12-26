"""Package only verified adult capebuffalo exterior art; parent owns repo status."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil
root=Path(__file__).resolve().parent;r=root/'rigged';out=root/'package';p=r/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/capebuffalo']:(out/q).mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
b=(r/'CapeBuffalo_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 n=f'CapeBuffalo_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/n).write_bytes(c);parts.append(dict(path=n,size=len(c),sha256=sha(c)))
assert hashlib.sha256(b''.join((sdir/x['path']).read_bytes() for x in parts)).hexdigest()==sha(b)
idx=dict(reconstruct_to='CapeBuffalo_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b),note='Lossless transport parts; join and verify before opening.')
(sdir/'CapeBuffalo_RIGGED.blend.parts.json').write_text(json.dumps(idx,indent=2)+'\n')
for f in ('sculpt_capebuffalo.py','coat_capebuffalo.py','bake_capebuffalo.py','rig_capebuffalo.py','render_capebuffalo.py','render_pose_capebuffalo.py','render_exported_capebuffalo.py','validate_capebuffalo.py','check_capebuffalo.gd','reopen_capebuffalo.py','qa_capebuffalo.sh','check_deform_capebuffalo.py','join_blender_source.py','package_capebuffalo.py'):
 shutil.copyfile(root/f,out/'assets/authoring/fauna/capebuffalo'/f)
for tier in ('mobile','HQ'):
 n=f'CapeBuffalo_{tier}.glb';shutil.copyfile(r/n,out/'assets/runtime/fauna'/n)
f=p/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0
shutil.copyfile(f,out/'assets/runtime/map_icons/CapeBuffalo_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+22)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+22);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=92)
qa=out/'assets/qa'
sheet([(l,p/(l+'.png')) for l in ('MASTER','HQ','R0','R1')],qa/'capebuffalo_contact.jpg',2,420,350)
poses=['idle_1','walk_13','walk_25','walk_37','trot_17','drink_37','alert_37','listen_37','defense_display_33','wade_37','graze_walk_33','run_13','rest_73','stretch_37','death_73']
sheet([(label,p/(label+'.png')) for label in poses],qa/'capebuffalo_poses.jpg',4,280,235)
sheet([(l,p/f'FAU-000017_{l}_roundtrip.png') for l in ('HQ','R0','R1')],qa/'capebuffalo_glb_roundtrip.jpg',3,360,300)
sheet([(l,root/'coated4'/f'{l}.png') for l in ['MASTER_side','MASTER_front']],qa/'capebuffalo_source_detail.jpg',2,480,480)
reopen=json.loads((r/'reopen.json').read_text());assert reopen['actions']==15 and reopen['packed_images']==8
manifest={'id':'FAU-000017','name':'Adult Cape buffalo','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00017 real, savanna/wetland. Original catalog realm label water/aquatic is biologically inconsistent with primarily terrestrial Cape buffalo; this asset is an exterior land-mammal model with wetland wading clip only.','source_master_triangles':reopen['meshes']['FAU-000017_MASTER'],'source':idx,'rigged_source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'runtime_sha256':{t:sha((r/f'CapeBuffalo_{t}.glb').read_bytes()) for t in ('mobile','HQ')},'visual_review':'Original adult Cape buffalo bull exterior: massively deep dark body, heavy withers/brisket, robust rounded rump, short muscular neck, broad descending face, pronounced fused frontal horn boss, outward-downward-upward sweeping horns, large drooping ears and wide cloven hooves. Natural near-black slate/brown hide, matte keratin horns, sparse hair, subtle dusty lower limbs and tufted tail. Species-specific braced defense display, grazing and wading gait. Reviewed adult static previews, sampled actual poses and GLB roundtrip. R1 district silhouette only; no close-up or game physics claim.','physical_android_fps':'Not measured'}
samples=json.loads((root/'deform-final.json').read_text());early=json.loads((root/'deform-preweight.json').read_text()) if (root/'deform-preweight.json').exists() else [];manifest['sampled_R0_deformation']={'edge_length_cutoff_m':.012,'sample_count':len(samples),'comparison_note':'Initial comparison is an earlier anatomy and rig revision (geometry also changed); values indicate QA progress, not a controlled same-mesh benchmark.', 'initial_over_2x_edge_observations':sum(v['over_2x'] for v in early) if early else None,'final_over_2x_edge_observations':sum(v['over_2x'] for v in samples),'initial_max_edge_stretch_ratio':max(v['max'] for v in early) if early else None,'final_max_edge_stretch_ratio':max(v['max'] for v in samples),'samples':samples};
(qa/'capebuffalo_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('FAU017_PACKAGE_READY',idx['sha256'],reopen)
