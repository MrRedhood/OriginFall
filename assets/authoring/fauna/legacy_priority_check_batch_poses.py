import bpy,json,sys,math
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene;r=[]
for rig in bpy.data.objects:
 if rig.type!='ARMATURE' or not rig.name.startswith('FAU-'):continue
 id=rig.name.split('_')[0];ob=bpy.data.objects[id+'_R0'];ob.hide_set(False)
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 scene.frame_set(1);dep=bpy.context.evaluated_depsgraph_get();ev=ob.evaluated_get(dep);me=ev.to_mesh();rest=[v.co.copy() for v in me.vertices];edges=[tuple(e.vertices) for e in me.edges]
 threshold=max((max(v[i] for v in rest)-min(v[i] for v in rest)) for i in range(3))*.012
 baseline=[(rest[a]-rest[b]).length for a,b in edges];ev.to_mesh_clear()
 for tr in rig.animation_data.nla_tracks:
  tr.mute=False;strip=tr.strips[0];a,b=strip.frame_start,strip.frame_end
  for f in (a,a+(b-a)*.25,a+(b-a)*.5,a+(b-a)*.75,b):
   scene.frame_set(round(f));dep=bpy.context.evaluated_depsgraph_get();ev=ob.evaluated_get(dep);me=ev.to_mesh();coords=[v.co.copy() for v in me.vertices];rat=[(coords[a]-coords[b]).length/l for (a,b),l in zip(edges,baseline) if l>threshold];ev.to_mesh_clear()
   assert all(math.isfinite(v[i]) for v in coords for i in range(3))
   r.append(dict(id=id,clip=tr.name,frame=round(f),edge_length_cutoff_m=threshold,max_stretch=max(rat),over_2x=sum(x>2 for x in rat),bounds=[[min(v[i] for v in coords),max(v[i] for v in coords)] for i in range(3)]))
  tr.mute=True
out.write_text(json.dumps(r,indent=2));print('POSE_REPORT',len(r),max(x['max_stretch'] for x in r),sum(x['over_2x'] for x in r))
