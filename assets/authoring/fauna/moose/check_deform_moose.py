"""Evaluate actual rigged mesh at sampled frames, flag excessive defensive_stomped runtime edges."""
import bpy,sys,json
from pathlib import Path
scene=bpy.context.scene;rig=bpy.data.objects['FAU-000027_RIG'];body=bpy.data.objects['FAU-000027_R0']
body.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
edges=[(e.vertices[0],e.vertices[1]) for e in body.data.edges]
rest=[(body.data.vertices[a].co-body.data.vertices[b].co).length for a,b in edges]
records=[]
for clip,frames in [('walk',[1,13,25,37]),('trot',[1,17]),('drink',[37]),('browse_walk',[33]),('browse_high',[33]),('wade_step',[37]),('rest',[73]),('defensive_stomp',[37]),('run',[13]),('death',[73])]:
 rig.animation_data.action=bpy.data.actions[clip]
 for f in frames:
  scene.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh()
  vals=[((me.vertices[a].co-me.vertices[b].co).length/max(l,1e-5),a,b) for (a,b),l in zip(edges,rest) if l>.012]
  record={'clip':clip,'frame':f,'over_2x':sum(1 for v,a,b in vals if v>2),'max':max(v for v,a,b in vals),'worst':[(round(v,2),list(body.data.vertices[a].co),list(body.data.vertices[b].co)) for v,a,b in sorted(vals,reverse=True)[:4]]}
  records.append(record);print(record,flush=True);ev.to_mesh_clear()
path=Path(sys.argv[sys.argv.index('--')+1]);path.write_text(json.dumps(records,indent=2))
