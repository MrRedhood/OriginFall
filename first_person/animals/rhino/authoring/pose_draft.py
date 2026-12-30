import bpy,numpy as np,json
from pathlib import Path
root=Path(__file__).resolve().parent;o=bpy.data.objects['FAU-000019_FP_WEIGHTED_DRAFT'];rig=bpy.data.objects['FAU-000019_RIG'];scene=bpy.context.scene;m=o.data;N=len(m.vertices)
p=np.empty(N*3,np.float32);m.vertices.foreach_get('co',p);p=p.reshape(-1,3);e=np.empty(len(m.edges)*2,np.int32);m.edges.foreach_get('vertices',e);e=e.reshape(-1,2);a,b=e.T;rest=np.linalg.norm(p[a]-p[b],axis=1);valid=rest>.0002
rig.data.pose_position='POSE';rig.animation_data_create();rows=[]; worst=[]
for action in sorted(bpy.data.actions,key=lambda x:x.name):
 rig.animation_data.action=action
 if hasattr(action,'slots') and len(action.slots):rig.animation_data.action_slot=action.slots[0]
 lo,hi=action.frame_range
 for frame in sorted({int(lo),int((lo+hi)/2),int(hi)}):
  scene.frame_set(frame);dep=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dep);me=ev.to_mesh();q=np.empty(N*3,np.float32);me.vertices.foreach_get('co',q);q=q.reshape(-1,3);ev.to_mesh_clear()
  rr=np.linalg.norm(q[a]-q[b],axis=1)[valid]/rest[valid]
  ii=np.flatnonzero(valid)[np.argsort(rr)[-20:][::-1]]
  for i in ii:
   if np.linalg.norm(q[a[i]]-q[b[i]])/rest[i] < 2:continue
   def weights(v):return sorted([(o.vertex_groups[g.group].name,round(g.weight,4)) for g in m.vertices[int(v)].groups],key=lambda x:-x[1])
   worst.append(dict(action=action.name,frame=frame,ratio=float(np.linalg.norm(q[a[i]]-q[b[i]])/rest[i]),length=float(rest[i]),point=((p[a[i]]+p[b[i]])/2).tolist(),vertices=[int(a[i]),int(b[i])],weights=[weights(a[i]),weights(b[i])]))
  rows.append(dict(action=action.name,frame=frame,max=float(rr.max()),p99=float(np.percentile(rr,99)),fraction_over_2=float(np.mean(rr>2)),finite=bool(np.isfinite(q).all())))
print('PRELIMINARY',len(rows),'max',max(r['max'] for r in rows),'frac',max(r['fraction_over_2'] for r in rows),'finite',all(r['finite'] for r in rows),flush=True);(root/'working/pose_preliminary.json').write_text(json.dumps(rows,indent=2))

(root/'working/worst_edges.json').write_text(json.dumps(sorted(worst,key=lambda x:-x['ratio']),indent=2))
