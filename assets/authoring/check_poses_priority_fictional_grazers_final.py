import bpy,json,sys,math
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1])
scene=bpy.context.scene;rows=[]
for rig in bpy.data.objects:
 if rig.type!='ARMATURE' or not rig.name.startswith('PAN-'):continue
 id=rig.name.split('_')[0];ob=bpy.data.objects[id+'_R0'];ob.hide_set(False)
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 scene.frame_set(1)
 dep=bpy.context.evaluated_depsgraph_get();me=ob.evaluated_get(dep).to_mesh();rest=[v.co.copy() for v in me.vertices];edges=[tuple(e.vertices) for e in me.edges]
 baseline=[(rest[a]-rest[b]).length for a,b in edges];ob.evaluated_get(dep).to_mesh_clear()
 for tr in rig.animation_data.nla_tracks:
  tr.mute=False
  for frame in (1,16,32):
   scene.frame_set(frame);dep=bpy.context.evaluated_depsgraph_get();ev=ob.evaluated_get(dep);me=ev.to_mesh();coords=[v.co.copy() for v in me.vertices];r=[(coords[a]-coords[b]).length/l for (a,b),l in zip(edges,baseline) if l>.012];ev.to_mesh_clear()
   rows.append({'id':id,'clip':tr.name,'frame':frame,'max_stretch':max(r),'over_2x':sum(x>2 for x in r),'min_z_m':min(v.z for v in coords)})
  tr.mute=True
 print(id,'pose samples',sum(x['id']==id for x in rows),flush=True)
out.write_text(json.dumps(rows,indent=2));print('POSE_SUMMARY',len(rows),max(x['max_stretch'] for x in rows),sum(x['over_2x'] for x in rows),flush=True)
assert not sum(x['over_2x'] for x in rows)
