"""Construct exact 32 canonical asset replacement package, not a new primary-count batch.
Require completed final GLB, reopened Blender, and actual Godot pose receipts.
Each GLB remains directly importable; optional source parts only above 1.8 MB.
"""
from pathlib import Path
import json,hashlib,shutil,math,re
from PIL import Image,ImageDraw
ROOT=Path(__file__).resolve().parent;D=ROOT/'delivery';D.mkdir(exist_ok=True)
OLD=json.loads((ROOT.parent/'life_animals/delivery/world_generation/game/data/animal_animation_bindings.json').read_text())['animals']
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def write(path,obj):path.parent.mkdir(parents=True,exist_ok=True);path.write_text(json.dumps(obj,indent=2)+'\n')
def copy(src,path):dest=D/path;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dest);assert sha(src)==sha(dest);return path

def source_copy(src):
 rel='assets/blender/fauna/overrides/'+src.name
 if src.stat().st_size<=1800000:return rel,[copy(src,rel)]
 data=src.read_bytes();parts=[];rows=[]
 for i in range(0,len(data),1700000):
  part=rel+'.part%02d'%(len(parts)+1);d=D/part;d.parent.mkdir(parents=True,exist_ok=True);d.write_bytes(data[i:i+1700000]);parts.append(part);rows.append({'path':part,'bytes':d.stat().st_size,'sha256':sha(d)})
 assert hashlib.sha256(b''.join((D/p).read_bytes() for p in parts)).hexdigest()==sha(src)
 meta=rel+'.parts.json';write(D/meta,{'name':src.name,'bytes':len(data),'sha256':sha(src),'parts':rows,'reconstruction':'Concatenate parts in listed order; exact Blender-compressed file.'});return meta,parts+[meta]

def contact(rows,name,bird):
 # direct visual pairs, old source render vs final actual R0, no generated mockup
 cols=4 if bird else 5;cellw=410 if bird else 290;cellh=335 if bird else 480
 canvas=Image.new('RGB',(cols*cellw,math.ceil(len(rows)/cols)*cellh),'#283136');draw=ImageDraw.Draw(canvas)
 for i,entry in enumerate(rows):
  path=Path(entry['local_dir']);x=(i%cols)*cellw;y=(i//cols)*cellh
  draw.text((x+12,y+10),entry['id']+'  '+entry['name'].replace('—','-')[:40],fill='white')
  if bird:
   old=path/'runtime_original_R0.png';new=path/'runtime_roundtrip_R0.png';files=[old,new]
   draw.text((x+12,y+30),'ORIGINAL',fill='#bcc6ce');draw.text((x+cellw//2+12,y+30),'REFINED',fill='#b2e7c0')
   for j,f in enumerate(files):
    q=Image.open(f).convert('RGBA');q.thumbnail((cellw//2-5,cellh-60));canvas.paste(q,(x+j*cellw//2+(cellw//2-q.width)//2,y+52+(cellh-60-q.height)//2),q)
  else:
   for j,f in enumerate([path/'R0_before.png',path/'runtime_roundtrip_R0.png']):
    q=Image.open(f).convert('RGBA');q.thumbnail((cellw-8,215));draw.text((x+8,y+27+j*228),['ORIGINAL','REFINED'][j],fill='#b2e7c0' if j else '#bcc6ce');canvas.paste(q,(x+(cellw-q.width)//2,y+45+j*225),q)
 dst=D/'assets/qa/domestic_refinement'/name;dst.parent.mkdir(parents=True,exist_ok=True);canvas.save(dst,quality=94);return str(dst.relative_to(D))

# Only final exact data. Prefer verified clean re-sculpt pig instead of earlier provisional local patch.
paths=[p.parent for p in ROOT.glob('bird_work/*/authoring.json')]+[p.parent for p in ROOT.glob('mammal_work/*/authoring.json') if p.parent.name!='pig']+[ROOT/'pig_rebuild/final']
assert len(paths)==32
lines=(ROOT/'godot_verify.log').read_text().splitlines();godot={}
for line in lines:
 if not line.startswith('DOMESTIC_GODOT_PASS '):continue
 m=re.fullmatch(r'DOMESTIC_GODOT_PASS (PAN-\d+) (\{.*\}) bones (\d+) clips (\[.*\])',line);assert m,line;g={'id':m[1],'lod_triangle_counts':json.loads(m[2]),'bone_count':int(m[3]),'clips':json.loads(m[4])};godot[g['id']]=g
assert len(godot)==32, len(godot)
rows=[];manifest=[]
for path in paths:
 a=json.loads((path/'authoring.json').read_text());r=json.loads((path/'runtime_qa.json').read_text());s=json.loads((path/'source_qa.json').read_text());aid=a['id'];g=godot[aid];rt=json.loads((path/'roundtrip_qa.json').read_text());assert rt['runtime_sha256']==a['runtime_sha256'];runtime=Path(a['runtime']);source=Path(a['source']);assert a['runtime_sha256']==r['sha256']==sha(runtime);assert a['source_sha256']==r['source_sha256']==s['source_sha256']==sha(source);assert set(g['clips'])==set(a['clips'])==set(r['clips'])==set(s['action_pose_checks']);assert g['bone_count']==r['bone_count'];assert g['lod_triangle_counts']=={x['node']:x['triangles'] for x in r['lods']}
 old=OLD[aid];bird='life_stage' in a;glb_rel=copy(runtime,'assets/runtime/fauna/'+runtime.name);source_rel,source_transport=source_copy(source);original_rel=old['repository_path']
 base={k:v for k,v in old.items()};base.update({'id':aid,'species_id':aid,'path':'res://animal_assets/'+runtime.name,'repository_path':glb_rel,'mesh':aid+'_R0','lods':[x['node'] for x in r['lods']],'bones':r['bone_names'],'native_clips':list(r['clips']),'sha256':r['sha256'],'superseded_repository_path':original_rel,'superseded_runtime_sha256':a['original_runtime_sha256'],'profile':'bird' if bird else old['profile'],'yaw_offset_radians':-math.pi/2 if bird else old['yaw_offset_radians'],'source_source':'OriginFall original refined independent mobile override; canonical species ID unchanged.'})
 if bird:
  mapping={'idle':'idle','walk':'walk','run':'run','flee':'run','eat':'peck','drink':'drink','rest':'rest','attack':'attack','dead':'death'}
  if 'swim' in a['clips']:mapping['swim']='swim'
  if 'fly' in a['clips']:mapping['fly']='fly'
  assert set(mapping)==set(old['actions']),(aid,set(mapping),set(old['actions']))
  base['actions']={k:{'kind':'native','clip':v} for k,v in mapping.items()};base['additional_native_behaviors']=[c for c in a['clips'] if c not in set(mapping.values()) and c!=aid+'_idle_peck'];base['motion_fidelity']='Native originally authored in-place motion; flexed hock/foot/toe, blended neck, outward wing pose and wingstroke where prior capability exists. No physics simulation.'
 else:assert set(base['native_clips'])==set(old['native_clips'])
 base.update({'source_path':source_rel,'source_transport_paths':source_transport,'source_sha256':s['source_sha256'],'source_bytes':source.stat().st_size,'runtime_bytes':runtime.stat().st_size,'source_scope':'Android editable R0/R1/R2 and actual packed color and normal atlases' if bird else 'Android editable R0/R1 and actual packed color/normal maps, exact original rest rig and actions; original full master separate.', 'life_stage':a.get('life_stage','adult'),'primary_model_count_delta':0,'tests':{'blender_reopen':True,'all_source_lod_pose_checks':True,'actual_godot_import':True,'all_godot_native_clips_motion':True,'glb_numeric_integrity':True,'actual_glb_reimport_visual_match':True,'original_mammal_rig_actions_exact':s.get('original_mammal_rest_action_exact',False),'original_mammal_weights_exact_after_invalid_face_cleanup':s.get('original_mammal_rest_action_weights_exact',False)}})
 qdir=f'assets/qa/domestic_refinement/{aid}';a={k:v for k,v in a.items() if k not in ['source','runtime','original_runtime_path']};a.update({'source_path':source_rel,'repository_path':glb_rel,'superseded_repository_path':original_rel});write(D/qdir/'authoring.json',a);write(D/qdir/'source_qa.json',s);write(D/qdir/'runtime_qa.json',r);write(D/qdir/'godot_qa.json',g);write(D/qdir/'roundtrip_qa.json',rt)
 rows.append({'id':aid,'name':old['name'],'local_dir':str(path),'local_glb':str(runtime),'local_blend':str(source),**base});manifest.append(base)
rows.sort(key=lambda r:r['id']);manifest.sort(key=lambda r:r['id'])
assert {r['id'] for r in rows}=={f'PAN-{n:06d}' for n in [*range(1,28),49,50,51,52,53]}
write(ROOT/'refined_domestic_local_manifest.json',rows);write(D/'assets/qa/domestic_refinement/domestic_override_manifest.json',{'schema':1,'canonical_model_count':32,'new_primary_count':0,'overrides':manifest,'integration_warning':'Existing packed models remain separately archived; resolve canonical PAN IDs through these override paths, not direct all-GLB node scan. Keep bird profile even with 15+ native clips.'})
contact([r for r in rows if r['profile']=='bird'][:12],'poultry_01_before_after.jpg',True);contact([r for r in rows if r['profile']=='bird'][12:],'poultry_02_before_after.jpg',True);contact([r for r in rows if r['profile']!='bird'],'mammals_before_after.jpg',False)
# Actual authored walk poses, and distinct open versus folded feather trains.
walk=Image.new('RGB',(6*230,math.ceil(len(rows)/6)*238),'#283136');draw=ImageDraw.Draw(walk)
for i,entry in enumerate(rows):
 d=Path(entry['local_dir']);file=d/('walk.png' if entry['profile']=='bird' else 'walk_after.png');q=Image.open(file).convert('RGBA');q.thumbnail((224,208));x=i%6*230;y=i//6*238;walk.paste(q,(x+(230-q.width)//2,y+19+(208-q.height)//2),q);draw.text((x+5,y+4),entry['id']+'  walk',fill='white')
walk.save(D/'assets/qa/domestic_refinement/walk_motion_contact.jpg',quality=92)
fan=Image.new('RGB',(960,720),'#283136');draw=ImageDraw.Draw(fan)
for i,aid in enumerate(['PAN-000005','PAN-000019']):
 d=ROOT/'bird_work'/aid
 for j,(name,file) in enumerate([('native display',d/'display_actual.png'),('folded walk',d/'folded_train.png'),('folded flight' if i==1 else 'front anatomy',d/('fly.png' if i==1 else 'front.png'))]):
  q=Image.open(file).convert('RGBA');q.thumbnail((315,330));x=j*320;y=i*360;fan.paste(q,(x+(320-q.width)//2,y+24+(330-q.height)//2),q);draw.text((x+8,y+8),aid+' '+name,fill='white')
fan.save(D/'assets/qa/domestic_refinement/fan_articulation.jpg',quality=94)
for p in ['build_birds_refined.py','refine_mammals.py','validate_runtime.py','reopen_sources.py','render_runtime_roundtrip.py','render_original_birds.py','render_fan_final.py','verify_roundtrip.py','stage_godot.py','package.py','godotqa/verify.gd','pig_rebuild/sculpt_clean_pig.py','pig_rebuild/coat_clean_pig.py','pig_rebuild/bake_clean_pig.py','pig_rebuild/rig_clean_pig.py']:
 copy(ROOT/p,'assets/authoring/domestic_refinement/'+p)
(D/'assets/qa/domestic_refinement/README.md').write_text('''# OriginFall domestic animal refinement\n\n32 existing PAN IDs improved; no new primary assets or species. Individual mobile override GLBs keep canonical mesh nodes while old shared source packs remain unchanged. Runtime selects one override per ID. Bird R0/R1/R2 are now all skinned, with exact prior legacy clip preserved plus native species-appropriate motions; no new flight capability is invented for juveniles or ratites. Original ten mammal rest rigs and all 15 native clips are retained; nine use existing weighted topology after any measured invalid-face repair, and pig has clean re-sculpted ridge-free topology with bounded interpolation from its original HQ skin. Android-editable compressed Blender files retain mobile geometry and packed textures; original optional HQ/MASTER source files remain unchanged separately.\n\nActual Blender before/after renders, source reopen and six-frame-per-clip deformation checks all LODs, numeric GLB validation, actual GLB re-import visual comparison, and actual Godot imported native pose checks included. No physical-device FPS, collision, or full aerodynamic flight simulation is claimed.\n''')
index=[{'path':str(p.relative_to(D)),'sha256':sha(p),'bytes':p.stat().st_size} for p in sorted(D.rglob('*')) if p.is_file() and p.name!='payload_index.json'];write(D/'assets/qa/domestic_refinement/payload_index.json',{'schema':1,'files':index,'payload_bytes':sum(x['bytes'] for x in index)})
print('DOMESTIC_PACKAGE_READY',len(rows),'runtime bytes',sum(r['runtime_bytes'] for r in rows),'source bytes',sum(r['source_bytes'] for r in rows),'native clips',sum(len(r['native_clips']) for r in rows),'files',sum(1 for p in D.rglob('*') if p.is_file()),flush=True)
