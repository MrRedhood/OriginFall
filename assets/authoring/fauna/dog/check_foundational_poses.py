import bpy,sys,json
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);id=sys.argv[sys.argv.index('--')+2];cut=float(sys.argv[sys.argv.index('--')+3]);scene=bpy.context.scene;rig=bpy.data.objects[id+'_RIG'];ob=bpy.data.objects[id+'_R0'];ob.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
edges=[tuple(e.vertices) for e in ob.data.edges];rest=[(ob.data.vertices[a].co-ob.data.vertices[b].co).length for a,b in edges];rows=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;f0,f1=map(int,action.frame_range)
 for frame in sorted(set([f0,int((f0+f1)/2),f1])):
  scene.frame_set(frame);bpy.context.view_layer.update();ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh()
  vals=[((me.vertices[a].co-me.vertices[b].co).length/max(l,1e-6),a,b) for (a,b),l in zip(edges,rest) if l>cut]
  rows.append({'clip':action.name,'frame':frame,'over_2x':sum(v>2 for v,a,b in vals),'max':max(v for v,a,b in vals),'worst':[(round(v,3),list(ob.data.vertices[a].co),list(ob.data.vertices[b].co)) for v,a,b in sorted(vals,reverse=True)[:4]]});ev.to_mesh_clear()
 rig.animation_data.action=None
out.write_text(json.dumps(rows,indent=2));print('QA',len(rows),'edge_cutoff_m',cut,'excessive',sum(x['over_2x'] for x in rows),'max',max(x['max'] for x in rows),flush=True)
