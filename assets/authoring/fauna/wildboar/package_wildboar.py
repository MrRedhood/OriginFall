"""Package only verified adult wildboar exterior art; parent owns repo status."""
from pathlib import Path
from PIL import Image,ImageDraw
import hashlib,json,shutil
root=Path(__file__).resolve().parent;r=root/'rigged';out=root/'package';p=r/'preview'
for q in ['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa','assets/authoring/fauna/wildboar']:(out/q).mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
b=(r/'WildBoar_rigged.blend').read_bytes();sdir=out/'assets/blender/fauna';parts=[]
for i,off in enumerate(range(0,len(b),3_500_000),1):
 n=f'WildBoar_RIGGED.blend.part{i:02}';c=b[off:off+3_500_000];(sdir/n).write_bytes(c);parts.append(dict(path=n,size=len(c),sha256=sha(c)))
assert hashlib.sha256(b''.join((sdir/x['path']).read_bytes() for x in parts)).hexdigest()==sha(b)
idx=dict(reconstruct_to='WildBoar_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b),note='Lossless transport parts; join and verify before opening.')
(sdir/'WildBoar_RIGGED.blend.parts.json').write_text(json.dumps(idx,indent=2)+'\n')
for f in ('sculpt_wildboar.py','tighten_wildboar.py','coat_wildboar.py','bake_wildboar.py','rig_wildboar.py','render_wildboar.py','render_pose_wildboar.py','render_detail_wildboar.py','render_exported_wildboar.py','validate_wildboar.py','check_wildboar.gd','reopen_wildboar.py','qa_wildboar.sh','check_deform_wildboar.py','check_horn_wildboar.py','check_landing_wildboar.py','join_blender_source.py','package_wildboar.py'):
 shutil.copyfile(root/f,out/'assets/authoring/fauna/wildboar'/f)
for tier in ('mobile','HQ'):
 n=f'WildBoar_{tier}.glb';shutil.copyfile(r/n,out/'assets/runtime/fauna'/n)
f=p/'map.png';a=Image.open(f).convert('RGBA');assert a.getchannel('A').getextrema()[0]==0 and a.getchannel('A').getextrema()[1]>0
shutil.copyfile(f,out/'assets/runtime/map_icons/WildBoar_map.png')
def sheet(files,path,cols,w,h):
 n=(len(files)+cols-1)//cols;im=Image.new('RGB',(cols*w,n*(h+22)),(78,83,81));d=ImageDraw.Draw(im)
 for i,(label,f) in enumerate(files):
  a=Image.open(f).convert('RGBA');a.thumbnail((w,h));x=i%cols*w;y=i//cols*(h+22);im.paste(a,(x+(w-a.width)//2,y+(h-a.height)//2),a);d.text((x+5,y+h+4),label,fill='white')
 im.save(path,quality=92)
qa=out/'assets/qa'
sheet([(l,p/(l+'.png')) for l in ('MASTER','HQ','R0','R1')],qa/'wildboar_contact.jpg',2,420,350)
poses=['idle_1','walk_13','walk_25','walk_37','trot_17','drink_37','alert_37','tusk_display_37','root_dig_33','forage_step_37','root_soil_33','run_13','rest_73','charge_13','death_73']
sheet([(label,p/(label+'.png')) for label in poses],qa/'wildboar_poses.jpg',4,280,235)
sheet([(l,p/f'FAU-000029_{l}_roundtrip.png') for l in ('HQ','R0','R1')],qa/'wildboar_glb_roundtrip.jpg',3,360,300)
sheet([(l,root/'coated2'/f'{l}.png') for l in ['MASTER_side','MASTER_front']],qa/'wildboar_source_detail.jpg',2,480,480)
sheet([(l+' '+k,r/'close_detail'/f'{l}_{k}.png') for l in ('MASTER','HQ','R0') for k in ('head','skin','tusk_front')],qa/'wildboar_close_detail.jpg',3,480,420)
reopen=json.loads((r/'reopen.json').read_text());assert reopen['actions']==15 and reopen['packed_images']==8
manifest={'id':'FAU-000029','name':'Adult Wild Boar','catalog_source':'docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz','catalog_blob':'dd1c3ef63c1b6ff2e2bb660befa71eb0179308c2','source_record':'FAU-00029 real, forest/grassland, roots/nuts/insects, sounder, root soil and charge when cornered, bristled back and tusks. Adult male Eurasian wild boar representative.','source_master_triangles':reopen['meshes']['FAU-000029_MASTER'],'source':idx,'rigged_source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'motion_pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'runtime_sha256':{t:sha((r/f'WildBoar_{t}.glb').read_bytes()) for t in ('mobile','HQ')},'visual_review':'Original mature male Eurasian wild boar: high bristled withers, stocky deep chest sloping to lower rump, long wedge skull, dark flat nostril disc, actual curved lower ivory tusks and small upper canines, coarse naturally dark grizzled brown coat, short sturdy cloven limbs and fine straight hanging tail. Root soil, root dig, forage, tusk display and charge in-place art clips; no terrain gameplay. Reviewed static/close/pose and true GLB roundtrip; R1 district silhouette only. No physical Android FPS claim.','physical_android_fps':'Not measured'}
samples=json.loads((root/'deform-final.json').read_text());early=json.loads((root/'deform-preweight.json').read_text()) if (root/'deform-preweight.json').exists() else [];manifest['sampled_R0_deformation']={'edge_length_cutoff_m':.012,'sample_count':len(samples),'comparison_note':'Initial comparison uses earlier anatomy (geometry also changed), hard scalp/ear neck weighting and earlier pose parameters. Final corrections include revised crest and ears, continuous head/ear weighting and two bounded adjacency iterations; QA progression is not a controlled same-mesh benchmark.', 'initial_over_2x_edge_observations':sum(v['over_2x'] for v in early) if early else None,'final_over_2x_edge_observations':sum(v['over_2x'] for v in samples),'initial_max_edge_stretch_ratio':max(v['max'] for v in early) if early else None,'final_max_edge_stretch_ratio':max(v['max'] for v in samples),'samples':samples};
manifest['sampled_R0_tusk_tail_clearance']=json.loads((root/'horn-final.json').read_text());q=manifest['sampled_R0_tusk_tail_clearance'];assert q['total_tusk_overlapping_triangle_pairs']==0 and q['total_tail_overlapping_triangle_pairs']==0 and q['tusk_floor_min_m']>=-.003 and q['tail_floor_min_m']>=-.003 and q['full_mesh_floor_min_m']>=-.003 and q['worst_tusk_root_nearest_jaw_m']<=.035
manifest['sampled_R0_torso_landing']={'initial':json.loads((root/'landing-preweight.json').read_text()) if (root/'landing-preweight.json').exists() else None,'final':json.loads((root/'landing-final.json').read_text()),'scope':'Rest is standing crouched rest, not lying down. Death end-frame midbody side floor contact; actual evaluated R0, not physics ragdoll.'}
assert next(v for v in manifest['sampled_R0_torso_landing']['final'] if v['clip']=='death')['body_floor_min_m']<.10
(qa/'wildboar_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('FAU029_PACKAGE_READY',idx['sha256'],reopen)
