import bpy,json,sys,math
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene;rows=[]
for rig in [x for x in bpy.data.objects if x.type=='ARMATURE']:
 aid=rig.name.split('_')[0];o=bpy.data.objects[aid+'_R0'];o.hide_set(False)
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 scene.frame_set(1);dep=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dep);me=ev.to_mesh();rest=[v.co.copy() for v in me.vertices];edges=[tuple(e.vertices) for e in me.edges];base=[(rest[a]-rest[b]).length for a,b in edges];ev.to_mesh_clear()
 cutoff=max(max(v[i] for v in rest)-min(v[i] for v in rest) for i in range(3))*.0075
 for tr in rig.animation_data.nla_tracks:
  tr.mute=False;strip=tr.strips[0];a,b=strip.frame_start,strip.frame_end
  for frac in (0,.125,.25,.375,.5,.625,.75,.875,1):
   frame=int(round(a+(b-a)*frac));scene.frame_set(frame);dep=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dep);me=ev.to_mesh();coords=[v.co.copy() for v in me.vertices];ev.to_mesh_clear()
   rat=[(coords[i]-coords[j]).length/l for (i,j),l in zip(edges,base) if l>cutoff]
   assert all(math.isfinite(v[k]) for v in coords for k in range(3))
   rows.append({'id':aid,'clip':tr.name,'frame':frame,'edge_cutoff_m':cutoff,'peak_ratio':max(rat),'over_2x':sum(x>2 for x in rat)})
  tr.mute=True
out.write_text(json.dumps(rows,indent=2));print('WILDLIFE_POSE_QA',len(rows),max(x['peak_ratio'] for x in rows),sum(x['over_2x'] for x in rows))
assert not sum(x['over_2x'] for x in rows)
