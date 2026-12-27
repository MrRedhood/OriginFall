"""Package verified texture-only candidate; no repository mutations."""
import json,hashlib
from pathlib import Path
p=Path(__file__).resolve().parent
load=lambda name:json.loads((p/name).read_text())
dump=lambda name,data:(p/name).write_text(json.dumps(data,indent=2)+'\n')
sha=lambda b:hashlib.sha256(b).hexdigest()
files={}
base='Wildlife_Terrestrial_037_001'
def add(prefix,name,local=None):files[f'{prefix}/{name}']=local or name
def split(prefix,name,chunk):
 data=(p/name).read_bytes(); parts=[]
 for i,off in enumerate(range(0,len(data),chunk),1):
  part=f'{name}.part{i:02d}'; b=data[off:off+chunk]; (p/part).write_bytes(b)
  parts.append({'path':part,'size':len(b),'sha256':sha(b)}); add(prefix,part)
 assert b''.join((p/x['path']).read_bytes() for x in parts)==data
 manifest=f'{name}.parts.json'
 dump(manifest,{'reconstruct_to':name,'size':len(data),'sha256':sha(data),'parts':parts,'verified_byte_identical_reconstruction':True,'note':'Exact revised parts are authoritative; older direct/parts copies are archival.'})
 add(prefix,manifest)
 return sha(data),f'{prefix}/{manifest}'
audit=load('texture_exactness.json')
assert audit[0]['after_sha256']==sha((p/f'{base}.glb').read_bytes())
add('assets/runtime/fauna',f'{base}.glb')
hq_sha,hq_manifest=split('assets/runtime/fauna',f'{base}_HQ.glb',4*1024*1024)
assert hq_sha==audit[1]['after_sha256']
source_sha,source_manifest=split('assets/blender/fauna',f'{base}_QUILL_REFINED.blend',3400000)
qa_prefix='wildlife_terrestrial_037_001_quill'
for local in ('texture_exactness.json','source_exactness.json','actual_godot_full_edges.json','compare_hq.jpg','godot_full_verify.log','godot_test_spec.json'):
 add('assets/qa',f'{qa_prefix}_{local}',local)
for n in ('refine_quill_atlas.py','render_quill_comparison.py','update_source_quill_atlas.py','package_quill_refinement.py'):
 add('assets/authoring/fauna/wildlife_terrestrial_037_001/realistic',n)
ids=load('godot_test_spec.json')['ids']
patch={'schema':1,'revision':'realistic_wild_adult_quill_texture_refinement','runtime_path':f'assets/runtime/fauna/{base}.glb','old_mobile_sha256':audit[0]['before_sha256'],'new_mobile_sha256':audit[0]['after_sha256'],'optional_HQ_runtime_path':f'assets/runtime/fauna/{base}_HQ.glb','previous_HQ_sha256':audit[1]['before_sha256'],'HQ_sha256':hq_sha,'source':source_manifest,'source_sha256':source_sha,'affected_ids':ids,'refined_texture_ids':['FAU-000044','FAU-000045'],'canonical_bind_rest_unchanged':True,'native_clip_names_unchanged':True,'per_id':{},'motion_library_compatible':True,'verified_actual_Godot':True,'primary_count_delta':0,'optional_HQ_parts_manifest':hq_manifest,'direct_HQ_is_archival':True,'geometry_material_texture_count_unchanged':True,'non_target_atlas_pixels_unchanged':True}
dump('binding_patch.json',patch);add('assets/qa',f'{qa_prefix}_binding_patch.json','binding_patch.json')
dump('payload.json',{'source_directory':str(p),'files':files,'count':0,'revised_count':2,'revised_ids':patch['refined_texture_ids'],'binding_patch':patch,'qa':'Species-targeted atlas refinement only: directional quill/guard-hair texture for hedgehog and porcupine. Texture counts/resolutions and all non-image metadata/data identical. All other atlas pixels exact. Full actual final-payload Godot run 16 IDs / 268 supported / 84 fallbacks / zero failures or over-two-times edges / 1.77677 max; source reopened, 80 meshes and 16 rigs retained. Smaller compressed files, no new runtime geometry or memory budget.'})
assert all((p/x).is_file() and (p/x).stat().st_size<11_500_000 for x in files.values())
print(len(files),sum((p/x).stat().st_size for x in files.values()),source_sha)
