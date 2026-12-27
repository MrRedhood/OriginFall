"""Render existing authorized original packed GLBs at identical new QA camera/light
for fair before/after visual comparison, original runtime bytes never modified."""
import bpy,sys,json,hashlib
from pathlib import Path
R=Path(__file__).resolve().parent;sys.path.insert(0,str(R));import build_birds_refined as B
for batch,ids in [('birds001',range(1,13)),('birds002',range(13,23))]:
 B.clear();p=R.parent/'priority_animals'/batch/('Priority_Birds_001.glb' if batch=='birds001' else 'Priority_Birds_002.glb');bpy.ops.import_scene.gltf(filepath=str(p));old_sha=hashlib.sha256(p.read_bytes()).hexdigest()
 for i in ids:
  aid=f'PAN-{i:06d}';o=bpy.data.objects[aid+'_R0'];rig=next(m.object for m in o.modifiers if m.type=='ARMATURE');d=R/'bird_work'/aid;rec=json.load(open(d/'authoring.json'));assert old_sha==rec['original_runtime_sha256'];B.render(o,rig,d/'runtime_original_R0.png');print('ORIGINAL_RUNTIME_RENDER',aid,old_sha,flush=True)
