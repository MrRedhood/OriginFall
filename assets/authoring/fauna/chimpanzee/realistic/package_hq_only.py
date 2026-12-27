"""Exact verified HQ-only follow-up for a prior staged adult art revision.
Shippable mobile GLB bytes and binding/action metadata remain unchanged."""
import sys,json,hashlib,shutil
from pathlib import Path
d,previous=map(lambda p:Path(p).resolve(),sys.argv[1:3]);g=json.load(open(d/'geometry_qa.json'));old=json.load(open(previous/'payload.json'))['binding_patch'];qa=json.load(open(d/'actual_godot_full_edges.json'));before=json.load(open(d/'before_full_edges.json'));re=json.load(open(d/'reopen.json'))
assert not qa['failures'] and not qa['near_over_2x_observations'];assert g['mobile_sha256']==old['new_mobile_sha256']
mobile=next(x for x in d.glob('*.glb') if not x.name.endswith('_HQ.glb'));hq=next(d.glob('*_HQ.glb'));stem=hq.stem.removesuffix('_HQ');source=next(x for x in d.glob('*.blend') if not x.name.endswith('.blend1'))
sha=lambda b:hashlib.sha256(b).hexdigest();assert sha(mobile.read_bytes())==old['new_mobile_sha256'];assert sha(hq.read_bytes())==g['HQ_sha256']
files={}
key=stem.lower()+'_hq_full_edges'
report={'schema':1,'ids':g['ids'],'actual_hq_refined_ids':[r['id'] for r in before['mesh_skin_action_rows'] if r['tier']=='HQ' and any(x['over_2x_observations'] for x in r['checks'])],'unchanged_mobile_sha256':g['mobile_sha256'],'old_HQ_sha256':old['HQ_sha256'],'new_HQ_sha256':g['HQ_sha256'],'existing_binding_patches_unchanged':True,'before_actual_full_edges':before,'after_actual_full_edges':qa,'actual_source_reopened':re,'limits':'HQ only geodesic skin correction after measured full-surface edge audit; no new primary assets, no changed mobile bytes, no physical Android FPS claim.'}
(d/'hq_full_edges_report.json').write_text(json.dumps(report,indent=2));files[f'assets/qa/{key}_report.json']='hq_full_edges_report.json'
shutil.copyfile(Path(__file__).with_name('smooth_hq_only.py'),d/'smooth_hq_only.py');files[f'assets/authoring/fauna/{stem.lower()}/realistic/smooth_hq_only.py']='smooth_hq_only.py'
shutil.copyfile(Path(__file__).with_name('package_hq_only.py'),d/'package_hq_only.py');files[f'assets/authoring/fauna/{stem.lower()}/realistic/package_hq_only.py']='package_hq_only.py'
# Optional HQ direct transport only below 11.5MB; otherwise exact parts.
def chunks(data,name,prefix,size):
 parts=[]
 for j,i in enumerate(range(0,len(data),size),1):
  b=data[i:i+size];n=f'{name}.part{j:02}';(d/n).write_bytes(b);parts.append({'path':n,'size':len(b),'sha256':sha(b)});files[f'{prefix}/{n}']=n
 assert b''.join((d/r['path']).read_bytes() for r in parts)==data
 n=name+'.parts.json';(d/n).write_text(json.dumps({'reconstruct_to':name,'size':len(data),'sha256':sha(data),'parts':parts,'verified_byte_identical_reconstruction':True,'note':'Use exact revised parts; any older direct/parts copy is archival.'},indent=2));files[f'{prefix}/{n}']=n;return f'{prefix}/{n}'
hq_ref=None
if hq.stat().st_size>11_500_000:hq_ref=chunks(hq.read_bytes(),hq.name,'assets/runtime/fauna',6*1024*1024)
else:files[f'assets/runtime/fauna/{hq.name}']=hq.name
sd=source.read_bytes();sn=stem+'_HQ_REFINED.blend'
if len(sd)>3_400_000:source_ref=chunks(sd,sn,'assets/blender/fauna',3_400_000)
else:(d/sn).write_bytes(sd);files[f'assets/blender/fauna/{sn}']=sn;source_ref=f'assets/blender/fauna/{sn}'
patch={'schema':1,'revision':'realistic_wild_adult_hq_skin_refinement','runtime_path':old['runtime_path'],'old_mobile_sha256':g['mobile_sha256'],'new_mobile_sha256':g['mobile_sha256'],'optional_HQ_runtime_path':old['optional_HQ_runtime_path'],'previous_HQ_sha256':old['HQ_sha256'],'HQ_sha256':g['HQ_sha256'],'source':source_ref,'source_sha256':sha(sd),'affected_ids':g['ids'],'refined_hq_ids':report['actual_hq_refined_ids'],'canonical_bind_rest_unchanged':True,'native_clip_names_unchanged':True,'per_id':{},'motion_library_compatible':True,'verified_actual_Godot':True,'primary_count_delta':0}
if hq_ref:patch['optional_HQ_parts_manifest']=hq_ref;patch['direct_HQ_is_archival']=True
(d/'binding_patch.json').write_text(json.dumps(patch,indent=2));files[f'assets/qa/{key}_binding_patch.json']='binding_patch.json'
payload={'source_directory':str(d),'files':files,'count':0,'revised_count':0,'revised_ids':report['actual_hq_refined_ids'],'binding_patch':patch,'qa':f'HQ-only correction for {len(report["actual_hq_refined_ids"])} affected IDs; actual full R0+HQ {qa["supported_motion_tests"]} supported skin motions, zero excess or failures, max {qa["worst_near_edge_stretch_ratio"]:.3f}. Exact mobile unchanged; actual source reopened.'}
(d/'payload.json').write_text(json.dumps(payload,indent=2));print('HQ_ONLY_REFINEMENT_STAGED',stem,len(files),sum((d/v).stat().st_size for v in files.values()),g['HQ_sha256'],hq_ref)
