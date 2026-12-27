import bpy,sys,json
from pathlib import Path
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000036_R0'];rig=bpy.data.objects['FAU-000036_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
ids=[v.index for v in mesh.data.vertices if -.32<v.co.y<.62 and .19<v.co.z<.60 and abs(v.co.x)>.13]
assert len(ids)>35
tail_ids=[v.index for v in mesh.data.vertices if v.co.y>1.13 and v.co.y<2.97];assert len(tail_ids)>25
records=[]
for name in ['rest','death','swim','dive','paddle','tail_sweep']:
 a=bpy.data.actions[name];rig.animation_data.action=a;start,end=map(int,a.frame_range);f=(start+end)//2 if name in ('swim','dive','paddle','tail_sweep') else end
 scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();zs=[(ev.matrix_world@m.vertices[i].co).z for i in ids];allz=[(ev.matrix_world@v.co).z for v in m.vertices];records.append({'clip':name,'frame':f,'body_floor_min_m':min(zs),'body_floor_median_m':sorted(zs)[len(zs)//2],'full_mesh_min_m':min(allz),'tail_min_m':min(allz[i] for i in tail_ids),'tail_max_m':max(allz[i] for i in tail_ids)});ev.to_mesh_clear()
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(records,indent=2));print(records)

