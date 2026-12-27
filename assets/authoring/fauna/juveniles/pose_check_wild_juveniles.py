import bpy,sys,json,math
from pathlib import Path
from mathutils import Vector
for p0 in sys.argv[sys.argv.index('--')+1:]:
 p=Path(p0);bpy.ops.wm.open_mainfile(filepath=str(p));d=json.loads(p.with_name('manifest.json').read_text());arm=next(o for o in bpy.data.objects if o.type=='ARMATURE');mesh=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith('_R0'))
 base=[v.co.copy() for v in mesh.data.vertices];edge=[(e.vertices[0],e.vertices[1]) for e in mesh.data.edges];lens=[(base[a]-base[b]).length for a,b in edge];threshold=d['juvenile_height']*.005
 results={}
 for a in bpy.data.actions:
  arm.animation_data.action=a
  maxstretch=0;gt2=0;frames=0;maxfloor=0
  for ratio in (.18,.34,.68,.86):
   fr=a.frame_range[0]+ratio*(a.frame_range[1]-a.frame_range[0]);bpy.context.scene.frame_set(int(fr),subframe=fr-int(fr));deps=bpy.context.evaluated_depsgraph_get();ob=mesh.evaluated_get(deps);m=ob.to_mesh();co=[v.co for v in m.vertices]
   ratios=[(co[i]-co[j]).length/l for (i,j),l in zip(edge,lens) if l>threshold];mx=max(ratios,default=1);maxstretch=max(maxstretch,mx);gt2+=sum(x>2.0 for x in ratios);frames+=1;maxfloor=max(maxfloor,abs(min(v.z for v in co)));ob.to_mesh_clear()
  results[a.name]={'sample_frames':frames,'max_edge_stretch':round(maxstretch,4),'edge_observations_gt2':gt2,'max_abs_floor_m':round(maxfloor,4)}
 (p.with_name('pose_checks.json')).write_text(json.dumps({'variant_id':d['id'],'edge_threshold_m':threshold,'clips':results},indent=2))
 print('POSE',d['id'],max(x['max_edge_stretch'] for x in results.values()),sum(x['edge_observations_gt2'] for x in results.values()),flush=True)
