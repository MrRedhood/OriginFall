import bpy,sys,json
from pathlib import Path
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000029_R0'];rig=bpy.data.objects['FAU-000029_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
# Midbody area excluding limbs/head/tusks
ids=[v.index for v in mesh.data.vertices if -.38<v.co.y<.47 and .39<v.co.z<.85 and abs(v.co.x)>.13]
assert len(ids)>40
records=[]
for name in ['rest','death']:
 a=bpy.data.actions[name];rig.animation_data.action=a
 scene.frame_set(round(a.frame_range[1]));bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();zs=[(ev.matrix_world@m.vertices[i].co).z for i in ids];records.append({'clip':name,'frame':scene.frame_current,'body_floor_min_m':min(zs),'body_floor_median_m':sorted(zs)[len(zs)//2]});ev.to_mesh_clear()
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(records,indent=2));print(records)
