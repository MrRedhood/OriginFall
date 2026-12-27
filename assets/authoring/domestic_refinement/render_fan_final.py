"""Fair uncropped source, original GLB and final GLB renders for broad display fan variants."""
import bpy,json,sys
from pathlib import Path
R=Path(__file__).resolve().parent;sys.path.insert(0,str(R));import build_birds_refined as B
for i in [5,19]:
 aid=f'PAN-{i:06d}';d=R/'bird_work'/aid;a=json.loads((d/'authoring.json').read_text());bpy.ops.wm.open_mainfile(filepath=a['source']);o=bpy.data.objects[aid+'_R0'];rig=next(m.object for m in o.modifiers if m.type=='ARMATURE');B.render(o,rig,d/'R0.png');B.render(o,rig,d/'folded_train.png',action='walk');B.render(o,rig,d/'front.png',view='front');B.render(o,rig,d/'display_actual.png',action='display')
 if i==19:B.render(o,rig,d/'fly.png',action='fly')
 B.clear();bpy.ops.import_scene.gltf(filepath=a['runtime']);o=bpy.data.objects[aid+'_R0'];rig=next(m.object for m in o.modifiers if m.type=='ARMATURE');B.render(o,rig,d/'runtime_roundtrip_R0.png')
 B.clear();bpy.ops.import_scene.gltf(filepath=a['original_runtime_path']);o=bpy.data.objects[aid+'_R0'];rig=next(m.object for m in o.modifiers if m.type=='ARMATURE');B.render(o,rig,d/'runtime_original_R0.png');print('FINAL_FAN_RENDER_PASS',aid,flush=True)
